// TADBIRI License Manager — outil administratif en ligne de commande.
//
// Base administrative SQLite separee de la base des commerces
// (`tadbiri-admin.db` par defaut, dans le repertoire courant, jamais
// commitee). Offre unique : 400 DH configurable, licence permanente,
// mises a jour 12 mois, assistance 7 jours, paiement manuel.
//
// Usage :
//   dart run tools/license_manager.dart init
//   dart run tools/license_manager.dart login
//   dart run tools/license_manager.dart dashboard
//   dart run tools/license_manager.dart price [--set 450]
//   dart run tools/license_manager.dart customer add --name "Nom" \
//       --business "Commerce" --city "Casablanca" --phone "0600000000"
//   dart run tools/license_manager.dart order add --customer <id>
//   dart run tools/license_manager.dart license issue \
//       --order TDB-2026-0001 --installation <id> [--out licence.tdbl]
//   dart run tools/license_manager.dart transfer --license <id> \
//       --new-installation <id>
//
// Toutes les commandes sauf `init`, `login` et `help` exigent une session
// administrateur (voir `login`, valable 8 h). Le mot de passe est demande
// a l'invite : il n'apparait ni dans l'historique du shell ni dans les
// journaux. Limite connue : sous Windows, le mot de passe tape reste
// visible a l'ecran pendant la saisie.
//
// Les licences emises ici sont des licences de TEST tant que le depot
// Windows n'a pas ete resynchronise sur l'historique purge (rotation de
// cle du 2026-12-03) : ne pas emettre de licence commerciale avant cela.
//
// Voir `docs/06-license-manager.md` (ADR-26).
import 'dart:io';

import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:tadbiri/features/licensing/domain/license.dart';

import 'admin_auth.dart';
import 'admin_db.dart';
import 'license_issuer.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    _usage();
    exit(64);
  }
  final command = args.first;
  if (command == 'help' || command == '--help' || command == '-h') {
    _usage();
    return;
  }

  final rest = args.skip(1).toList();
  final options = _parseOptions(rest);
  // Arguments positionnels : on saute chaque option ET sa valeur.
  final positional = <String>[];
  for (var i = 0; i < rest.length; i++) {
    final arg = rest[i];
    if (arg.startsWith('--')) {
      i++; // saute la valeur de l'option
    } else {
      positional.add(arg);
    }
  }
  final dbPath = options['db'] ?? defaultAdminDbPath;

  try {
    switch (command) {
      case 'init':
        await _init(dbPath);
      case 'login':
        await _login(dbPath, options);
      case 'logout':
        _logout(dbPath);
      case 'dashboard':
        _withSession(dbPath, (db, admin) => _dashboard(db));
      case 'price':
        _withSession(dbPath, (db, admin) => _price(db, admin, options));
      case 'customer':
        _withSession(
          dbPath,
          (db, admin) => _customer(db, admin, positional, options),
        );
      case 'order':
        _withSession(
          dbPath,
          (db, admin) => _order(db, admin, positional, options),
        );
      case 'license':
        await _withSessionAsync(
          dbPath,
          (db, admin) => _license(db, admin, positional, options),
        );
      case 'transfer':
        await _withSessionAsync(
          dbPath,
          (db, admin) => _transfer(db, admin, options),
        );
      case 'export':
        _withSession(dbPath, (db, admin) => _export(db, options));
      case 'backup':
        _withSession(dbPath, (db, admin) => _backup(db, options));
      case 'restore':
        _withSession(dbPath, (db, admin) => _restore(dbPath, options));
      case 'release':
        _withSession(dbPath, (db, admin) => _release(db, positional, options));
      case 'admin':
        await _withSessionAsync(
          dbPath,
          (db, admin) => _admin(db, admin, positional, options),
          allowFirstAdmin: true,
        );
      default:
        stderr.writeln('Commande inconnue : $command');
        _usage();
        exit(64);
    }
  } on ArgumentError catch (e) {
    stderr.writeln('Erreur : ${e.message}');
    exit(1);
  } on StateError catch (e) {
    stderr.writeln('Erreur : ${e.message}');
    exit(1);
  }
}

