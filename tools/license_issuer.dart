// Emission de licence v2 TADBIRI (bibliotheque partagee).
//
// Le code de signature vivait dans `tools/license_tool.dart` (`_issue`).
// Il est factorise ici pour etre reutilise tel quel par le License Manager
// (`tools/license_manager.dart`) sans duplication : une seule source de
// verite pour le payload signe, la signature Ed25519 et le format du jeton
// `TDB1.<payload base64url>.<signature>`.
//
// Ce fichier ne contient aucune cle : la cle privee reste dans
// `.keys/license_private.key` (hors depot) et n'est lue que par
// `loadLicenseSigningKeyPair()`.
//
// Voir `docs/05-licence-v2.md` (ADR-25) pour le format v2.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'package:tadbiri/features/licensing/domain/license.dart';

/// Dossier de la cle privee de signature (jamais versionne).
const String licensePrivateKeyDirectory = '.keys';

/// Fichier de la cle privee (graine Ed25519, base64).
const String licensePrivateKeyFile =
    '$licensePrivateKeyDirectory/license_private.key';

/// Version produit par defaut pour une licence emise.
const String defaultProductVersion = '0.1.x';

/// Resultat d'une emission : le jeton et les metadonnees affichees.
final class LicenseIssuance {
  const LicenseIssuance({
    required this.token,
    required this.licenseId,
    required this.licenseType,
    required this.days,
    required this.updatesMonths,
    this.installationId,
  });

  /// Jeton complet `TDB1.<payload>.<signature>`.
  final String token;
  final String licenseId;
  final String licenseType;

  /// Duree explicite en jours (0 = perpetuelle).
  final int days;

  /// Duree des mises a jour incluses, en mois.
  final int updatesMonths;
  final String? installationId;
}

/// Lit la graine de la cle privee et reconstruit la paire de signature.
///
/// Lève un [StateError] si le fichier est absent (lancer d'abord
/// `dart run tools/license_tool.dart init`).
Future<SimpleKeyPair> loadLicenseSigningKeyPair() async {
  final file = File(licensePrivateKeyFile);
  if (!file.existsSync()) {
    throw StateError(
      'Cle privee introuvable ($licensePrivateKeyFile). Lancez d\'abord : '
      'dart run tools/license_tool.dart init',
    );
  }
  final seed = base64Decode(file.readAsStringSync().trim());
  return Ed25519().newKeyPairFromSeed(seed);
}

/// Emet un jeton de licence v2 signe avec [keyPair].
///
/// Par defaut (regle commerciale, ADR-25) : licence perpetuelle
/// (`days` = 0, `expiresAt` nul), mises a jour 12 mois a compter de
/// l'achat (`purchasedAt`, par defaut la date d'emission). Un `days` > 0
/// cree explicitement une licence limitee, qui bloquera l'application a
/// expiration : a eviter pour l'offre unique, qui est permanente.
Future<LicenseIssuance> issueLicenseToken({
  required SimpleKeyPair keyPair,
  DateTime? now,
  String edition = 'standard',
  int days = 0,
  int updatesMonths = licenseUpdatesMonths,
  String? customer,
  String? installationId,
  String? licenseId,
  String version = defaultProductVersion,
  String product = licenseProduct,
  String country = licenseCountry,
  String? licenseType,
  int maxDevices = 1,
  String keyId = currentLicenseKeyId,
  String? appVersionMin,
  String? appVersionMax,
  DateTime? purchasedAt,
}) async {
  final nowUtc = (now ?? DateTime.now()).toUtc();
  final purchasedAtUtc = (purchasedAt ?? nowUtc).toUtc();
  final resolvedLicenseType =
      licenseType ?? (days > 0 ? 'limited' : 'permanent');
  final resolvedLicenseId = licenseId ?? _randomId();

  final payload = <String, Object?>{
    'v': 2,
    'schemaVersion': 2,
    'licenseId': resolvedLicenseId,
    'edition': edition,
    'product': product,
    'country': country,
    'licenseType': resolvedLicenseType,
    'maxDevices': maxDevices,
    'productVersion': version,
    'issuedAt': nowUtc.millisecondsSinceEpoch,
    'purchasedAt': purchasedAtUtc.millisecondsSinceEpoch,
    'updatesUntil': updatesMonths > 0
        ? DateTime.utc(
            purchasedAtUtc.year,
            purchasedAtUtc.month + updatesMonths,
            purchasedAtUtc.day,
          ).millisecondsSinceEpoch
        : null,
    'appVersionMin': appVersionMin,
    'appVersionMax': appVersionMax ?? version,
    'keyId': keyId,
    'expiresAt': days > 0
        ? nowUtc.add(Duration(days: days)).millisecondsSinceEpoch
        : null,
    'customer': customer,
    'installationId': installationId,
  };

  final payloadSegment = base64UrlEncode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  final signature = await Ed25519().sign(
    utf8.encode(payloadSegment),
    keyPair: keyPair,
  );
  final signatureSegment = base64UrlEncode(signature.bytes).replaceAll('=', '');

  return LicenseIssuance(
    token: '$licenseTokenPrefix.$payloadSegment.$signatureSegment',
    licenseId: resolvedLicenseId,
    licenseType: resolvedLicenseType,
    days: days,
    updatesMonths: updatesMonths,
    installationId: installationId,
  );
}

/// Masque un jeton pour l'affichage et le journal : 10 premiers caracteres,
/// `...`, 6 derniers. Le jeton complet n'est jamais journalise.
String maskLicenseToken(String token) {
  if (token.length <= 20) return '***';
  return '${token.substring(0, 10)}...${token.substring(token.length - 6)}';
}

String _randomId() {
  final random = Random.secure();
  final bytes = List<int>.generate(10, (_) => random.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}
