// Base administrative du TADBIRI License Manager (CLI Dart).
//
// Base SQLite **separee** de la base des commerces (l'application utilise
// Drift ; cette base-ci utilise `package:sqlite3` directement, sans
// generation de code, car l'outil est un script Dart pur). Elle n'est
// jamais commitee : le fichier `tadbiri-admin.db` est ignore par Git.
//
// Les montants sont stockes en **centimes** (convention du projet : les
// montants en centimes, les quantites en milli-unites) et les dates en
// millisecondes depuis l'epoch, UTC.
//
// Regles commerciales implementees ici (cahier des charges §5) :
// - prix actuel configurable, historique dans PRICING_HISTORY ;
// - le prix reellement paye est **fige dans chaque commande** : modifier
//   le prix actuel ne modifie jamais les commandes deja enregistrees ;
// - prix exceptionnel possible uniquement au niveau de la commande ;
// - mises a jour +12 mois et assistance +7 jours calculees a la commande ;
// - le jeton de licence complet n'est **jamais** stocke ni journalise :
//   seule une version masquee est conservee (voir `maskLicenseToken`).
//
// Voir `docs/06-license-manager.md` (ADR-26).
import 'dart:io';

import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import 'package:tadbiri/features/licensing/domain/license.dart';

import 'license_issuer.dart';

/// Nom de fichier par defaut de la base administrative (repertoire courant).
const String defaultAdminDbPath = 'tadbiri-admin.db';

/// Produit unique commercialise.
const String adminProduct = 'TADBIRI';

/// Devise par defaut.
const String adminDefaultCurrency = 'MAD';

/// Prix de lancement, en centimes (400 DH).
const int launchPriceCents = 40000;

/// Convertit un montant saisi en DH (« 400 », « 400.50 », « 400,50 »)
/// en centimes. Leve un [FormatException] si le format est invalide.
int dhToCents(String value) {
  final cleaned = value.trim().replaceAll(',', '.');
  final parts = cleaned.split('.');
  if (parts.length > 2 || parts.any((p) => p.isEmpty)) {
    throw const FormatException('Montant invalide (ex. 400 ou 400.50)');
  }
  final whole = int.tryParse(parts[0]);
  if (whole == null || whole < 0) {
    throw const FormatException('Montant invalide (ex. 400 ou 400.50)');
  }
  var cents = whole * 100;
  if (parts.length == 2) {
    final fraction = parts[1].padRight(2, '0').substring(0, 2);
    final fractionValue = int.tryParse(fraction);
    if (fractionValue == null) {
      throw const FormatException('Montant invalide (ex. 400 ou 400.50)');
    }
    cents += fractionValue;
  }
  return cents;
}

/// Formate des centimes en « 400 DH » ou « 400,50 DH ».
String formatCents(int cents) {
  final whole = cents ~/ 100;
  final fraction = cents % 100;
  if (fraction == 0) return '$whole DH';
  return '$whole,${fraction.toString().padLeft(2, '0')} DH';
}

/// Ajoute [months] mois calendaires a [date] (ex. 2026-12-04 + 12 = 2027-12-04).
DateTime addMonths(DateTime date, int months) =>
    DateTime.utc(date.year, date.month + months, date.day);