void _usage() {
  stdout.writeln('''
TADBIRI License Manager — outil administratif (CLI Dart).

Usage :
  dart run tools/license_manager.dart [--db <base>] <commande> [options]

Commandes :
  init                  Creer la base administrative et le 1er admin
  login                 Ouvrir une session administrateur (8 h)
  logout                Fermer la session
  dashboard             Resume : clients, commandes, licences, CA, assistances
  price [--set <DH>]    Voir le prix actuel et l'historique, ou le modifier
  customer add|list|show
  order add|list|show|pay
  license issue|list|show|verify
  transfer              Transferer une licence vers un nouvel appareil
  export --type <table> --out <fichier.csv>
  backup --out <fichier> | restore --from <fichier>
  release add|list      Suivre les versions de l'application
  admin create|list     Gerer les administrateurs
  help                  Cette aide

Options globales : --db <chemin> (defaut : tadbiri-admin.db)
Exemples dans docs/06-license-manager.md.
''');
}

Map<String, String> _parseOptions(List<String> args) {
  final result = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg.startsWith('--') && i + 1 < args.length) {
      result[arg.substring(2)] = args[i + 1];
      i++;
    }
  }
  return result;
}

String _required(Map<String, String> options, String name) {
  final value = options[name];
  if (value == null || value.trim().isEmpty) {
    throw ArgumentError('Option --$name manquante.');
  }
  return value;
}

DateTime? _parseDate(String? value) {
  if (value == null || value.isEmpty) return null;
  final millis = int.tryParse(value);
  if (millis != null) {
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }
  return DateTime.tryParse(value)?.toUtc();
}

String _fmtDate(DateTime date) =>
    date.toUtc().toIso8601String().substring(0, 10);

// ---------------------------------------------------------------------------
// Session
// ---------------------------------------------------------------------------

/// Ouvre la base et verifie la session, puis execute [action].
/// Si [allowFirstAdmin] est vrai et qu'aucun administrateur n'existe
/// encore, la session n'est pas exigee (creation du 1er admin).
void _withSession(
  String dbPath,
  void Function(AdminDatabase db, String? admin) action, {
  bool allowFirstAdmin = false,
}) {
  final db = AdminDatabase.open(dbPath);
  try {
    final admin = _requireSession(
      db,
      dbPath,
      allowFirstAdmin: allowFirstAdmin,
    );
    action(db, admin);
  } finally {
    db.close();
  }
}

Future<void> _withSessionAsync(
  String dbPath,
  Future<void> Function(AdminDatabase db, String? admin) action, {
  bool allowFirstAdmin = false,
}) async {
  final db = AdminDatabase.open(dbPath);
  try {
    final admin = _requireSession(
      db,
      dbPath,
      allowFirstAdmin: allowFirstAdmin,
    );
    await action(db, admin);
  } finally {
    db.close();
  }
}

String? _requireSession(
  AdminDatabase db,
  String dbPath, {
  bool allowFirstAdmin = false,
}) {
  final sessionPath = AdminAuth.sessionPathFor(dbPath);
  final username = AdminAuth.readSessionUsername(sessionPath);
  if (username != null) return username;
  if (allowFirstAdmin && !db.hasAdmin) return null;
  stderr.writeln(
    'Session administrateur requise. Lancez : '
    'dart run tools/license_manager.dart login',
  );
  exit(65);
}

String? _prompt(String label) {
  stdout.write('$label : ');
  final line = stdin.readLineSync();
  if (line == null || line.trim().isEmpty) return null;
  return line.trim();
}

Future<SimpleKeyPair> _signingKeyPair() async {
  try {
    return await loadLicenseSigningKeyPair();
  } on StateError {
    stderr.writeln(
      'Cle privee introuvable (.keys/license_private.key). Lancez d\'abord : '
      'dart run tools/license_tool.dart init',
    );
    exit(66);
  }
}

