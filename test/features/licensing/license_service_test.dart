import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/app_settings_dao.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/licenses_dao.dart';
import 'package:tadbiri/core/security/installation.dart';
import 'package:tadbiri/features/licensing/data/license_service.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late LicenseService service;
  late SimpleKeyPair keyPair;
  late String publicKeyBase64;

  setUpAll(() async {
    keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    publicKeyBase64 = base64Encode(publicKey.bytes);
  });

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    service = LicenseService(
      licensesDao: LicensesDao(database),
      auditDao: AuditDao(database),
      installation: InstallationService(AppSettingsDao(database)),
      verifierFactory: (installationId) => LicenseVerifier.withPublicKey(
        installationId: installationId,
        publicKeyBase64: publicKeyBase64,
      ),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> token({
    int? expiresAt,
    String? deviceId,
    String licenseId = 'lic-test',
  }) async {
    final payload = {
      'v': 1,
      'licenseId': licenseId,
      'edition': 'standard',
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026).millisecondsSinceEpoch,
      'expiresAt': expiresAt,
      'installationId': deviceId,
    };
    final segment = base64UrlEncode(utf8.encode(jsonEncode(payload)))
        .replaceAll('=', '');
    final signature = await Ed25519().sign(
      utf8.encode(segment),
      keyPair: keyPair,
    );
    return 'TDB1.$segment.${base64UrlEncode(signature.bytes).replaceAll('=', '')}';
  }

  test('sans licence, l\'etat est "aucune"', () async {
    final state = await service.load();
    expect(state.status, LicenseStateStatus.none);
    expect(state.isUsable, isFalse);
  });

  test('active une licence valide et la persiste', () async {
    final result = await service.activate(await token());

    expect(result.isSuccess, isTrue);
    expect(result.state!.isUsable, isTrue);

    // Rechargement depuis la base : la signature est re-verifiee.
    final reloaded = await service.load();
    expect(reloaded.status, LicenseStateStatus.active);
    expect(reloaded.payload!.licenseId, 'lic-test');

    final rows = await database.select(database.licenses).get();
    expect(rows.length, 1);

    // On ne stocke qu'une cle masquee : jamais la licence complete pour
    // l'affichage (la preuve d'achat reste le jeton signe).
    expect(rows.single.keyMasked.startsWith('TDB1.'), isTrue);
    expect(rows.single.keyMasked.contains('…'), isTrue);
    expect(rows.single.keyMasked.length, lessThan(30));
  });

  test('journalise l\'activation dans l\'audit', () async {
    await service.activate(await token());

    final logs = await AuditDao(database).recent();
    expect(logs.any((log) => log.action == 'license.activated'), isTrue);
  });

  test('une licence invalide n\'ecrit rien en base', () async {
    final result = await service.activate('TDB1.invalide.signature');

    expect(result.isSuccess, isFalse);
    expect(await database.select(database.licenses).get(), isEmpty);
    expect(await database.select(database.auditLogs).get(), isEmpty);
  });

  test('une licence expiree est refusee', () async {
    final expired = await token(
      expiresAt: DateTime.utc(2020).millisecondsSinceEpoch,
    );

    final result = await service.activate(expired);

    expect(result.isSuccess, isFalse);
    expect(result.reason, LicenseFailureReason.expired);
    expect(await database.select(database.licenses).get(), isEmpty);
  });

  test('la licence liee a un autre appareil est refusee', () async {
    final result = await service.activate(await token(deviceId: 'autre'));

    expect(result.isSuccess, isFalse);
    expect(result.reason, LicenseFailureReason.deviceMismatch);
  });

  test('la licence liee a cette installation est acceptee', () async {
    final installationId = await service.installationId();
    final result = await service.activate(
      await token(deviceId: installationId),
    );

    expect(result.isSuccess, isTrue);
  });

  Future<String> tokenV2({
    int? updatesUntil,
    int? expiresAt,
    String? deviceId,
    String licenseId = 'lic-v2-test',
  }) async {
    final payload = {
      'v': 2,
      'schemaVersion': 2,
      'licenseId': licenseId,
      'edition': 'standard',
      'product': 'TADBIRI',
      'country': 'MA',
      'licenseType': 'permanent',
      'maxDevices': 1,
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026).millisecondsSinceEpoch,
      'purchasedAt': DateTime.utc(2026).millisecondsSinceEpoch,
      'updatesUntil':
          updatesUntil ?? DateTime.utc(2027).millisecondsSinceEpoch,
      'appVersionMin': '0.1.0',
      'appVersionMax': '0.1.x',
      'keyId': 'key-20261203',
      'expiresAt': expiresAt,
      'installationId': deviceId,
    };
    final segment = base64UrlEncode(utf8.encode(jsonEncode(payload)))
        .replaceAll('=', '');
    final signature = await Ed25519().sign(
      utf8.encode(segment),
      keyPair: keyPair,
    );
    return 'TDB1.$segment.${base64UrlEncode(signature.bytes).replaceAll('=', '')}';
  }

  test('active une licence v2 et persiste les nouveaux champs', () async {
    final result = await service.activate(await tokenV2());

    expect(result.isSuccess, isTrue);
    expect(result.state!.payload!.schemaVersion, 2);
    expect(result.state!.payload!.licenseType, 'permanent');

    final rows = await database.select(database.licenses).get();
    expect(rows.length, 1);
    final row = rows.single;
    expect(row.schemaVersion, 2);
    expect(row.product, 'TADBIRI');
    expect(row.country, 'MA');
    expect(row.licenseType, 'permanent');
    expect(row.maxDevices, 1);
    expect(row.purchasedAt, DateTime.utc(2026).millisecondsSinceEpoch);
    expect(row.updatesUntil, DateTime.utc(2027).millisecondsSinceEpoch);
    expect(row.appVersionMin, '0.1.0');
    expect(row.appVersionMax, '0.1.x');
    expect(row.keyId, 'key-20261203');
  });

  test(
    'une licence v2 dont les mises a jour sont terminees reste utilisable',
    () async {
      final result = await service.activate(
        await tokenV2(
          updatesUntil: DateTime.utc(2026, 6, 1).millisecondsSinceEpoch,
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(result.state!.isUsable, isTrue);

      // Rechargement : l'etat reste actif, la fin des mises a jour est
      // signalee sans bloquer l'usage ni l'acces aux donnees.
      final reloaded = await service.load();
      expect(reloaded.status, LicenseStateStatus.active);
      expect(reloaded.isUsable, isTrue);
      expect(reloaded.updatesExpired, isTrue);
      expect(reloaded.payload!.updatesUntil, DateTime.utc(2026, 6, 1));
    },
  );

  test('l\'installation possede un identifiant stable', () async {
    final first = await service.installationId();
    final second = await LicenseService(
      licensesDao: LicensesDao(database),
      auditDao: AuditDao(database),
      installation: InstallationService(AppSettingsDao(database)),
      verifierFactory: (id) => LicenseVerifier.withPublicKey(
        installationId: id,
        publicKeyBase64: publicKeyBase64,
      ),
    ).installationId();

    expect(first, isNotEmpty);
    expect(second, first);
  });

  test('le masquage de cle conserve un prefixe et un suffixe', () {
    final masked = LicenseService.maskToken(
      'TDB1.abcdefghijklmnopqrstuvwxyz.1234567890',
    );
    expect(masked.startsWith('TDB1.abcde'), isTrue);
    expect(masked.endsWith('567890'), isTrue);
    expect(masked.length, lessThan(30));
    expect(LicenseService.maskToken('court'), '****');
  });
}
