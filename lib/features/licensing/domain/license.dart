import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../../../core/security/license_keys.dart';

/// Format du jeton de licence :
///
///     TDB1.<payload base64url>.<signature Ed25519 base64url>
///
/// La signature porte sur le **texte** du segment payload (pas sur le JSON
/// re-serialise) : une simple difference de formatage ne peut donc pas
/// invalider une licence valide.
///
/// Deux versions de format existent (voir `docs/05-licence-v2.md`, ADR-25) :
/// - **v1** (historique) : 8 champs (`licenseId`, `edition`, `productVersion`,
///   `issuedAt`, `expiresAt`, `customer`, `installationId`). Le seul champ de
///   duree est `expiresAt`, qui bloquait l'application.
/// - **v2** (commercial) : les 8 champs v1 plus `product`, `country`,
///   `licenseType`, `maxDevices`, `purchasedAt`, `updatesUntil`,
///   `appVersionMin`, `appVersionMax`, `keyId`, avec `schemaVersion` explicite.
///   Le droit d'utilisation est permanent (`expiresAt` nul) et la fin des
///   mises a jour (`updatesUntil`) ne bloque **jamais** l'usage.
///
/// Le verificateur accepte les deux versions : une licence v1 deja emise reste
/// valide. L'outil `tools/license_tool.dart` n'emet plus que du v2.
const String licenseTokenPrefix = 'TDB1';

/// Produit unique commercialise.
const String licenseProduct = 'TADBIRI';

/// Pays du marche initial.
const String licenseCountry = 'MA';

/// Identifiant de la cle de signature en service depuis la rotation
/// d'urgence du 2026-12-03 (voir `docs/03-decisions.md`, ADR-25).
const String currentLicenseKeyId = 'key-20261203';

/// Duree des mises a jour incluses, en mois, a compter de la date d'achat.
const int licenseUpdatesMonths = 12;

enum LicenseFailureReason {
  malformed,
  unsupportedVersion,
  badSignature,
  expired,
  deviceMismatch,
  productMismatch,
  versionMismatch,
}

/// Contenu signe d'une licence.
final class LicensePayload {
  LicensePayload({
    required this.licenseId,
    required this.edition,
    required this.productVersion,
    required this.issuedAt,
    this.expiresAt,
    this.customer,
    this.installationId,
    this.schemaVersion = 1,
    this.product = licenseProduct,
    this.country = licenseCountry,
    String? licenseType,
    this.maxDevices = 1,
    DateTime? purchasedAt,
    this.updatesUntil,
    this.appVersionMin,
    String? appVersionMax,
    this.keyId,
  }) : licenseType =
           licenseType ??
           (expiresAt == null ? 'permanent' : 'limited'),
       purchasedAt = purchasedAt ?? issuedAt,
       appVersionMax = appVersionMax ?? productVersion;

  final String licenseId;
  final String edition;
  final String productVersion;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final String? customer;
  final String? installationId;

  /// Version du format de licence : 1 (historique) ou 2 (commercial).
  final int schemaVersion;

  /// Produit concerne : toujours `TADBIRI` pour l'offre unique.
  final String product;

  /// Pays de la licence : `MA` pour le marche initial.
  final String country;

  /// `permanent` (droit d'utilisation sans expiration) ou `limited`
  /// (licence a duree explicite, `expiresAt` renseigne).
  final String licenseType;

  /// Nombre maximal d'appareils lies : 1 pour l'offre unique.
  final int maxDevices;

  /// Date d'achat, distincte de la date d'emission (`issuedAt`) : c'est elle
  /// qui fait courir les 12 mois de mises a jour.
  final DateTime purchasedAt;

  /// Fin du droit aux mises a jour (`purchasedAt` + 12 mois). Sa seule
  /// consequence est informative : elle ne bloque jamais l'usage.
  final DateTime? updatesUntil;

  /// Plage de versions d'application compatibles (`appVersionMax` accepte
  /// le joker `x`, ex. `0.1.x`). Null = aucune borne.
  final String? appVersionMin;
  final String? appVersionMax;

  /// Identifiant de la cle de signature (`key-20261203` pour la cle en
  /// service depuis la rotation du 2026-12-03). Null pour les licences v1,
  /// emises avant l'introduction de ce champ.
  final String? keyId;

  bool get isPerpetual => expiresAt == null;

  bool get isPermanent => licenseType == 'permanent';

  /// Version achetee : elle reste utilisable sans limite de duree, meme apres
  /// une mise a jour majeure (voir ADR-10).
  String get purchasedVersion => productVersion;

  bool isExpiredAt(DateTime now) =>
      expiresAt != null && now.toUtc().isAfter(expiresAt!.toUtc());

  /// Fin des mises a jour atteinte. N'a **aucun** effet sur le droit
  /// d'utilisation : l'application installee continue de fonctionner.
  bool isUpdatesExpiredAt(DateTime now) =>
      updatesUntil != null && now.toUtc().isAfter(updatesUntil!.toUtc());