// ---------------------------------------------------------------------------
// init / login / logout
// ---------------------------------------------------------------------------

Future<void> _init(String dbPath) async {
  final db = AdminDatabase.open(dbPath);
  try {
    final price = db.currentPrice();
    stdout.writeln('Base administrative creee : $dbPath');
    stdout.writeln(
      'Prix initial : ${formatCents(price.priceCents)} ${price.currency} '
      '(a compter du ${_fmtDate(price.effectiveFrom)})',
    );
    if (db.hasAdmin) {
      stdout.writeln('Un administrateur existe deja. Connectez-vous : login');
      return;
    }
    stdout.writeln('');
    stdout.writeln('Creation du premier administrateur :');
    final username = _prompt('Nom d\'utilisateur (defaut : admin)') ?? 'admin';
    final password = _prompt('Mot de passe (8 caracteres minimum)');
    final confirm = _prompt('Confirmer le mot de passe');
    if (password == null || confirm == null || password != confirm) {
      stderr.writeln('Les mots de passe ne correspondent pas.');
      exit(1);
    }
    final auth = AdminAuth(db);
    await auth.createAdmin(username: username, password: password);
    stdout.writeln('Administrateur "$username" cree.');
    stdout.writeln('Connectez-vous : dart run tools/license_manager.dart login');
  } finally {
    db.close();
  }
}

Future<void> _login(String dbPath, Map<String, String> options) async {
  final db = AdminDatabase.open(dbPath);
  try {
    final auth = AdminAuth(db);
    if (!auth.hasAdmin) {
      stderr.writeln('Aucun administrateur. Lancez d\'abord : init');
      exit(65);
    }
    final username =
        options['username'] ?? _prompt('Nom d\'utilisateur');
    final password = _prompt('Mot de passe');
    if (username == null || password == null) {
      stderr.writeln('Nom d\'utilisateur et mot de passe requis.');
      exit(65);
    }
    final result = await auth.verify(username: username, password: password);
    switch (result.outcome) {
      case AdminAuthOutcome.success:
        AdminAuth.writeSession(
          AdminAuth.sessionPathFor(dbPath),
          result.username!,
        );
        stdout.writeln(
          'Connecte en tant que ${result.username} '
          '(session valable ${adminSessionValidity.inHours} h).',
        );
      case AdminAuthOutcome.wrongPassword:
        stderr.writeln(
          'Mot de passe incorrect '
          '(${result.remainingAttempts} essai(s) restant(s)).',
        );
        exit(65);
      case AdminAuthOutcome.locked:
        stderr.writeln(
          'Compte verrouille. Reessayez dans '
          '${result.lockedFor!.inSeconds} s.',
        );
        exit(65);
      case AdminAuthOutcome.noUser:
        stderr.writeln('Administrateur inconnu : $username');
        exit(65);
    }
  } finally {
    db.close();
  }
}

void _logout(String dbPath) {
  AdminAuth.clearSession(AdminAuth.sessionPathFor(dbPath));
  stdout.writeln('Session fermee.');
}

// ---------------------------------------------------------------------------
// Tableau de bord et prix
// ---------------------------------------------------------------------------

void _dashboard(AdminDatabase db) {
  final stats = db.dashboard();
  stdout.writeln('Tableau de bord TADBIRI');
  stdout.writeln('  Clients                   : ${stats.customers}');
  stdout.writeln('  Commandes                 : ${stats.orders}');
  stdout.writeln('  Licences emises           : ${stats.licenses}');
  stdout.writeln(
    '  Chiffre d\'affaires (paye) : ${formatCents(stats.revenuePaidCents)}',
  );
  stdout.writeln('  Commandes payees          : ${stats.ordersPaid}');
  stdout.writeln('  Commandes en attente      : ${stats.ordersPending}');
  stdout.writeln('  Licences actives          : ${stats.licensesActive}');
  stdout.writeln('  Licences transferees      : ${stats.licensesTransferred}');
  stdout.writeln('  Assistances en cours      : ${stats.supportOngoing}');
  stdout.writeln('  Assistances terminees     : ${stats.supportEnded}');
}

