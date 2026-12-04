import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

/// Tests du format de licence v2 (ADR-25) et de la separation des droits.
///
/// - v2 valide, compatibilite v1, signature falsifiee, payload modifie,
///   mauvais appareil, mauvais produit, licence permanente ;
/// - fin des mises a jour **sans blocage** de l'usage ;
/// - compatibilite de version (`appVersionMin` / `appVersionMax`).
void main() {
  const installationId = 'installation-test';
  late SimpleKeyPair keyPair;
  late String publicKeyBase64;

  setUpAll(() async {
    keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    publicKeyBase64 = base64Encode(publicKey.bytes);
  });

  Future<String> sign(Map<String, Object?> payload) async {
    final segment = base64UrlEncode(utf8.encode(jsonEncode(payload)))
        .replaceAll('=', '');
    final signature = await Ed25519().sign(
      utf8.encode(segment),
      keyPair: keyPair,
    );
    return 'TDB1.$segment.${base64UrlEncode(signature.bytes).replaceAll('=', '')}';
  }

  /// Payload v2 complet (defaut commercial : permanent, mises a jour 12 mois).
  Map<String, Object?> payloadV2({
    int? updatesUntil,
    int? expiresAt,
    String? deviceId,
    String product = 'TADBIRI',
    String licenseType = 'permanent',
    int maxDevices = 1,
    String? appVersionMin,
    String? appVersionMax,
  }) {
    return {
      'v': 2,
      'schemaVersion': 2,
      'licenseId': 'lic-v2',
      'edition': 'standard',
      'product': product,
      'country': 'MA',
      'licenseType': licenseType,
      'maxDevices': maxDevices,
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'purchasedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'updatesUntil':
          updatesUntil ?? DateTime.utc(2027, 1, 1).millisecondsSinceEpoch,
      'appVersionMin': appVersionMin,
      'appVersionMax': appVersionMax ?? '0.1.x',
      'keyId': 'key-20261203',
      'expiresAt': expiresAt,
      'customer': 'Test',
      'installationId': deviceId,
    };
  }

  /// Payload v1 historique (8 champs, sans les champs commerciaux).
  Map<String, Object?> payloadV1({int? expiresAt, String? deviceId}) {
    return {
      'v': 1,
      'licenseId': 'lic-v1',
      'edition': 'standard',
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'expiresAt': expiresAt,
      'customer': 'Test',
      'installationId': deviceId,
    };
  }

  LicenseVerifier verifier({DateTime? now, String? appVersion}) =>
      LicenseVerifier.withPublicKey(
        installationId: installationId,
        publicKeyBase64: publicKeyBase64,
        clock: () => now ?? DateTime.utc(2026, 6, 1),
        appVersion: appVersion,
      );

  test('accepte une licence v2 valide et lit les nouveaux champs', () async {
    final token = await sign(payloadV2(deviceId: installationId));

    final result = await verifier().verify(token);

    expect(result.isValid, isTrue);
    final payload = result.payload!;
    expect(payload.schemaVersion, 2);
    expect(payload.product, 'TADBIRI');
    expect(payload.country, 'MA');
    expect(payload.licenseType, 'permanent');
    expect(payload.isPermanent, isTrue);
    expect(payload.maxDevices, 1);
    expect(payload.purchasedAt, DateTime.utc(2026, 1, 1));
    expect(payload.updatesUntil, DateTime.utc(2027, 1, 1));
    expect(payload.appVersionMax, '0.1.x');
    expect(payload.keyId, 'key-20261203');
    expect(payload.isPerpetual, isTrue);
  });

  test('accepte une licence v1 et derive les champs v2', () async {
    final token = await sign(payloadV1(deviceId: installationId));

    final result = await verifier().verify(token);

    expect(result.isValid, isTrue);
    final payload = result.payload!;
    expect(payload.schemaVersion, 1);
    expect(payload.product, 'TADBIRI');
    expect(payload.country, 'MA');
    expect(payload.licenseType, 'permanent');
    expect(payload.maxDevices, 1);
    expect(payload.purchasedAt, payload.issuedAt);
    expect(payload.updatesUntil, isNull);
    expect(payload.keyId, isNull);
    expect(payload.appVersionMax, '0.1.x');
  });

  test('refuse une signature v2 produite avec une autre cle', () async {
    final otherKeyPair = await Ed25519().newKeyPair();
    final segment = base64UrlEncode(utf8.encode(jsonEncode(payloadV2())))
        .replaceAll('=', '');
    final signature = await Ed25519().sign(
      utf8.encode(segment),
      keyPair: otherKeyPair,
    );
    final token =
        'TDB1.$segment.${base64UrlEncode(signature.bytes).replaceAll('=', '')}';

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.badSignature);
  });

  test('refuse un contenu v2 modifie apres signature', () async {
    final token = await sign(payloadV2());
    final parts = token.split('.');
    final tamperedPayload = base64UrlEncode(
      utf8.encode(jsonEncode(payloadV2(product: 'AUTRE'))),
    ).replaceAll('=', '');

    final result = await verifier().verify(
      'TDB1.$tamperedPayload.${parts[2]}',
    );

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.badSignature);
  });

  test('refuse une licence v2 emise pour un autre appareil', () async {
    final token = await sign(payloadV2(deviceId: 'autre-installation'));

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.deviceMismatch);
  });

  test('refuse une licence v2 pour un autre produit', () async {
    final token = await sign(payloadV2(product: 'AUTRE-PRODUIT'));

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.productMismatch);
  });

  test('refuse une licence v2 multi-appareils', () async {
    final token = await sign(payloadV2(maxDevices: 3));

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.unsupportedVersion);
  });

  test('une licence permanente ne bloque jamais l\'usage', () async {
    final token = await sign(payloadV2());

    // Bien apres la fin des mises a jour (2027-01-01) : toujours valide.
    final result = await verifier(
      now: DateTime.utc(2030, 6, 1),
    ).verify(token);

    expect(result.isValid, isTrue);
    expect(result.payload!.isPermanent, isTrue);
    expect(result.payload!.isPerpetual, isTrue);
  });

  test(
    'la fin des mises a jour ne bloque pas l\'usage (continuite apres 12 mois)',
    () async {
      final token = await sign(
        payloadV2(
          updatesUntil: DateTime.utc(2027, 1, 1).millisecondsSinceEpoch,
        ),
      );

      // Apres updatesUntil : la licence reste valide.
      final result = await verifier(
        now: DateTime.utc(2027, 6, 1),
      ).verify(token);

      expect(result.isValid, isTrue);
      expect(
        result.payload!.isUpdatesExpiredAt(DateTime.utc(2027, 6, 1)),
        isTrue,
      );
      expect(
        result.payload!.isUpdatesExpiredAt(DateTime.utc(2026, 6, 1)),
        isFalse,
      );
    },
  );

  test('refuse une licence limitee expiree', () async {
    final token = await sign(
      payloadV2(
        licenseType: 'limited',
        expiresAt: DateTime.utc(2026, 3, 1).millisecondsSinceEpoch,
      ),
    );

    final result = await verifier(now: DateTime.utc(2026, 6, 1)).verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.expired);
  });

  test('accepte une version d\'application dans la plage de la licence',
      () async {
    final token = await sign(
      payloadV2(appVersionMin: '0.1.0', appVersionMax: '0.1.x'),
    );

    final result = await verifier(appVersion: '0.1.5').verify(token);

    expect(result.isValid, isTrue);
  });

  test('refuse une version d\'application hors plage de la licence',
      () async {
    final token = await sign(
      payloadV2(appVersionMin: '0.1.0', appVersionMax: '0.1.x'),
    );

    final result = await verifier(appVersion: '0.2.0').verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.versionMismatch);
  });

  test('refuse une version de format inconnue', () async {
    final payload = payloadV2()
      ..['v'] = 3
      ..['schemaVersion'] = 3;
    final token = await sign(payload);

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.unsupportedVersion);
  });

  test('LicensePayload calcule les champs v2 correctement', () {
    final perpetual = LicensePayload(
      licenseId: 'x',
      edition: 'standard',
      productVersion: '0.1.x',
      issuedAt: DateTime.utc(2026),
      purchasedAt: DateTime.utc(2026, 1, 15),
      updatesUntil: DateTime.utc(2027, 1, 15),
    );
    expect(perpetual.schemaVersion, 1);
    expect(perpetual.licenseType, 'permanent');
    expect(perpetual.isUpdatesExpiredAt(DateTime.utc(2027, 2)), isTrue);
    expect(perpetual.isUpdatesExpiredAt(DateTime.utc(2026, 6)), isFalse);
    expect(perpetual.isAppVersionCompatible('0.1.9'), isTrue);

    final limited = LicensePayload(
      licenseId: 'y',
      edition: 'standard',
      productVersion: '0.1.x',
      issuedAt: DateTime.utc(2026),
      expiresAt: DateTime.utc(2026, 12, 31),
    );
    expect(limited.licenseType, 'limited');
    expect(limited.purchasedAt, DateTime.utc(2026));
    expect(limited.isAppVersionCompatible('9.9.9'), isFalse);
  });
}