int _ms(DateTime date) => date.toUtc().millisecondsSinceEpoch;
DateTime _date(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
String _iso(int ms) => _date(ms).toIso8601String().substring(0, 10);

// ---------------------------------------------------------------------------
// Modeles (lignes de la base administrative)
// ---------------------------------------------------------------------------

final class AdminCustomer {
  const AdminCustomer({
    required this.id,
    required this.name,
    required this.businessName,
    required this.city,
    required this.phone,
    this.address,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String name;
  final String businessName;
  final String city;
  final String phone;
  final String? address;
  final DateTime createdAt;
  final String? notes;
}

final class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.product,
    required this.pricePaidCents,
    required this.currency,
    required this.orderDate,
    required this.paymentStatus,
    this.paymentMethod,
    this.paidAt,
    required this.updatesStart,
    required this.updatesEnd,
    required this.supportStart,
    required this.supportEnd,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String product;

  /// Prix reellement paye, fige a la commande (centimes).
  final int pricePaidCents;
  final String currency;
  final DateTime orderDate;

  /// `paid` ou `pending`.
  final String paymentStatus;
  final String? paymentMethod;
  final DateTime? paidAt;
  final DateTime updatesStart;
  final DateTime updatesEnd;
  final DateTime supportStart;
  final DateTime supportEnd;
  final DateTime createdAt;

  bool get isPaid => paymentStatus == 'paid';
}

final class PricingEntry {
  const PricingEntry({
    required this.id,
    required this.priceCents,
    required this.currency,
    required this.effectiveFrom,
    required this.createdAt,
    this.createdBy,
  });

  final String id;
  final int priceCents;
  final String currency;
  final DateTime effectiveFrom;
  final DateTime createdAt;
  final String? createdBy;
}

final class AdminLicense {
  const AdminLicense({
    required this.id,
    this.orderId,
    this.customerId,
    this.installationId,
    required this.tokenMasked,
    required this.schemaVersion,
    required this.product,
    required this.country,
    required this.licenseType,
    required this.maxDevices,
    required this.issuedAt,
    required this.purchasedAt,
    this.updatesUntil,
    this.expiresAt,
    this.appVersionMin,
    this.appVersionMax,
    this.keyId,
    required this.status,
    required this.createdAt,
  });

  /// = `licenseId` du jeton.
  final String id;
  final String? orderId;
  final String? customerId;
  final String? installationId;

  /// Jeton masque (10 premiers caracteres ... 6 derniers), jamais complet.
  final String tokenMasked;
  final int schemaVersion;
  final String product;
  final String country;
  final String licenseType;
  final int maxDevices;
  final DateTime issuedAt;
  final DateTime purchasedAt;
  final DateTime? updatesUntil;
  final DateTime? expiresAt;
  final String? appVersionMin;
  final String? appVersionMax;
  final String? keyId;

  /// `active` ou `transferred`.
  final String status;
  final DateTime createdAt;
}

final class AdminDevice {
  const AdminDevice({
    required this.id,
    required this.licenseId,
    required this.installationId,
    required this.status,
    required this.associatedAt,
    this.releasedAt,
  });

  final String id;
  final String licenseId;
  final String installationId;

  /// `current` ou `released`.
  final String status;
  final DateTime associatedAt;
  final DateTime? releasedAt;
}

final class LicenseTransfer {
  const LicenseTransfer({
    required this.id,
    required this.licenseId,
    required this.oldInstallationId,
    required this.newInstallationId,
    this.reason,
    required this.transferredAt,
    this.adminUsername,
  });

  final String id;
  final String licenseId;
  final String oldInstallationId;
  final String newInstallationId;
  final String? reason;
  final DateTime transferredAt;
  final String? adminUsername;
}

final class LicenseEvent {
  const LicenseEvent({
    required this.id,
    this.licenseId,
    required this.eventType,
    required this.detail,
    required this.createdAt,
    this.adminUsername,
  });

  final String id;
  final String? licenseId;
  final String eventType;

  /// Detail sans jamais contenir un jeton complet.
  final String detail;
  final DateTime createdAt;
  final String? adminUsername;
}

final class AppRelease {
  const AppRelease({
    required this.id,
    required this.version,
    required this.buildNumber,
    required this.type,
    this.apkPath,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String version;
  final int buildNumber;

  /// `debug` ou `release`.
  final String type;
  final String? apkPath;
  final DateTime createdAt;
  final String? notes;
}

final class AdminUserRow {
  const AdminUserRow({
    required this.username,
    required this.passwordHash,
    required this.salt,
    required this.iterations,
    required this.failedAttempts,
    this.lockedUntil,
    required this.createdAt,
  });

  final String username;

  /// Hash PBKDF2 (base64), jamais le mot de passe en clair.
  final String passwordHash;
  final String salt;
  final int iterations;
  final int failedAttempts;
  final DateTime? lockedUntil;
  final DateTime createdAt;
}

final class DashboardStats {
  const DashboardStats({
    required this.customers,
    required this.orders,
    required this.licenses,
    required this.revenuePaidCents,
    required this.ordersPaid,
    required this.ordersPending,
    required this.licensesActive,
    required this.licensesTransferred,
    required this.supportOngoing,
    required this.supportEnded,
  });

  final int customers;
  final int orders;
  final int licenses;
  final int revenuePaidCents;
  final int ordersPaid;
  final int ordersPending;
  final int licensesActive;
  final int licensesTransferred;
  final int supportOngoing;
  final int supportEnded;
}

/// Base administrative du License Manager.
///
/// Une instance = une connexion SQLite. Chaque commande CLI ouvre la base,
/// fait son travail puis ferme (`close()`). Les tests utilisent
/// [AdminDatabase.openInMemory].
class AdminDatabase {
  AdminDatabase._(this._db, this.path);

  final Database _db;

  /// Chemin du fichier (`:memory:` pour une base en memoire).
  final String path;

  static const _uuid = Uuid();

  /// Ouvre (ou cree) la base administrative a [path].
  ///
  /// Cree le schema si besoin et initialise le prix de lancement (400 DH,
  /// MAD) dans PRICING_HISTORY si aucun prix n'existe encore.
  factory AdminDatabase.open(String path) {
    final parent = File(path).parent;
    if (parent.path.isNotEmpty && parent.path != '.') {
      parent.createSync(recursive: true);
    }
    final db = sqlite3.open(path);
    final admin = AdminDatabase._(db, path);
    admin._createSchema();
    admin._seedPricingIfNeeded();
    return admin;
  }

  /// Base en memoire, pour les tests.
  factory AdminDatabase.openInMemory() {
    final admin = AdminDatabase._(sqlite3.openInMemory(), ':memory:');
    admin._createSchema();
    admin._seedPricingIfNeeded();
    return admin;
  }

  void close() => _db.close();

  /// Acces brut (reserve a `admin_auth.dart`, dans `tools/`).
  Database get rawDb => _db;

  void _createSchema() {
    _db.execute('PRAGMA foreign_keys = ON');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS CUSTOMERS (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        business_name TEXT NOT NULL,
        city TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT,
        created_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS ORDERS (
        id TEXT PRIMARY KEY,
        order_number TEXT UNIQUE NOT NULL,
        customer_id TEXT NOT NULL REFERENCES CUSTOMERS(id),
        product TEXT NOT NULL DEFAULT 'TADBIRI',
        price_paid_cents INTEGER NOT NULL,
        currency TEXT NOT NULL DEFAULT 'MAD',
        order_date INTEGER NOT NULL,
        payment_status TEXT NOT NULL DEFAULT 'pending',
        payment_method TEXT,
        paid_at INTEGER,
        updates_start INTEGER NOT NULL,
        updates_end INTEGER NOT NULL,
        support_start INTEGER NOT NULL,
        support_end INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS LICENSES (
        id TEXT PRIMARY KEY,
        order_id TEXT REFERENCES ORDERS(id),
        customer_id TEXT REFERENCES CUSTOMERS(id),
        installation_id TEXT,
        token_masked TEXT NOT NULL,
        schema_version INTEGER NOT NULL,
        product TEXT NOT NULL,
        country TEXT NOT NULL,
        license_type TEXT NOT NULL,
        max_devices INTEGER NOT NULL,
        issued_at INTEGER NOT NULL,
        purchased_at INTEGER NOT NULL,
        updates_until INTEGER,
        expires_at INTEGER,
        app_version_min TEXT,
        app_version_max TEXT,
        key_id TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        created_at INTEGER NOT NULL
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS DEVICES (
        id TEXT PRIMARY KEY,
        license_id TEXT NOT NULL REFERENCES LICENSES(id),
        installation_id TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'current',
        associated_at INTEGER NOT NULL,
        released_at INTEGER
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS LICENSE_TRANSFERS (
        id TEXT PRIMARY KEY,
        license_id TEXT NOT NULL REFERENCES LICENSES(id),
        old_installation_id TEXT NOT NULL,
        new_installation_id TEXT NOT NULL,
        reason TEXT,
        transferred_at INTEGER NOT NULL,
        admin_username TEXT
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS LICENSE_EVENTS (
        id TEXT PRIMARY KEY,
        license_id TEXT,
        event_type TEXT NOT NULL,
        detail TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        admin_username TEXT
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS APP_RELEASES (
        id TEXT PRIMARY KEY,
        version TEXT NOT NULL,
        build_number INTEGER NOT NULL,
        type TEXT NOT NULL,
        apk_path TEXT,
        created_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS ADMIN_USERS (
        username TEXT PRIMARY KEY,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        iterations INTEGER NOT NULL,
        failed_attempts INTEGER NOT NULL DEFAULT 0,
        locked_until INTEGER,
        created_at INTEGER NOT NULL
      )
    ''');
    _db.execute('''
      CREATE TABLE IF NOT EXISTS PRICING_HISTORY (
        id TEXT PRIMARY KEY,
        price_cents INTEGER NOT NULL,
        currency TEXT NOT NULL DEFAULT 'MAD',
        effective_from INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        created_by TEXT
      )
    ''');
  }

  void _seedPricingIfNeeded() {
    final count =
        _db.select('SELECT COUNT(*) AS n FROM PRICING_HISTORY').first['n']
            as int;
    if (count > 0) return;
    final now = DateTime.now().toUtc();
    _db.execute(
      'INSERT INTO PRICING_HISTORY '
      '(id, price_cents, currency, effective_from, created_at, created_by) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [
        'price-seed-400',
        launchPriceCents,
        adminDefaultCurrency,
        _ms(now),
        _ms(now),
        'systeme',
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Prix
  // -------------------------------------------------------------------------

  /// Prix actuel : la derniere entree dont la date d'application est
  /// atteinte (ou, a defaut, la plus recente). Ne modifie jamais les
  /// commandes : celles-ci conservent le prix paye fige a leur creation.
  PricingEntry currentPrice({DateTime? now}) {
    final nowMs = _ms((now ?? DateTime.now()).toUtc());
    final rows = _db.select(
      'SELECT * FROM PRICING_HISTORY WHERE effective_from <= ? '
      'ORDER BY effective_from DESC, created_at DESC LIMIT 1',
      [nowMs],
    );
    final row = rows.isNotEmpty
        ? rows.first
        : _db
              .select(
                'SELECT * FROM PRICING_HISTORY '
                'ORDER BY effective_from DESC, created_at DESC LIMIT 1',
              )
              .first;
    return _pricingFromRow(row);
  }

  List<PricingEntry> pricingHistory() => _db
      .select(
        'SELECT * FROM PRICING_HISTORY ORDER BY effective_from DESC, created_at DESC',
      )
      .map(_pricingFromRow)
      .toList();

  PricingEntry _pricingFromRow(Row row) => PricingEntry(
    id: row['id'] as String,
    priceCents: row['price_cents'] as int,
    currency: row['currency'] as String,
    effectiveFrom: _date(row['effective_from'] as int),
    createdAt: _date(row['created_at'] as int),
    createdBy: row['created_by'] as String?,
  );

  /// Enregistre un nouveau prix actuel (avec date d'application).
  /// Les commandes existantes ne sont pas touchees.
  PricingEntry setPrice({
    required int priceCents,
    String currency = adminDefaultCurrency,
    DateTime? effectiveFrom,
    String? createdBy,
    DateTime? now,
  }) {
    if (priceCents <= 0) {
      throw ArgumentError('Le prix doit etre superieur a 0.');
    }
    final at = (now ?? DateTime.now()).toUtc();
    final entry = PricingEntry(
      id: _uuid.v4(),
      priceCents: priceCents,
      currency: currency,
      effectiveFrom: (effectiveFrom ?? at).toUtc(),
      createdAt: at,
      createdBy: createdBy,
    );
    _db.execute(
      'INSERT INTO PRICING_HISTORY '
      '(id, price_cents, currency, effective_from, created_at, created_by) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [
        entry.id,
        entry.priceCents,
        entry.currency,
        _ms(entry.effectiveFrom),
        _ms(entry.createdAt),
        entry.createdBy,
      ],
    );
    recordEvent(
      eventType: 'pricing.changed',
      detail:
          'Prix actuel : ${formatCents(priceCents)} ${entry.currency} '
          'a compter du ${_iso(_ms(entry.effectiveFrom))}',
      adminUsername: createdBy,
      now: at,
    );
    return entry;
  }

  // -------------------------------------------------------------------------
  // Clients
  // -------------------------------------------------------------------------

  AdminCustomer createCustomer({
    required String name,
    required String businessName,
    required String city,
    required String phone,
    String? address,
    String? notes,
    DateTime? now,
  }) {
    for (final entry in {
      'nom': name,
      'commerce': businessName,
      'ville': city,
      'telephone': phone,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError('Le champ ${entry.key} est obligatoire.');
      }
    }
    final at = (now ?? DateTime.now()).toUtc();
    final customer = AdminCustomer(
      id: _uuid.v4(),
      name: name.trim(),
      businessName: businessName.trim(),
      city: city.trim(),
      phone: phone.trim(),
      address: address?.trim().isEmpty == true ? null : address?.trim(),
      createdAt: at,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );
    _db.execute(
      'INSERT INTO CUSTOMERS '
      '(id, name, business_name, city, phone, address, created_at, notes) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        customer.id,
        customer.name,
        customer.businessName,
        customer.city,
        customer.phone,
        customer.address,
        _ms(customer.createdAt),
        customer.notes,
      ],
    );
    return customer;
  }

  List<AdminCustomer> listCustomers() => _db
      .select('SELECT * FROM CUSTOMERS ORDER BY created_at DESC')
      .map(_customerFromRow)
      .toList();

  AdminCustomer? getCustomer(String id) {
    final rows = _db.select(
      'SELECT * FROM CUSTOMERS WHERE id = ?',
      [id],
    );
    return rows.isEmpty ? null : _customerFromRow(rows.first);
  }

  AdminCustomer _customerFromRow(Row row) => AdminCustomer(
    id: row['id'] as String,
    name: row['name'] as String,
    businessName: row['business_name'] as String,
    city: row['city'] as String,
    phone: row['phone'] as String,
    address: row['address'] as String?,
    createdAt: _date(row['created_at'] as int),
    notes: row['notes'] as String?,
  );

  // -------------------------------------------------------------------------
  // Commandes
  // -------------------------------------------------------------------------

  /// Cree une commande. Le prix paye est fige ici pour toujours : il vaut
  /// le prix actuel sauf prix exceptionnel explicite (`priceCents`), qui ne
  /// modifie pas le prix actuel. Mises a jour : date d'achat + 12 mois.
  /// Assistance : date de debut + 7 jours.
  AdminOrder createOrder({
    required String customerId,
    int? priceCents,
    String? currency,
    String paymentStatus = 'pending',
    String? paymentMethod,
    DateTime? purchasedAt,
    DateTime? supportStart,
    DateTime? now,
  }) {
    final customer = getCustomer(customerId);
    if (customer == null) {
      throw ArgumentError('Client introuvable : $customerId');
    }
    if (paymentStatus != 'paid' && paymentStatus != 'pending') {
      throw ArgumentError('Statut de paiement : paid ou pending.');
    }
    final at = (now ?? DateTime.now()).toUtc();
    final purchase = (purchasedAt ?? at).toUtc();
    final current = currentPrice(now: at);
    final paidCents = priceCents ?? current.priceCents;
    if (paidCents <= 0) {
      throw ArgumentError('Le prix paye doit etre superieur a 0.');
    }
    final supportFrom = (supportStart ?? purchase).toUtc();
    final count =
        _db.select('SELECT COUNT(*) AS n FROM ORDERS').first['n'] as int;
    final order = AdminOrder(
      id: _uuid.v4(),
      orderNumber:
          'TDB-${purchase.year}-${(count + 1).toString().padLeft(4, '0')}',
      customerId: customerId,
      product: adminProduct,
      pricePaidCents: paidCents,
      currency: currency ?? current.currency,
      orderDate: purchase,
      paymentStatus: paymentStatus,
      paymentMethod: paymentMethod?.trim().isEmpty == true
          ? null
          : paymentMethod?.trim(),
      paidAt: paymentStatus == 'paid' ? at : null,
      updatesStart: purchase,
      updatesEnd: addMonths(purchase, licenseUpdatesMonths),
      supportStart: supportFrom,
      supportEnd: supportFrom.add(const Duration(days: 7)),
      createdAt: at,
    );
    _db.execute(
      'INSERT INTO ORDERS (id, order_number, customer_id, product, '
      'price_paid_cents, currency, order_date, payment_status, '
      'payment_method, paid_at, updates_start, updates_end, '
      'support_start, support_end, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        order.id,
        order.orderNumber,
        order.customerId,
        order.product,
        order.pricePaidCents,
        order.currency,
        _ms(order.orderDate),
        order.paymentStatus,
        order.paymentMethod,
        order.paidAt == null ? null : _ms(order.paidAt!),
        _ms(order.updatesStart),
        _ms(order.updatesEnd),
        _ms(order.supportStart),
        _ms(order.supportEnd),
        _ms(order.createdAt),
      ],
    );
    recordEvent(
      eventType: 'order.created',
      detail:
          'Commande ${order.orderNumber} : ${formatCents(order.pricePaidCents)} '
          '${order.currency} (${order.paymentStatus})',
      now: at,
    );
    return order;
  }

  List<AdminOrder> listOrders() => _db
      .select('SELECT * FROM ORDERS ORDER BY created_at DESC')
      .map(_orderFromRow)
      .toList();

  AdminOrder? getOrder(String id) {
    final rows = _db.select('SELECT * FROM ORDERS WHERE id = ?', [id]);
    return rows.isEmpty ? null : _orderFromRow(rows.first);
  }

  AdminOrder? getOrderByNumber(String orderNumber) {
    final rows = _db.select('SELECT * FROM ORDERS WHERE order_number = ?', [
      orderNumber,
    ]);
    return rows.isEmpty ? null : _orderFromRow(rows.first);
  }

  AdminOrder _orderFromRow(Row row) => AdminOrder(
    id: row['id'] as String,
    orderNumber: row['order_number'] as String,
    customerId: row['customer_id'] as String,
    product: row['product'] as String,
    pricePaidCents: row['price_paid_cents'] as int,
    currency: row['currency'] as String,
    orderDate: _date(row['order_date'] as int),
    paymentStatus: row['payment_status'] as String,
    paymentMethod: row['payment_method'] as String?,
    paidAt: row['paid_at'] == null
        ? null
        : _date(row['paid_at'] as int),
    updatesStart: _date(row['updates_start'] as int),
    updatesEnd: _date(row['updates_end'] as int),
    supportStart: _date(row['support_start'] as int),
    supportEnd: _date(row['support_end'] as int),
    createdAt: _date(row['created_at'] as int),
  );

  /// Marque une commande comme payee (enregistrement manuel du paiement).
  /// Aucune donnee bancaire n'est jamais stockee : seul le mode de
  /// paiement est conserve, a titre d'information.
  AdminOrder markOrderPaid({
    required String orderId,
    String? paymentMethod,
    DateTime? now,
  }) {
    final order = getOrder(orderId);
    if (order == null) {
      throw ArgumentError('Commande introuvable : $orderId');
    }
    final at = (now ?? DateTime.now()).toUtc();
    _db.execute(
      'UPDATE ORDERS SET payment_status = ?, payment_method = ?, '
      'paid_at = ? WHERE id = ?',
      [
        'paid',
        paymentMethod?.trim().isEmpty == true
            ? order.paymentMethod
            : paymentMethod?.trim(),
        _ms(at),
        orderId,
      ],
    );
    recordEvent(
      eventType: 'order.paid',
      detail: 'Commande ${order.orderNumber} marquee payee',
      now: at,
    );
    return getOrder(orderId)!;
  }

  // -------------------------------------------------------------------------
  // Licences
  // -------------------------------------------------------------------------

  /// Emet une licence v2 pour une commande et l'enregistre.
  ///
  /// Reutilise `issueLicenseToken` (meme code que `license_tool.dart`) puis
  /// verifie le jeton avec `LicenseVerifier` avant tout enregistrement.
  /// Le jeton complet n'est jamais stocke : seule sa version masquee est
  /// conservee. Une commande ne peut avoir qu'une licence active : pour
  /// changer d'appareil, utiliser [transferLicense].
  Future<({String token, AdminLicense license})> issueLicense({
    required String orderId,
    required String installationId,
    required SimpleKeyPair keyPair,
    String? adminUsername,
    DateTime? now,
    LicenseVerifier Function(String installationId)? verifyWith,
  }) async {
    final order = getOrder(orderId);
    if (order == null) {
      throw ArgumentError('Commande introuvable : $orderId');
    }
    final existing = _db.select(
      "SELECT COUNT(*) AS n FROM LICENSES WHERE order_id = ? AND status = 'active'",
      [orderId],
    ).first['n'] as int;
    if (existing > 0) {
      throw StateError(
        'Cette commande a deja une licence active. '
        'Utilisez la commande transfer pour changer d\'appareil.',
      );
    }
    final customer = getCustomer(order.customerId);
    final at = (now ?? DateTime.now()).toUtc();
    final issuance = await issueLicenseToken(
      keyPair: keyPair,
      now: at,
      customer: customer?.name,
      installationId: installationId,
      purchasedAt: order.orderDate,
    );
    // Verification avant enregistrement (meme code que l'application).
    // `verifyWith` permet aux tests d'utiliser une paire de cles jetable ;
    // en production, c'est toujours le verificateur embarque.
    final verifier =
        verifyWith?.call(installationId) ??
        LicenseVerifier(installationId: installationId);
    final validation = await verifier.verify(issuance.token);
    if (!validation.isValid) {
      throw StateError(
        'La licence emise ne verifie pas (${validation.reason}) : '
        'elle n\'a pas ete enregistree.',
      );
    }
    final payload = validation.payload!;
    final license = AdminLicense(
      id: payload.licenseId,
      orderId: order.id,
      customerId: order.customerId,
      installationId: installationId,
      tokenMasked: maskLicenseToken(issuance.token),
      schemaVersion: payload.schemaVersion,
      product: payload.product,
      country: payload.country,
      licenseType: payload.licenseType,
      maxDevices: payload.maxDevices,
      issuedAt: payload.issuedAt,
      purchasedAt: payload.purchasedAt,
      updatesUntil: payload.updatesUntil,
      expiresAt: payload.expiresAt,
      appVersionMin: payload.appVersionMin,
      appVersionMax: payload.appVersionMax,
      keyId: payload.keyId,
      status: 'active',
      createdAt: at,
    );
    _db.execute(
      'INSERT INTO LICENSES (id, order_id, customer_id, installation_id, '
      'token_masked, schema_version, product, country, license_type, '
      'max_devices, issued_at, purchased_at, updates_until, expires_at, '
      'app_version_min, app_version_max, key_id, status, created_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        license.id,
        license.orderId,
        license.customerId,
        license.installationId,
        license.tokenMasked,
        license.schemaVersion,
        license.product,
        license.country,
        license.licenseType,
        license.maxDevices,
        _ms(license.issuedAt),
        _ms(license.purchasedAt),
        license.updatesUntil == null ? null : _ms(license.updatesUntil!),
        license.expiresAt == null ? null : _ms(license.expiresAt!),
        license.appVersionMin,
        license.appVersionMax,
        license.keyId,
        license.status,
        _ms(license.createdAt),
      ],
    );
    _db.execute(
      'INSERT INTO DEVICES (id, license_id, installation_id, status, '
      'associated_at, released_at) VALUES (?, ?, ?, ?, ?, ?)',
      [_uuid.v4(), license.id, installationId, 'current', _ms(at), null],
    );
    recordEvent(
      eventType: 'license.issued',
      licenseId: license.id,
      detail:
          'Licence ${license.id} (${license.tokenMasked}) emise pour la '
          'commande ${order.orderNumber}',
      adminUsername: adminUsername,
      now: at,
    );
    return (token: issuance.token, license: license);
  }

  List<AdminLicense> listLicenses() => _db
      .select('SELECT * FROM LICENSES ORDER BY created_at DESC')
      .map(_licenseFromRow)
      .toList();

  AdminLicense? getLicense(String id) {
    final rows = _db.select('SELECT * FROM LICENSES WHERE id = ?', [id]);
    return rows.isEmpty ? null : _licenseFromRow(rows.first);
  }

  AdminLicense _licenseFromRow(Row row) => AdminLicense(
    id: row['id'] as String,
    orderId: row['order_id'] as String?,
    customerId: row['customer_id'] as String?,
    installationId: row['installation_id'] as String?,
    tokenMasked: row['token_masked'] as String,
    schemaVersion: row['schema_version'] as int,
    product: row['product'] as String,
    country: row['country'] as String,
    licenseType: row['license_type'] as String,
    maxDevices: row['max_devices'] as int,
    issuedAt: _date(row['issued_at'] as int),
    purchasedAt: _date(row['purchased_at'] as int),
    updatesUntil: row['updates_until'] == null
        ? null
        : _date(row['updates_until'] as int),
    expiresAt: row['expires_at'] == null
        ? null
        : _date(row['expires_at'] as int),
    appVersionMin: row['app_version_min'] as String?,
    appVersionMax: row['app_version_max'] as String?,
    keyId: row['key_id'] as String?,
    status: row['status'] as String,
    createdAt: _date(row['created_at'] as int),
  );

  List<AdminDevice> devicesForLicense(String licenseId) => _db
      .select(
        'SELECT * FROM DEVICES WHERE license_id = ? ORDER BY associated_at DESC',
        [licenseId],
      )
      .map(
        (row) => AdminDevice(
          id: row['id'] as String,
          licenseId: row['license_id'] as String,
          installationId: row['installation_id'] as String,
          status: row['status'] as String,
          associatedAt: _date(row['associated_at'] as int),
          releasedAt: row['released_at'] == null
              ? null
              : _date(row['released_at'] as int),
        ),
      )
      .toList();

  // -------------------------------------------------------------------------
  // Transfert d'appareil
  // -------------------------------------------------------------------------

  /// Transfere une licence vers un nouvel appareil.
  ///
  /// Procedure administrative (cahier des charges §7) : verification de la
  /// licence existante (active, appareil actuel enregistre), enregistrement
  /// de l'ancien appareil (libere), generation d'une nouvelle licence liee
  /// au nouvel appareil, conservation de l'historique. Il n'y a pas de
  /// revocation distante en mode hors ligne : l'ancienne licence reste
  /// techniquement valable sur l'ancien appareil, elle est simplement
  /// marquee `transferred` dans le suivi administratif.
  Future<({String token, AdminLicense license})> transferLicense({
    required String licenseId,
    required String newInstallationId,
    required SimpleKeyPair keyPair,
    String? reason,
    String? adminUsername,
    DateTime? now,
    LicenseVerifier Function(String installationId)? verifyWith,
  }) async {
    final old = getLicense(licenseId);
    if (old == null) {
      throw ArgumentError('Licence introuvable : $licenseId');
    }
    if (old.status != 'active') {
      throw StateError(
        'La licence ${old.id} n\'est pas active (statut : ${old.status}).',
      );
    }
    if (old.installationId == null || old.installationId!.isEmpty) {
      throw StateError('La licence ${old.id} n\'est liee a aucun appareil.');
    }
    final currentDevices = devicesForLicense(licenseId)
        .where((d) => d.status == 'current')
        .toList();
    if (currentDevices.isEmpty ||
        currentDevices.first.installationId != old.installationId) {
      throw StateError(
        'L\'appareil actuel de la licence ${old.id} n\'est pas enregistre.',
      );
    }
    if (newInstallationId.trim().isEmpty ||
        newInstallationId == old.installationId) {
      throw ArgumentError(
        'Le nouvel identifiant d\'installation doit etre different de l\'ancien.',
      );
    }
    final order = old.orderId == null ? null : getOrder(old.orderId!);
    if (order == null) {
      throw StateError(
        'La commande d\'origine de la licence ${old.id} est introuvable.',
      );
    }
    final at = (now ?? DateTime.now()).toUtc();
    final issuance = await issueLicenseToken(
      keyPair: keyPair,
      now: at,
      customer: old.customerId == null
          ? null
          : getCustomer(old.customerId!)?.name,
      installationId: newInstallationId,
      purchasedAt: old.purchasedAt,
    );
    final verifier =
        verifyWith?.call(newInstallationId) ??
        LicenseVerifier(installationId: newInstallationId);
    final validation = await verifier.verify(issuance.token);
    if (!validation.isValid) {
      throw StateError(
        'La nouvelle licence ne verifie pas (${validation.reason}) : '
        'le transfert a ete annule.',
      );
    }
    final payload = validation.payload!;
    final newLicense = AdminLicense(
      id: payload.licenseId,
      orderId: order.id,
      customerId: order.customerId,
      installationId: newInstallationId,
      tokenMasked: maskLicenseToken(issuance.token),
      schemaVersion: payload.schemaVersion,
      product: payload.product,
      country: payload.country,
      licenseType: payload.licenseType,
      maxDevices: payload.maxDevices,
      issuedAt: payload.issuedAt,
      purchasedAt: payload.purchasedAt,
      updatesUntil: payload.updatesUntil,
      expiresAt: payload.expiresAt,
      appVersionMin: payload.appVersionMin,
      appVersionMax: payload.appVersionMax,
      keyId: payload.keyId,
      status: 'active',
      createdAt: at,
    );
    _db.execute('BEGIN');
    try {
      _db.execute(
        "UPDATE LICENSES SET status = 'transferred' WHERE id = ?",
        [old.id],
      );
      _db.execute(
        "UPDATE DEVICES SET status = 'released', released_at = ? "
        'WHERE license_id = ? AND status = ?',
        [_ms(at), old.id, 'current'],
      );
      _db.execute(
        'INSERT INTO LICENSES (id, order_id, customer_id, installation_id, '
        'token_masked, schema_version, product, country, license_type, '
        'max_devices, issued_at, purchased_at, updates_until, expires_at, '
        'app_version_min, app_version_max, key_id, status, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newLicense.id,
          newLicense.orderId,
          newLicense.customerId,
          newLicense.installationId,
          newLicense.tokenMasked,
          newLicense.schemaVersion,
          newLicense.product,
          newLicense.country,
          newLicense.licenseType,
          newLicense.maxDevices,
          _ms(newLicense.issuedAt),
          _ms(newLicense.purchasedAt),
          newLicense.updatesUntil == null
              ? null
              : _ms(newLicense.updatesUntil!),
          newLicense.expiresAt == null ? null : _ms(newLicense.expiresAt!),
          newLicense.appVersionMin,
          newLicense.appVersionMax,
          newLicense.keyId,
          newLicense.status,
          _ms(newLicense.createdAt),
        ],
      );
      _db.execute(
        'INSERT INTO DEVICES (id, license_id, installation_id, status, '
        'associated_at, released_at) VALUES (?, ?, ?, ?, ?, ?)',
        [_uuid.v4(), newLicense.id, newInstallationId, 'current', _ms(at), null],
      );
      _db.execute(
        'INSERT INTO LICENSE_TRANSFERS (id, license_id, '
        'old_installation_id, new_installation_id, reason, transferred_at, '
        'admin_username) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          _uuid.v4(),
          old.id,
          old.installationId,
          newInstallationId,
          reason?.trim().isEmpty == true ? null : reason?.trim(),
          _ms(at),
          adminUsername,
        ],
      );
      _db.execute('COMMIT');
    } catch (e) {
      _db.execute('ROLLBACK');
      rethrow;
    }
    recordEvent(
      eventType: 'license.transferred',
      licenseId: newLicense.id,
      detail:
          'Licence ${old.id} transferee de ${old.installationId} vers '
          '$newInstallationId (nouvelle licence ${newLicense.id})',
      adminUsername: adminUsername,
      now: at,
    );
    return (token: issuance.token, license: newLicense);
  }

  List<LicenseTransfer> listTransfers() => _db
      .select(
        'SELECT * FROM LICENSE_TRANSFERS ORDER BY transferred_at DESC',
      )
      .map(
        (row) => LicenseTransfer(
          id: row['id'] as String,
          licenseId: row['license_id'] as String,
          oldInstallationId: row['old_installation_id'] as String,
          newInstallationId: row['new_installation_id'] as String,
          reason: row['reason'] as String?,
          transferredAt: _date(row['transferred_at'] as int),
          adminUsername: row['admin_username'] as String?,
        ),
      )
      .toList();

  // -------------------------------------------------------------------------
  // Journal, versions, tableau de bord
  // -------------------------------------------------------------------------

  /// Journalise une action administrative. Le [detail] ne doit jamais
  /// contenir un jeton de licence complet (masque uniquement).
  void recordEvent({
    String? licenseId,
    required String eventType,
    required String detail,
    String? adminUsername,
    DateTime? now,
  }) {
    _db.execute(
      'INSERT INTO LICENSE_EVENTS (id, license_id, event_type, detail, '
      'created_at, admin_username) VALUES (?, ?, ?, ?, ?, ?)',
      [
        _uuid.v4(),
        licenseId,
        eventType,
        detail,
        _ms((now ?? DateTime.now()).toUtc()),
        adminUsername,
      ],
    );
  }

  List<LicenseEvent> listEvents({String? licenseId}) {
    final rows = licenseId == null
        ? _db.select(
            'SELECT * FROM LICENSE_EVENTS ORDER BY created_at DESC LIMIT 200',
          )
        : _db.select(
            'SELECT * FROM LICENSE_EVENTS WHERE license_id = ? '
            'ORDER BY created_at DESC',
            [licenseId],
          );
    return rows
        .map(
          (row) => LicenseEvent(
            id: row['id'] as String,
            licenseId: row['license_id'] as String?,
            eventType: row['event_type'] as String,
            detail: row['detail'] as String,
            createdAt: _date(row['created_at'] as int),
            adminUsername: row['admin_username'] as String?,
          ),
        )
        .toList();
  }

  AppRelease recordAppRelease({
    required String version,
    required int buildNumber,
    required String type,
    String? apkPath,
    String? notes,
    DateTime? now,
  }) {
    if (type != 'debug' && type != 'release') {
      throw ArgumentError('Type de version : debug ou release.');
    }
    final at = (now ?? DateTime.now()).toUtc();
    final release = AppRelease(
      id: _uuid.v4(),
      version: version,
      buildNumber: buildNumber,
      type: type,
      apkPath: apkPath,
      createdAt: at,
      notes: notes,
    );
    _db.execute(
      'INSERT INTO APP_RELEASES (id, version, build_number, type, apk_path, '
      'created_at, notes) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        release.id,
        release.version,
        release.buildNumber,
        release.type,
        release.apkPath,
        _ms(release.createdAt),
        release.notes,
      ],
    );
    return release;
  }

  List<AppRelease> listReleases() => _db
      .select('SELECT * FROM APP_RELEASES ORDER BY created_at DESC')
      .map(
        (row) => AppRelease(
          id: row['id'] as String,
          version: row['version'] as String,
          buildNumber: row['build_number'] as int,
          type: row['type'] as String,
          apkPath: row['apk_path'] as String?,
          createdAt: _date(row['created_at'] as int),
          notes: row['notes'] as String?,
        ),
      )
      .toList();

  DashboardStats dashboard({DateTime? now}) {
    final at = (now ?? DateTime.now()).toUtc();
    final nowMs = _ms(at);
    int count(String table, [String? where]) {
      final sql = where == null
          ? 'SELECT COUNT(*) AS n FROM $table'
          : 'SELECT COUNT(*) AS n FROM $table WHERE $where';
      return _db.select(sql).first['n'] as int;
    }

    final revenue =
        _db
            .select(
              'SELECT COALESCE(SUM(price_paid_cents), 0) AS s FROM ORDERS '
              "WHERE payment_status = 'paid'",
            )
            .first['s']
            as int;
    return DashboardStats(
      customers: count('CUSTOMERS'),
      orders: count('ORDERS'),
      licenses: count('LICENSES'),
      revenuePaidCents: revenue,
      ordersPaid: count('ORDERS', "payment_status = 'paid'"),
      ordersPending: count('ORDERS', "payment_status = 'pending'"),
      licensesActive: count('LICENSES', "status = 'active'"),
      licensesTransferred: count('LICENSES', "status = 'transferred'"),
      supportOngoing: _db
          .select(
            'SELECT COUNT(*) AS n FROM ORDERS WHERE support_end >= ?',
            [nowMs],
          )
          .first['n'] as int,
      supportEnded: _db
          .select(
            'SELECT COUNT(*) AS n FROM ORDERS WHERE support_end < ?',
            [nowMs],
          )
          .first['n'] as int,
    );
  }

  // -------------------------------------------------------------------------
  // Export CSV, sauvegarde / restauration
  // -------------------------------------------------------------------------

  /// Exporte une table en CSV (texte). Les jetons complets ne sont jamais
  /// exportes : LICENSES ne contient que la version masquee.
  String exportCsv(String table) {
    final allowed = {'CUSTOMERS', 'ORDERS', 'LICENSES'};
    if (!allowed.contains(table)) {
      throw ArgumentError('Export possible : customers, orders, licenses.');
    }
    final rows = _db.select('SELECT * FROM $table ORDER BY created_at DESC');
    if (rows.isEmpty) return '';
    final columns = rows.first.keys.toList();
    final buffer = StringBuffer()..writeln(columns.join(';'));
    for (final row in rows) {
      buffer.writeln(
        columns.map((c) => _csvCell(row[c])).join(';'),
      );
    }
    return buffer.toString();
  }

  String _csvCell(Object? value) {
    if (value == null) return '';
    final text = value.toString();
    if (text.contains(';') ||
        text.contains('"') ||
        text.contains('\n') ||
        text.contains('\r')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  /// Sauvegarde la base administrative (copie du fichier, apres controle
  /// d'integrite). Inutilisable sur une base en memoire.
  void backupTo(String outPath) {
    if (path == ':memory:') {
      throw StateError('Impossible de sauvegarder une base en memoire.');
    }
    _checkIntegrity();
    File(path).copySync(outPath);
  }

  /// Restaure une sauvegarde dans [targetPath] (apres controle d'integrite
  /// et verification que c'est bien une base administrative).
  static void restoreFrom(String backupPath, String targetPath) {
    final backup = File(backupPath);
    if (!backup.existsSync()) {
      throw ArgumentError('Sauvegarde introuvable : $backupPath');
    }
    final db = sqlite3.open(backupPath, mode: OpenMode.readOnly);
    try {
      final integrity = db.select('PRAGMA integrity_check');
      if (integrity.isEmpty || integrity.first['integrity_check'] != 'ok') {
        throw StateError('Sauvegarde corrompue (integrite SQLite en echec).');
      }
      final tables = db
          .select(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND "
            "name = 'PRICING_HISTORY'",
          )
          .length;
      if (tables == 0) {
        throw StateError(
          'Ce fichier n\'est pas une base administrative TADBIRI.',
        );
      }
    } on SqliteException {
      // Fichier illisible ou pas une base SQLite : message clair, pas
      // d'exception technique brute pour l'administrateur.
      throw StateError('Ce fichier n\'est pas une sauvegarde valide.');
    } finally {
      db.close();
    }
    final parent = File(targetPath).parent;
    if (parent.path.isNotEmpty && parent.path != '.') {
      parent.createSync(recursive: true);
    }
    backup.copySync(targetPath);
  }

  void _checkIntegrity() {
    final result = _db.select('PRAGMA integrity_check');
    if (result.isEmpty || result.first['integrity_check'] != 'ok') {
      throw StateError('Base administrative corrompue (integrite SQLite).');
    }
  }

  // -------------------------------------------------------------------------
  // Comptes administrateurs (acces brut pour admin_auth.dart)
  // -------------------------------------------------------------------------

  AdminUserRow? getAdminUser(String username) {
    final rows = _db.select(
      'SELECT * FROM ADMIN_USERS WHERE username = ?',
      [username],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return AdminUserRow(
      username: row['username'] as String,
      passwordHash: row['password_hash'] as String,
      salt: row['salt'] as String,
      iterations: row['iterations'] as int,
      failedAttempts: row['failed_attempts'] as int,
      lockedUntil: row['locked_until'] == null
          ? null
          : _date(row['locked_until'] as int),
      createdAt: _date(row['created_at'] as int),
    );
  }

  bool get hasAdmin =>
      (_db.select('SELECT COUNT(*) AS n FROM ADMIN_USERS').first['n'] as int) >
      0;

  List<String> listAdminUsernames() => _db
      .select('SELECT username FROM ADMIN_USERS ORDER BY username')
      .map((row) => row['username'] as String)
      .toList();

  void createAdminUser({
    required String username,
    required String passwordHash,
    required String salt,
    required int iterations,
    DateTime? now,
  }) {
    _db.execute(
      'INSERT INTO ADMIN_USERS (username, password_hash, salt, iterations, '
      'failed_attempts, locked_until, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [
        username,
        passwordHash,
        salt,
        iterations,
        0,
        null,
        _ms((now ?? DateTime.now()).toUtc()),
      ],
    );
  }

  void updateAdminFailures({
    required String username,
    required int failedAttempts,
    DateTime? lockedUntil,
  }) {
    _db.execute(
      'UPDATE ADMIN_USERS SET failed_attempts = ?, locked_until = ? '
      'WHERE username = ?',
      [
        failedAttempts,
        lockedUntil == null ? null : _ms(lockedUntil),
        username,
      ],
    );
  }

  void resetAdminFailures(String username) {
    _db.execute(
      'UPDATE ADMIN_USERS SET failed_attempts = 0, locked_until = NULL '
      'WHERE username = ?',
      [username],
    );
  }
}