void _price(
  AdminDatabase db,
  String? admin,
  Map<String, String> options,
) {
  final set = options['set'];
  if (set != null) {
    final cents = dhToCents(set);
    final entry = db.setPrice(
      priceCents: cents,
      currency: options['currency'] ?? adminDefaultCurrency,
      effectiveFrom: _parseDate(options['effective-from']),
      createdBy: admin,
    );
    stdout.writeln(
      'Nouveau prix : ${formatCents(entry.priceCents)} ${entry.currency} '
      'a compter du ${_fmtDate(entry.effectiveFrom)}.',
    );
    stdout.writeln(
      'Les commandes deja enregistrees conservent leur prix paye.',
    );
    return;
  }
  final current = db.currentPrice();
  stdout.writeln(
    'Prix actuel : ${formatCents(current.priceCents)} ${current.currency} '
    '(en vigueur depuis le ${_fmtDate(current.effectiveFrom)})',
  );
  stdout.writeln('Historique des prix :');
  for (final entry in db.pricingHistory()) {
    stdout.writeln(
      '  ${_fmtDate(entry.effectiveFrom)}  ${formatCents(entry.priceCents)} '
      '${entry.currency}  (${entry.createdBy ?? 'systeme'})',
    );
  }
}

// ---------------------------------------------------------------------------
// Clients
// ---------------------------------------------------------------------------

void _customer(
  AdminDatabase db,
  String? admin,
  List<String> positional,
  Map<String, String> options,
) {
  final sub = positional.isEmpty ? 'list' : positional.first;
  switch (sub) {
    case 'add':
      final customer = db.createCustomer(
        name: _required(options, 'name'),
        businessName: _required(options, 'business'),
        city: _required(options, 'city'),
        phone: _required(options, 'phone'),
        address: options['address'],
        notes: options['notes'],
      );
      stdout.writeln('Client cree : ${customer.id}');
      stdout.writeln('  ${customer.name} — ${customer.businessName}, ${customer.city}');
    case 'list':
      final customers = db.listCustomers();
      if (customers.isEmpty) {
        stdout.writeln('Aucun client.');
        return;
      }
      for (final c in customers) {
        stdout.writeln('${c.id}  ${c.name} — ${c.businessName}, ${c.city} (${c.phone})');
      }
    case 'show':
      final id = positional.length > 1 ? positional[1] : null;
      if (id == null) throw ArgumentError('Usage : customer show <id>');
      final c = db.getCustomer(id);
      if (c == null) throw ArgumentError('Client introuvable : $id');
      stdout.writeln('Client : ${c.id}');
      stdout.writeln('  Nom       : ${c.name}');
      stdout.writeln('  Commerce  : ${c.businessName}');
      stdout.writeln('  Ville     : ${c.city}');
      stdout.writeln('  Telephone : ${c.phone}');
      stdout.writeln('  Adresse   : ${c.address ?? '—'}');
      stdout.writeln('  Cree le   : ${_fmtDate(c.createdAt)}');
      stdout.writeln('  Notes     : ${c.notes ?? '—'}');
    default:
      throw ArgumentError('Sous-commande client : add, list ou show.');
  }
}

// ---------------------------------------------------------------------------
// Commandes
// ---------------------------------------------------------------------------

AdminOrder _resolveOrder(AdminDatabase db, String ref) {
  return db.getOrderByNumber(ref) ?? db.getOrder(ref) ??
      (throw ArgumentError('Commande introuvable : $ref'));
}

