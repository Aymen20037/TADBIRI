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
const String licenseTokenPrefix = 'TDB1';

enum LicenseFailureReason {
  malformed,
  unsupportedVersion,
  badSignature,
  expired,
  deviceMismatch,
}

/// Contenu signe d'une licence.
final class LicensePayload {
  const LicensePayload({
    required this.licenseId,
    required this.edition,
    required this.productVersion,
    required this.issuedAt,
    this.expiresAt,
    this.customer,
    this.installationId,
  });

  final String licenseId;
  final String edition;
  final String productVersion;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final String? customer;
  final String? installationId;

  bool get isPerpetual => expiresAt == null;

  /// Version achetee : elle reste utilisable sans limite de duree, meme apres
  /// une mise a jour majeure (voir ADR-10).
  String get purchasedVersion => productVersion;

  bool isExpiredAt(DateTime now) =>
      expiresAt != null && now.toUtc().isAfter(expiresAt!.toUtc());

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
    );
  }

  Map<String, Object?> toJson() => {
    'v': 1,
    'licenseId': licenseId,
    'edition': edition,
    'productVersion': productVersion,
    'issuedAt': issuedAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt?.millisecondsSinceEpoch,
    'customer': customer,
    'installationId': installationId,
  };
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
class LicenseVerifier {
  LicenseVerifier({required this.installationId, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _publicKeyBase64 = licensePublicKeyBase64;

  /// Constructeur de test : permet de signer avec une paire de cles jetable.
  LicenseVerifier.withPublicKey({
    required this.installationId,
    required String publicKeyBase64,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _publicKeyBase64 = publicKeyBase64;

  final String installationId;
  final DateTime Function() _clock;
  final String _publicKeyBase64;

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
      if (decoded['v'] != 1) {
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
  });

  const LicenseState.none() : this(status: LicenseStateStatus.none);

  final LicenseStateStatus status;
  final LicensePayload? payload;
  final LicenseFailureReason? reason;
  final DateTime? activatedAt;

  bool get isUsable => status == LicenseStateStatus.active;
}