  /// La version d'application `appVersion` est-elle dans la plage
  /// `[appVersionMin, appVersionMax]` de la licence ? Sans borne, toute
  /// version est acceptee.
  bool isAppVersionCompatible(String appVersion) {
    if (appVersionMin != null &&
        _compareVersions(appVersion, appVersionMin!) < 0) {
      return false;
    }
    if (appVersionMax != null &&
        _compareVersions(appVersion, appVersionMax!) > 0) {
      return false;
    }
    return true;
  }

  /// Comparaison de versions `a.b.c`, le segment `x` (ou `*`) agissant comme
  /// joker : `0.1.x` accepte toute version `0.1.*`.
  static int _compareVersions(String a, String b) {
    final aParts = a.split('.');
    final bParts = b.split('.');
    final length = aParts.length > bParts.length
        ? aParts.length
        : bParts.length;
    for (var i = 0; i < length; i++) {
      final aPart = i < aParts.length ? aParts[i] : '0';
      final bPart = i < bParts.length ? bParts[i] : '0';
      if (aPart == 'x' || aPart == '*' || bPart == 'x' || bPart == '*') {
        continue;
      }
      final aNum = int.tryParse(aPart) ?? 0;
      final bNum = int.tryParse(bPart) ?? 0;
      if (aNum != bNum) {
        return aNum < bNum ? -1 : 1;
      }
    }
    return 0;
  }

  factory LicensePayload.fromJson(Map<String, Object?> json) {
    final licenseId = json['licenseId'];
    final edition = json['edition'];
    final productVersion = json['productVersion'];
    final issuedAt = json['issuedAt'];

    if (licenseId is! String || licenseId.isEmpty) {
      throw const FormatException('licenseId manquant');
    }
    if (edition is! String || edition.isEmpty) {
      throw const FormatException('edition manquante');
    }
    if (productVersion is! String) {
      throw const FormatException('productVersion manquante');
    }
    if (issuedAt is! int) {
      throw const FormatException('issuedAt invalide');
    }

    final expiresAt = json['expiresAt'];
    final purchasedAt = json['purchasedAt'];
    final updatesUntil = json['updatesUntil'];
    // `v` est le champ historique ; `schemaVersion` est le nom explicite
    // introduit par le format v2. Les deux portent la meme valeur en v2.
    final schemaVersion = json['schemaVersion'] is int
        ? json['schemaVersion'] as int
        : (json['v'] is int ? json['v'] as int : 1);
    final maxDevices = json['maxDevices'];

    return LicensePayload(
      licenseId: licenseId,
      edition: edition,
      productVersion: productVersion,
      issuedAt: DateTime.fromMillisecondsSinceEpoch(issuedAt, isUtc: true),
      expiresAt: expiresAt is int
          ? DateTime.fromMillisecondsSinceEpoch(expiresAt, isUtc: true)
          : null,
      customer: json['customer'] as String?,
      installationId: json['installationId'] as String?,
      schemaVersion: schemaVersion,
      product: json['product'] as String? ?? licenseProduct,
      country: json['country'] as String? ?? licenseCountry,
      licenseType: json['licenseType'] as String?,
      maxDevices: maxDevices is int ? maxDevices : 1,
      purchasedAt: purchasedAt is int
          ? DateTime.fromMillisecondsSinceEpoch(purchasedAt, isUtc: true)
          : null,
      updatesUntil: updatesUntil is int
          ? DateTime.fromMillisecondsSinceEpoch(updatesUntil, isUtc: true)
          : null,
      appVersionMin: json['appVersionMin'] as String?,
      appVersionMax: json['appVersionMax'] as String?,
      keyId: json['keyId'] as String?,
    );
  }

  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'v': schemaVersion,
      'licenseId': licenseId,
      'edition': edition,
      'productVersion': productVersion,
      'issuedAt': issuedAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt?.millisecondsSinceEpoch,
      'customer': customer,
      'installationId': installationId,
    };
    if (schemaVersion >= 2) {
      json.addAll({
        'schemaVersion': schemaVersion,
        'product': product,
        'country': country,
        'licenseType': licenseType,
        'maxDevices': maxDevices,
        'purchasedAt': purchasedAt.millisecondsSinceEpoch,
        'updatesUntil': updatesUntil?.millisecondsSinceEpoch,
        'appVersionMin': appVersionMin,
        'appVersionMax': appVersionMax,
        'keyId': keyId,
      });
    }
    return json;
  }
}

final class LicenseValidation {
  const LicenseValidation.valid(this.payload) : reason = null, message = null;

  const LicenseValidation.invalid(this.reason, this.message) : payload = null;

  final LicensePayload? payload;
  final LicenseFailureReason? reason;
  final String? message;

  bool get isValid => payload != null;
}

