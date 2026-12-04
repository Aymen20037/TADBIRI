// Tests du TADBIRI License Manager (CLI Dart, premier increment).
//
// Base en memoire + paire de cles Ed25519 jetable : la cle publique de
// production n'est jamais utilisee ici. Aucune licence commerciale n'est
// emise dans ces tests.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

import '../../tools/admin_auth.dart';
import '../../tools/admin_db.dart';

Future<(SimpleKeyPair, String)> _testKeyPair() async {
  final keyPair = await Ed25519().newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  return (keyPair, base64Encode(publicKey.bytes));
}

AdminDatabase _openDb() => AdminDatabase.openInMemory();

String _customerId(AdminDatabase db) => db
    .createCustomer(
      name: 'Fatima Zahra',
      businessName: 'Epicerie Al Baraka',
      city: 'Casablanca',
      phone: '0661000000',
    )
    .id;

AdminOrder _order(
  AdminDatabase db,
  String customerId, {
  DateTime? purchasedAt,
  int? priceCents,
}) => db.createOrder(
  customerId: customerId,
  purchasedAt: purchasedAt,
  priceCents: priceCents,
);

void main() {
  group('Prix configurable', () {
    test('prix de lancement : 400 DH, MAD', () {
      final db = _openDb();
      addTearDown(db.close);
      final price = db.currentPrice();
      expect(price.priceCents, 40000);
      expect(price.currency, 'MAD');
      expect(db.pricingHistory(), hasLength(1));
    });

    test('modifier le prix actuel ajoute a l\'historique', () {
      final db = _openDb();
      addTearDown(db.close);
      db.setPrice(priceCents: 45000, createdBy: 'admin');
      expect(db.currentPrice().priceCents, 45000);
      expect(db.pricingHistory(), hasLength(2));
    });

    test('le prix d\'une commande ne change pas quand le prix actuel change',
        () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      expect(order.pricePaidCents, 40000);
      db.setPrice(priceCents: 50000, createdBy: 'admin');
      expect(db.currentPrice().priceCents, 50000);
      expect(db.getOrder(order.id)!.pricePaidCents, 40000);
    });

    test('prix exceptionnel uniquement au niveau de la commande', () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final order = _order(db, customerId, priceCents: 35000);
      expect(order.pricePaidCents, 35000);
      expect(db.currentPrice().priceCents, 40000);
    });

    test('dhToCents accepte 400, 400.50 et 400,50', () {
      expect(dhToCents('400'), 40000);
      expect(dhToCents('400.50'), 40050);
      expect(dhToCents('400,50'), 40050);
      expect(() => dhToCents('abc'), throwsFormatException);
      expect(() => dhToCents('-10'), throwsFormatException);
    });
  });

  group('Clients et commandes', () {
    test('creation et liste des clients', () {
      final db = _openDb();
      addTearDown(db.close);
      final id = _customerId(db);
      final customers = db.listCustomers();
      expect(customers, hasLength(1));
      expect(customers.first.id, id);
      expect(customers.first.businessName, 'Epicerie Al Baraka');
      expect(() => db.createCustomer(
        name: '',
        businessName: 'X',
        city: 'Y',
        phone: 'Z',
      ), throwsArgumentError);
    });

    test('dates de la commande : mises a jour +12 mois, assistance +7 jours',
        () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final order = _order(
        db,
        customerId,
        purchasedAt: DateTime.utc(2026, 12, 4),
      );
      expect(order.updatesStart, DateTime.utc(2026, 12, 4));
      expect(order.updatesEnd, DateTime.utc(2027, 12, 4));
      expect(order.supportStart, DateTime.utc(2026, 12, 4));
      expect(order.supportEnd, DateTime.utc(2026, 12, 11));
      expect(order.orderNumber, 'TDB-2026-0001');
    });

    test('numero de commande sequentiel', () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final first = _order(db, customerId);
      final second = _order(db, customerId);
      expect(first.orderNumber, 'TDB-2026-0001');
      expect(second.orderNumber, 'TDB-2026-0002');
    });

    test('commande pour un client inconnu refusee', () {
      final db = _openDb();
      addTearDown(db.close);
      expect(
        () => db.createOrder(customerId: 'inconnu'),
        throwsArgumentError,
      );
    });

    test('marquer une commande payee', () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      expect(order.isPaid, isFalse);
      final paid = db.markOrderPaid(
        orderId: order.id,
        paymentMethod: 'especes',
      );
      expect(paid.isPaid, isTrue);
      expect(paid.paymentMethod, 'especes');
      expect(paid.paidAt, isNotNull);
    });
  });

  group('Emission de licence', () {
    test('jeton v2 verifiable, enregistre masque, appareil courant',
        () async {
      final db = _openDb();
      addTearDown(db.close);
      final (keyPair, publicKey) = await _testKeyPair();
      final customerId = _customerId(db);
      final order = _order(
        db,
        customerId,
        purchasedAt: DateTime.utc(2026, 12, 4),
      );
      final result = await db.issueLicense(
        orderId: order.id,
        installationId: 'install-001',
        keyPair: keyPair,
        verifyWith: (id) => LicenseVerifier.withPublicKey(
          installationId: id,
          publicKeyBase64: publicKey,
        ),
      );
      // Le jeton verifie avec la cle publique de test.
      final verifier = LicenseVerifier.withPublicKey(
        installationId: 'install-001',
        publicKeyBase64: publicKey,
      );
      final validation = await verifier.verify(result.token);
      expect(validation.isValid, isTrue);
      expect(validation.payload!.schemaVersion, 2);
      expect(validation.payload!.licenseType, 'permanent');
      expect(validation.payload!.updatesUntil, DateTime.utc(2027, 12, 4));

      // En base : seule la version masquee est conservee.
      final stored = db.getLicense(result.license.id)!;
      expect(stored.tokenMasked, isNot(result.token));
      expect(stored.tokenMasked.length, lessThan(result.token.length));
      expect(result.token.contains(stored.tokenMasked), isFalse);
      expect(stored.status, 'active');

      // Appareil enregistre comme courant.
      final devices = db.devicesForLicense(result.license.id);
      expect(devices, hasLength(1));
      expect(devices.first.installationId, 'install-001');
      expect(devices.first.status, 'current');

      // Journal sans jeton complet.
      final events = db.listEvents(licenseId: result.license.id);
      expect(events, isNotEmpty);
      expect(
        events.any((e) => e.detail.contains(result.token)),
        isFalse,
      );
    });

    test('une commande ne peut pas avoir deux licences actives', () async {
      final db = _openDb();
      addTearDown(db.close);
      final (keyPair, publicKey) = await _testKeyPair();
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      await db.issueLicense(
        orderId: order.id,
        installationId: 'install-001',
        keyPair: keyPair,
        verifyWith: (id) => LicenseVerifier.withPublicKey(
          installationId: id,
          publicKeyBase64: publicKey,
        ),
      );
      await expectLater(
        db.issueLicense(
          orderId: order.id,
          installationId: 'install-002',
          keyPair: keyPair,
          verifyWith: (id) => LicenseVerifier.withPublicKey(
            installationId: id,
            publicKeyBase64: publicKey,
          ),
        ),
        throwsStateError,
      );
    });
  });

  group('Tableau de bord', () {
    test('comptes et CA (payees uniquement)', () {
      final db = _openDb();
      addTearDown(db.close);
      final customerId = _customerId(db);
      final paid = _order(db, customerId);
      _order(db, customerId);
      db.markOrderPaid(orderId: paid.id, paymentMethod: 'virement');
      final stats = db.dashboard(now: DateTime.utc(2026, 12, 5));
      expect(stats.customers, 1);
      expect(stats.orders, 2);
      expect(stats.ordersPaid, 1);
      expect(stats.ordersPending, 1);
      expect(stats.revenuePaidCents, 40000);
      expect(stats.supportOngoing, 2);
      expect(stats.supportEnded, 0);
      final ended = db.dashboard(now: DateTime.utc(2027, 1, 1));
      expect(ended.supportOngoing, 0);
      expect(ended.supportEnded, 2);
    });
  });

  group('Transfert d\'appareil', () {
    test('ancien appareil libere, nouvelle licence pour le nouvel appareil',
        () async {
      final db = _openDb();
      addTearDown(db.close);
      final (keyPair, publicKey) = await _testKeyPair();
      LicenseVerifier verifierFor(String id) =>
          LicenseVerifier.withPublicKey(
            installationId: id,
            publicKeyBase64: publicKey,
          );
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      final issued = await db.issueLicense(
        orderId: order.id,
        installationId: 'install-001',
        keyPair: keyPair,
        verifyWith: verifierFor,
      );
      final transferred = await db.transferLicense(
        licenseId: issued.license.id,
        newInstallationId: 'install-002',
        keyPair: keyPair,
        reason: 'Telephone remplace',
        verifyWith: verifierFor,
      );

      expect(db.getLicense(issued.license.id)!.status, 'transferred');
      expect(db.getLicense(transferred.license.id)!.status, 'active');
      final oldDevices = db.devicesForLicense(issued.license.id);
      expect(oldDevices.first.status, 'released');
      final newDevices = db.devicesForLicense(transferred.license.id);
      expect(newDevices.first.installationId, 'install-002');
      expect(newDevices.first.status, 'current');

      final transfers = db.listTransfers();
      expect(transfers, hasLength(1));
      expect(transfers.first.oldInstallationId, 'install-001');
      expect(transfers.first.newInstallationId, 'install-002');

      // Le nouveau jeton est valable sur le nouvel appareil, pas l'ancien.
      expect(
        (await verifierFor('install-002').verify(transferred.token)).isValid,
        isTrue,
      );
      final wrongDevice =
          await verifierFor('install-001').verify(transferred.token);
      expect(wrongDevice.isValid, isFalse);
      expect(
        wrongDevice.reason,
        LicenseFailureReason.deviceMismatch,
      );

      final stats = db.dashboard();
      expect(stats.licensesTransferred, 1);
      expect(stats.licensesActive, 1);
    });

    test('transfert d\'une licence inconnue ou deja transferee refuse', () async {
      final db = _openDb();
      addTearDown(db.close);
      final (keyPair, publicKey) = await _testKeyPair();
      LicenseVerifier verifierFor(String id) =>
          LicenseVerifier.withPublicKey(
            installationId: id,
            publicKeyBase64: publicKey,
          );
      await expectLater(
        db.transferLicense(
          licenseId: 'inconnue',
          newInstallationId: 'install-002',
          keyPair: keyPair,
          verifyWith: verifierFor,
        ),
        throwsArgumentError,
      );
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      final issued = await db.issueLicense(
        orderId: order.id,
        installationId: 'install-001',
        keyPair: keyPair,
        verifyWith: verifierFor,
      );
      await db.transferLicense(
        licenseId: issued.license.id,
        newInstallationId: 'install-002',
        keyPair: keyPair,
        verifyWith: verifierFor,
      );
      await expectLater(
        db.transferLicense(
          licenseId: issued.license.id,
          newInstallationId: 'install-003',
          keyPair: keyPair,
          verifyWith: verifierFor,
        ),
        throwsStateError,
      );
    });
  });

  group('Export CSV, sauvegarde et restauration', () {
    test('export CSV avec en-tetes, sans jeton complet', () async {
      final db = _openDb();
      addTearDown(db.close);
      final (keyPair, publicKey) = await _testKeyPair();
      final customerId = _customerId(db);
      final order = _order(db, customerId);
      final issued = await db.issueLicense(
        orderId: order.id,
        installationId: 'install-001',
        keyPair: keyPair,
        verifyWith: (id) => LicenseVerifier.withPublicKey(
          installationId: id,
          publicKeyBase64: publicKey,
        ),
      );
      final csv = db.exportCsv('LICENSES');
      expect(csv, contains('id;order_id;customer_id'));
      expect(csv, contains(issued.license.id));
      expect(csv, contains(issued.license.tokenMasked));
      expect(csv.contains(issued.token), isFalse);
      expect(() => db.exportCsv('ADMIN_USERS'), throwsArgumentError);
    });

    test('sauvegarde puis restauration dans un nouveau fichier', () async {
      final dir = await Directory.systemTemp.createTemp('tadbiri-admin-');
      addTearDown(() => dir.delete(recursive: true));
      final dbPath = '${dir.path}/tadbiri-admin.db';
      final db = AdminDatabase.open(dbPath);
      final customerId = _customerId(db);
      _order(db, customerId);
      db.close();
      final backupPath = '${dir.path}/sauvegarde.db';
      final db2 = AdminDatabase.open(dbPath);
      db2.backupTo(backupPath);
      db2.close();
      expect(File(backupPath).existsSync(), isTrue);

      final restoredPath = '${dir.path}/restaure.db';
      AdminDatabase.restoreFrom(backupPath, restoredPath);
      final restored = AdminDatabase.open(restoredPath);
      addTearDown(restored.close);
      expect(restored.listCustomers(), hasLength(1));
      expect(restored.listOrders(), hasLength(1));
      expect(restored.currentPrice().priceCents, 40000);
    });

    test('restauration d\'un fichier non administratif refusee', () async {
      final dir = await Directory.systemTemp.createTemp('tadbiri-admin-');
      addTearDown(() => dir.delete(recursive: true));
      final bad = File('${dir.path}/pas-une-base.db')
        ..writeAsStringSync('ceci n\'est pas une base');
      expect(
        () => AdminDatabase.restoreFrom(
          bad.path,
          '${dir.path}/cible.db',
        ),
        throwsStateError,
      );
    });
  });

  group('Authentification administrateur', () {
    test('creation, verification, mot de passe jamais stocke en clair',
        () async {
      final db = _openDb();
      addTearDown(db.close);
      final auth = AdminAuth(db);
      expect(auth.hasAdmin, isFalse);
      await auth.createAdmin(username: 'admin', password: 'motdepassefort');
      expect(auth.hasAdmin, isTrue);
      final row = db.getAdminUser('admin')!;
      expect(row.passwordHash, isNot('motdepassefort'));
      expect(row.passwordHash, isNot(contains('motdepassefort')));
      final ok = await auth.verify(username: 'admin', password: 'motdepassefort');
      expect(ok.isSuccess, isTrue);
      final wrong = await auth.verify(username: 'admin', password: 'faux');
      expect(wrong.isSuccess, isFalse);
      expect(wrong.outcome, AdminAuthOutcome.wrongPassword);
      expect(
        await auth.verify(username: 'inconnu', password: 'x'),
        predicate<AdminAuthResult>((r) => r.outcome == AdminAuthOutcome.noUser),
      );
    });

    test('mot de passe trop court refuse', () async {
      final db = _openDb();
      addTearDown(db.close);
      final auth = AdminAuth(db);
      await expectLater(
        auth.createAdmin(username: 'admin', password: 'court'),
        throwsArgumentError,
      );
    });

    test('5 echecs verrouillent le compte', () async {
      var now = DateTime.utc(2026, 12, 4, 10);
      final db = _openDb();
      addTearDown(db.close);
      final auth = AdminAuth(db, clock: () => now);
      await auth.createAdmin(username: 'admin', password: 'motdepassefort');
      for (var i = 0; i < 5; i++) {
        final result = await auth.verify(
          username: 'admin',
          password: 'faux',
        );
        expect(result.outcome, AdminAuthOutcome.wrongPassword);
      }
      final locked = await auth.verify(username: 'admin', password: 'faux');
      expect(locked.outcome, AdminAuthOutcome.locked);
      // Meme le bon mot de passe est refuse pendant le verrouillage.
      final goodWhileLocked = await auth.verify(
        username: 'admin',
        password: 'motdepassefort',
      );
      expect(goodWhileLocked.outcome, AdminAuthOutcome.locked);
      // Apres le delai, le bon mot de passe fonctionne a nouveau.
      now = now.add(const Duration(minutes: 16));
      final good = await auth.verify(
        username: 'admin',
        password: 'motdepassefort',
      );
      expect(good.isSuccess, isTrue);
    });

    test('session : valable 8 h, puis expiree', () {
      final dir = Directory.systemTemp.createTempSync('tadbiri-session-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final sessionPath = '${dir.path}/session';
      final at = DateTime.utc(2026, 12, 4, 10);
      AdminAuth.writeSession(sessionPath, 'admin', now: at);
      expect(
        AdminAuth.readSessionUsername(sessionPath, now: at),
        'admin',
      );
      expect(
        AdminAuth.readSessionUsername(
          sessionPath,
          now: at.add(const Duration(hours: 9)),
        ),
        isNull,
      );
      AdminAuth.clearSession(sessionPath);
      expect(File(sessionPath).existsSync(), isFalse);
    });
  });

  group('Versions de l\'application', () {
    test('enregistrement et liste des versions', () {
      final db = _openDb();
      addTearDown(db.close);
      db.recordAppRelease(
        version: '0.1.0',
        buildNumber: 1,
        type: 'debug',
      );
      db.recordAppRelease(
        version: '0.1.0',
        buildNumber: 2,
        type: 'release',
        apkPath: 'build/app-release.apk',
      );
      final releases = db.listReleases();
      expect(releases, hasLength(2));
      expect(
        () => db.recordAppRelease(
          version: '0.1.0',
          buildNumber: 3,
          type: 'beta',
        ),
        throwsArgumentError,
      );
    });
  });
}
