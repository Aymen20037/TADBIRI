import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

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

  Map<String, Object?> payload({
    int version = 1,
    int? expiresAt,
    String? deviceId,
    String edition = 'standard',
  }) {
    return {
      'v': version,
      'licenseId': 'lic-1',
      'edition': edition,
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'expiresAt': expiresAt,
      'customer': 'Test',
      'installationId': deviceId,
    };
  }

  LicenseVerifier verifier({DateTime? now}) => LicenseVerifier.withPublicKey(
    installationId: installationId,
    publicKeyBase64: publicKeyBase64,
    clock: () => now ?? DateTime.utc(2026, 6, 1),
  );

  test('accepte une licence valide et lit son contenu', () async {
    final token = await sign(payload(deviceId: installationId));

    final result = await verifier().verify(token);

    expect(result.isValid, isTrue);
    expect(result.payload!.licenseId, 'lic-1');
    expect(result.payload!.edition, 'standard');
    expect(result.payload!.purchasedVersion, '0.1.x');
    expect(result.payload!.isPerpetual, isTrue);
  });

  test('accepte une licence non liee a un appareil', () async {
    final token = await sign(payload());
    final result = await verifier().verify(token);
    expect(result.isValid, isTrue);
  });

  test('refuse une signature produite avec une autre cle', () async {
    final otherKeyPair = await Ed25519().newKeyPair();
    final segment = base64UrlEncode(utf8.encode(jsonEncode(payload())))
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

  test('refuse un contenu modifie apres signature', () async {
    final token = await sign(payload(edition: 'standard'));
    final parts = token.split('.');
    final tamperedPayload = base64UrlEncode(
      utf8.encode(jsonEncode(payload(edition: 'pro'))),
    ).replaceAll('=', '');

    final tampered = 'TDB1.$tamperedPayload.${parts[2]}';
    final result = await verifier().verify(tampered);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.badSignature);
  });

  test('refuse une licence expiree', () async {
    final token = await sign(
      payload(expiresAt: DateTime.utc(2026, 3, 1).millisecondsSinceEpoch),
    );

    final result = await verifier(now: DateTime.utc(2026, 6, 1)).verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.expired);
  });

  test('accepte une licence non encore expiree', () async {
    final token = await sign(
      payload(expiresAt: DateTime.utc(2026, 12, 31).millisecondsSinceEpoch),
    );

    final result = await verifier(now: DateTime.utc(2026, 6, 1)).verify(token);

    expect(result.isValid, isTrue);
  });

  test('refuse une licence emise pour un autre appareil', () async {
    final token = await sign(payload(deviceId: 'autre-installation'));

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.deviceMismatch);
  });

  test('refuse un jeton malformed', () async {
    for (final token in ['', 'abc', 'TDB1.abc', 'XXX.abc.def']) {
      final result = await verifier().verify(token);
      expect(result.isValid, isFalse, reason: 'jeton: "$token"');
      expect(result.reason, LicenseFailureReason.malformed);
    }
  });

  test('refuse une version de licence non supportee', () async {
    // v2 est supportee depuis ADR-25 : c'est la version 3 qui est rejetee.
    final token = await sign(payload(version: 3));

    final result = await verifier().verify(token);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.unsupportedVersion);
  });

  test('refuse une signature illisible sans lever', () async {
    final token = await sign(payload());
    final parts = token.split('.');
    final broken = 'TDB1.${parts[1]}.%%%signature%%%';

    final result = await verifier().verify(broken);

    expect(result.isValid, isFalse);
    expect(result.reason, LicenseFailureReason.malformed);
  });

  test('LicensePayload calcule l\'expiration correctement', () {
    final perpetual = LicensePayload(
      licenseId: 'x',
      edition: 'standard',
      productVersion: '0.1.x',
      issuedAt: DateTime.utc(2026),
    );
    expect(perpetual.isExpiredAt(DateTime.utc(2030)), isFalse);

    final limited = LicensePayload(
      licenseId: 'y',
      edition: 'standard',
      productVersion: '0.1.x',
      issuedAt: DateTime.utc(2026),
      expiresAt: DateTime.utc(2026, 12, 31),
    );
    expect(limited.isExpiredAt(DateTime.utc(2027)), isTrue);
    expect(limited.isExpiredAt(DateTime.utc(2026, 6)), isFalse);
  });
}