/// Verification cryptographique **hors ligne** d'un jeton de licence.
///
/// Ce que ce mecanisme garantit : impossible de fabriquer une licence sans la
/// cle privee, impossible de modifier une licence existante.
/// Ce qu'il ne garantit pas : empecher un utilisateur de modifier l'APK pour
/// contourner la verification. C'est une limite assumee (ADR-10), pas un oubli.
///
/// Separation des droits (ADR-25) : seul `expiresAt` (licence limitee) peut
/// rendre une licence inutilisable. `updatesUntil` est expose sur le payload
/// mais ne bloque jamais l'usage ; l'assistance de 7 jours n'apparait meme
/// pas dans la licence (suivi commercial uniquement, dans le License Manager).
class LicenseVerifier {
  LicenseVerifier({
    required this.installationId,
    DateTime Function()? clock,
    this.appVersion,
  }) : _clock = clock ?? DateTime.now,
       _publicKeyBase64 = licensePublicKeyBase64;

  /// Constructeur de test : permet de signer avec une paire de cles jetable.
  LicenseVerifier.withPublicKey({
    required this.installationId,
    required String publicKeyBase64,
    DateTime Function()? clock,
    this.appVersion,
  }) : _clock = clock ?? DateTime.now,
       _publicKeyBase64 = publicKeyBase64;

  final String installationId;
  final DateTime Function() _clock;
  final String _publicKeyBase64;

  /// Version de l'application en cours d'execution, quand elle est connue :
  /// elle est alors controlee contre `appVersionMin` / `appVersionMax` de
  /// la licence. Null = pas de controle de compatibilite de version.
  final String? appVersion;

  Future<LicenseValidation> verify(String rawToken) async {
    final token = rawToken.trim();
    final parts = token.split('.');
    if (parts.length != 3 || parts[0] != licenseTokenPrefix) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.malformed,
        'Format de cle invalide',
      );
    }

    final payloadSegment = parts[1];
    final signatureSegment = parts[2];

    final List<int> payloadBytes;
    final List<int> signatureBytes;
    try {
      payloadBytes = base64Url.decode(base64Url.normalize(payloadSegment));
      signatureBytes = base64Url.decode(base64Url.normalize(signatureSegment));
    } on FormatException {
      return const LicenseValidation.invalid(
        LicenseFailureReason.malformed,
        'Encodage invalide',
      );
    }

    final verified = await _verifySignature(
      message: utf8.encode(payloadSegment),
      signatureBytes: signatureBytes,
    );
    if (!verified) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.badSignature,
        'Signature invalide',
      );
    }

    LicensePayload payload;
    try {
      final decoded = jsonDecode(utf8.decode(payloadBytes));
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Contenu inattendu');
      }
      final version = decoded['schemaVersion'] is int
          ? decoded['schemaVersion'] as int
          : decoded['v'];
      if (version != 1 && version != 2) {
        return const LicenseValidation.invalid(
          LicenseFailureReason.unsupportedVersion,
          'Version de licence non supportee',
        );
      }
      payload = LicensePayload.fromJson(decoded);
    } on FormatException catch (error) {
      return LicenseValidation.invalid(
        LicenseFailureReason.malformed,
        error.message,
      );
    }

    if (payload.product != licenseProduct) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.productMismatch,
        'Licence emise pour un autre produit',
      );
    }
    if (payload.maxDevices != 1) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.unsupportedVersion,
        'Nombre d\'appareils non pris en charge',
      );
    }

    if (payload.isExpiredAt(_clock())) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.expired,
        'Licence expiree',
      );
    }

    final boundTo = payload.installationId;
    if (boundTo != null && boundTo.isNotEmpty && boundTo != installationId) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.deviceMismatch,
        'Licence emise pour une autre installation',
      );
    }

    // Compatibilite de version : informative pour le support, elle ne
    // bloque l'activation que si la version en cours est connue et hors plage.
    if (appVersion != null && !payload.isAppVersionCompatible(appVersion!)) {
      return const LicenseValidation.invalid(
        LicenseFailureReason.versionMismatch,
        'Version d\'application incompatible avec cette licence',
      );
    }

    return LicenseValidation.valid(payload);
  }

  Future<bool> _verifySignature({
    required List<int> message,
    required List<int> signatureBytes,
  }) async {
    final publicKeyBytes = base64Decode(_publicKeyBase64);
    final publicKey = SimplePublicKey(
      publicKeyBytes,
      type: KeyPairType.ed25519,
    );
    try {
      return await Ed25519().verify(
        message,
        signature: Signature(signatureBytes, publicKey: publicKey),
      );
    } on Object {
      // Signature malformee : traitee comme invalide, jamais comme valide.
      return false;
    }
  }
}

/// Statut d'une licence deja enregistree.
enum LicenseStateStatus { none, active, expired, invalid }

final class LicenseState {
  const LicenseState({
    required this.status,
    this.payload,
    this.reason,
    this.activatedAt,
    this.updatesExpired = false,
  });

  const LicenseState.none() : this(status: LicenseStateStatus.none);

  final LicenseStateStatus status;
  final LicensePayload? payload;
  final LicenseFailureReason? reason;
  final DateTime? activatedAt;

  /// La periode de mises a jour est terminee. Informatif uniquement : un
  /// etat `active` avec `updatesExpired` vrai reste utilisable.
  final bool updatesExpired;

  bool get isUsable => status == LicenseStateStatus.active;
}