void _order(
  AdminDatabase db,
  String? admin,
  List<String> positional,
  Map<String, String> options,
) {
  final sub = positional.isEmpty ? 'list' : positional.first;
  switch (sub) {
    case 'add':
      final price = options['price'] == null
          ? null
          : dhToCents(options['price']!);
      final order = db.createOrder(
        customerId: _required(options, 'customer'),
        priceCents: price,
        currency: options['currency'],
        paymentStatus: options['payment-status'] ?? 'pending',
        paymentMethod: options['payment-method'],
        purchasedAt: _parseDate(options['purchased-at']),
        supportStart: _parseDate(options['support-start']),
      );
      _printOrder(db, order);
      if (price != null) {
        stdout.writeln(
          'Prix exceptionnel pour cette commande uniquement : '
          'le prix actuel n\'a pas change.',
        );
      }
    case 'list':
      final orders = db.listOrders();
      if (orders.isEmpty) {
        stdout.writeln('Aucune commande.');
        return;
      }
      for (final o in orders) {
        stdout.writeln(
          '${o.orderNumber}  ${formatCents(o.pricePaidCents)} ${o.currency}  '
          '${o.paymentStatus}  (mises a jour jusqu\'au ${_fmtDate(o.updatesEnd)})',
        );
      }
    case 'show':
      final ref = positional.length > 1 ? positional[1] : null;
      if (ref == null) throw ArgumentError('Usage : order show <numero>');
      _printOrder(db, _resolveOrder(db, ref));
    case 'pay':
      final ref = positional.length > 1 ? positional[1] : null;
      if (ref == null) throw ArgumentError('Usage : order pay <numero>');
      final order = db.markOrderPaid(
        orderId: _resolveOrder(db, ref).id,
        paymentMethod: options['payment-method'],
      );
      stdout.writeln('Commande ${order.orderNumber} marquee payee.');
      _printOrder(db, order);
    default:
      throw ArgumentError('Sous-commande order : add, list, show ou pay.');
  }
}

void _printOrder(AdminDatabase db, AdminOrder order) {
  final customer = db.getCustomer(order.customerId);
  stdout.writeln('Commande : ${order.orderNumber}');
  stdout.writeln('  Client       : ${customer?.name ?? order.customerId}');
  stdout.writeln('  Produit      : ${order.product}');
  stdout.writeln('  Prix paye    : ${formatCents(order.pricePaidCents)} ${order.currency}');
  stdout.writeln('  Commande le  : ${_fmtDate(order.orderDate)}');
  stdout.writeln('  Paiement     : ${order.paymentStatus}'
      '${order.paymentMethod == null ? '' : ' (${order.paymentMethod})'}'
      '${order.paidAt == null ? '' : ' le ${_fmtDate(order.paidAt!)}'}');
  stdout.writeln(
    '  Mises a jour : du ${_fmtDate(order.updatesStart)} au ${_fmtDate(order.updatesEnd)}',
  );
  stdout.writeln(
    '  Assistance   : du ${_fmtDate(order.supportStart)} au ${_fmtDate(order.supportEnd)}',
  );
}

// ---------------------------------------------------------------------------
// Licences
// ---------------------------------------------------------------------------

Future<void> _license(
  AdminDatabase db,
  String? admin,
  List<String> positional,
  Map<String, String> options,
) async {
  final sub = positional.isEmpty ? 'list' : positional.first;
  switch (sub) {
    case 'issue':
      final order = _resolveOrder(db, _required(options, 'order'));
      final installationId = _required(options, 'installation');
      final keyPair = await _signingKeyPair();
      final result = await db.issueLicense(
        orderId: order.id,
        installationId: installationId,
        keyPair: keyPair,
        adminUsername: admin,
      );
      stdout.writeln('Licence emise : ${result.license.id}');
      stdout.writeln('  Commande      : ${order.orderNumber}');
      stdout.writeln('  Appareil      : $installationId');
      stdout.writeln('  Mises a jour  : jusqu\'au ${_fmtDate(result.license.updatesUntil!)}');
      stdout.writeln('  Jeton         : ${result.token}');
      _writeTokenFile(options['out'], result.token);
    case 'list':
      final licenses = db.listLicenses();
      if (licenses.isEmpty) {
        stdout.writeln('Aucune licence.');
        return;
      }
      for (final l in licenses) {
        stdout.writeln(
          '${l.id}  ${l.status}  ${l.product} (${l.country})  '
          'appareil : ${l.installationId ?? 'non lie'}  ${l.tokenMasked}',
        );
      }
    case 'show':
      final id = positional.length > 1 ? positional[1] : null;
      if (id == null) throw ArgumentError('Usage : license show <id>');
      final l = db.getLicense(id);
      if (l == null) throw ArgumentError('Licence introuvable : $id');
      stdout.writeln('Licence : ${l.id}');
      stdout.writeln('  Statut       : ${l.status}');
      stdout.writeln('  Format       : v${l.schemaVersion}');
      stdout.writeln('  Produit      : ${l.product} (${l.country})');
      stdout.writeln('  Type         : ${l.licenseType}');
      stdout.writeln('  Achetee le   : ${_fmtDate(l.purchasedAt)}');
      stdout.writeln(
        '  Mises a jour : ${l.updatesUntil == null ? '—' : 'jusqu\'au ${_fmtDate(l.updatesUntil!)}'}',
      );
      stdout.writeln('  Expiration   : ${l.expiresAt == null ? 'jamais (perpetuelle)' : _fmtDate(l.expiresAt!)}');
      stdout.writeln('  Cle          : ${l.keyId ?? '—'}');
      stdout.writeln('  Appareil     : ${l.installationId ?? 'non lie'}');
      stdout.writeln('  Jeton masque : ${l.tokenMasked}');
      stdout.writeln('  Appareils associes :');
      for (final d in db.devicesForLicense(l.id)) {
        stdout.writeln(
          '    ${d.installationId} (${d.status}, depuis le ${_fmtDate(d.associatedAt)})',
        );
      }
      stdout.writeln('  Historique :');
      for (final e in db.listEvents(licenseId: l.id)) {
        stdout.writeln('    ${_fmtDate(e.createdAt)}  ${e.eventType} — ${e.detail}');
      }
    case 'verify':
      final token = _required(options, 'key');
      final verifier = LicenseVerifier(
        installationId: options['installation'] ?? 'verification',
        appVersion: options['app-version'],
      );
      final result = await verifier.verify(token);
      if (result.isValid) {
        final p = result.payload!;
        stdout.writeln('VALIDE');
        stdout.writeln('  Licence : ${p.licenseId} (${p.product}, ${p.country})');
        stdout.writeln('  Mises a jour : jusqu\'au ${_fmtDate(p.updatesUntil!)}');
      } else {
        stdout.writeln('INVALIDE — ${result.reason} (${result.message})');
        exit(1);
      }
    default:
      throw ArgumentError('Sous-commande license : issue, list, show ou verify.');
  }
}

Future<void> _transfer(
  AdminDatabase db,
  String? admin,
  Map<String, String> options,
) async {
  final licenseId = _required(options, 'license');
  final newInstallationId = _required(options, 'new-installation');
  final keyPair = await _signingKeyPair();
  final result = await db.transferLicense(
    licenseId: licenseId,
    newInstallationId: newInstallationId,
    keyPair: keyPair,
    reason: options['reason'],
    adminUsername: admin,
  );
  stdout.writeln('Transfert effectue.');
  stdout.writeln('  Ancienne licence : $licenseId (statut : transferred)');
  stdout.writeln('  Nouvelle licence : ${result.license.id}');
  stdout.writeln('  Nouvel appareil  : $newInstallationId');
  stdout.writeln('  Jeton           : ${result.token}');
  _writeTokenFile(options['out'], result.token);
  stdout.writeln(
    'Rappel : en mode hors ligne, l\'ancienne licence n\'est pas revoquee '
    'a distance ; elle est simplement marquee transferee dans le suivi.',
  );
}

/// Ecrit le jeton dans un fichier `.tdbl` (texte contenant le jeton).
void _writeTokenFile(String? outPath, String token) {
  if (outPath == null) return;
  File(outPath).writeAsStringSync('$token\n');
  stdout.writeln('  Fichier .tdbl : $outPath');
}

// ---------------------------------------------------------------------------
// Export, sauvegarde, versions, administrateurs
// ---------------------------------------------------------------------------

void _export(AdminDatabase db, Map<String, String> options) {
  final type = _required(options, 'type');
  final table = switch (type) {
    'customers' => 'CUSTOMERS',
    'orders' => 'ORDERS',
    'licenses' => 'LICENSES',
    _ => throw ArgumentError('Export possible : customers, orders, licenses.'),
  };
  final csv = db.exportCsv(table);
  final out = _required(options, 'out');
  File(out).writeAsStringSync(csv);
  stdout.writeln('Export $type -> $out');
}

void _backup(AdminDatabase db, Map<String, String> options) {
  final out = _required(options, 'out');
  db.backupTo(out);
  stdout.writeln('Sauvegarde de la base administrative -> $out');
}

void _restore(String dbPath, Map<String, String> options) {
  final from = _required(options, 'from');
  if (options['force'] != 'yes') {
    stdout.writeln(
      'La restauration remplacera la base actuelle ($dbPath).',
    );
    final answer = _prompt('Confirmer la restauration (oui/non)');
    if (answer == null || answer.toLowerCase() != 'oui') {
      stdout.writeln('Restauration annulee.');
      return;
    }
  }
  AdminDatabase.restoreFrom(from, dbPath);
  stdout.writeln('Base restauree depuis $from.');
}

void _release(
  AdminDatabase db,
  List<String> positional,
  Map<String, String> options,
) {
  final sub = positional.isEmpty ? 'list' : positional.first;
  switch (sub) {
    case 'add':
      final release = db.recordAppRelease(
        version: _required(options, 'version'),
        buildNumber: int.parse(_required(options, 'build')),
        type: _required(options, 'type'),
        apkPath: options['apk-path'],
        notes: options['notes'],
      );
      stdout.writeln(
        'Version enregistree : ${release.version} '
        '(build ${release.buildNumber}, ${release.type})',
      );
    case 'list':
      final releases = db.listReleases();
      if (releases.isEmpty) {
        stdout.writeln('Aucune version enregistree.');
        return;
      }
      for (final r in releases) {
        stdout.writeln(
          '${r.version} (build ${r.buildNumber}, ${r.type}) — ${_fmtDate(r.createdAt)}'
          '${r.apkPath == null ? '' : ' — ${r.apkPath}'}',
        );
      }
    default:
      throw ArgumentError('Sous-commande release : add ou list.');
  }
}

Future<void> _admin(
  AdminDatabase db,
  String? admin,
  List<String> positional,
  Map<String, String> options,
) async {
  final sub = positional.isEmpty ? 'list' : positional.first;
  switch (sub) {
    case 'create':
      final auth = AdminAuth(db);
      final username =
          options['username'] ?? _prompt('Nom d\'utilisateur');
      final password = _prompt('Mot de passe (8 caracteres minimum)');
      final confirm = _prompt('Confirmer le mot de passe');
      if (username == null || password == null || password != confirm) {
        stderr.writeln('Nom d\'utilisateur et mot de passe requis (identiques).');
        exit(1);
      }
      await auth.createAdmin(username: username, password: password);
      stdout.writeln('Administrateur "$username" cree.');
    case 'list':
      final names = db.listAdminUsernames();
      if (names.isEmpty) {
        stdout.writeln('Aucun administrateur.');
        return;
      }
      for (final name in names) {
        stdout.writeln('  $name');
      }
    default:
      throw ArgumentError('Sous-commande admin : create ou list.');
  }
}
