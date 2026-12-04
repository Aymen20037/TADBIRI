import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/database/daos/licenses_dao.dart';
import '../../../core/security/installation.dart';
import '../domain/license.dart';

/// Activation et re-verification de la licence, **hors ligne**.
///
/// Aucun appel reseau : la verification est purement cryptographique. Une
/// licence perpetuelle reste valable indefiniment pour la version achetee.
class LicenseService {
  LicenseService({
    required LicensesDao licensesDao,
    required AuditDao auditDao,
    required InstallationService installation,
    LicenseVerifier Function(String installationId)? verifierFactory,
  }) : _licensesDao = licensesDao,
       _auditDao = auditDao,
       _installation = installation,
       _verifierFactory =
           verifierFactory ??
           ((installationId) =>
               LicenseVerifier(installationId: installationId));

  final LicensesDao _licensesDao;
  final AuditDao _auditDao;
  final InstallationService _installation;

  /// Fabrique de verificateur, injectable pour les tests (paire de cles
  /// jetable) sans jamais modifier la cle publique de production.
  final LicenseVerifier Function(String installationId) _verifierFactory;

  String? _cachedInstallationId;

  Future<String> installationId() async {
    return _cachedInstallationId ??= await _installation.resolve();
  }

  /// Etat courant, signature re-verifiee a chaque demarrage.
  Future<LicenseState> load() async {
    final row = await _licensesDao.current();
    if (row == null) {
      return const LicenseState.none();
    }

    final verifier = _verifierFactory(await installationId());
    final validation = await verifier.verify(_tokenFromRow(row));

    if (validation.isValid) {
      await _licensesDao.markVerified(row.id);
      final payload = validation.payload!;
      return LicenseState(
        status: LicenseStateStatus.active,
        payload: payload,
        activatedAt: DateTime.fromMillisecondsSinceEpoch(row.activatedAt),
        // Fin des mises a jour : informative uniquement, l'etat reste
        // `active` et l'application reste utilisable (ADR-25).
        updatesExpired: payload.isUpdatesExpiredAt(DateTime.now()),
      );
    }

    final expired = validation.reason == LicenseFailureReason.expired;
    await _licensesDao.updateStatus(row.id, expired ? 'expired' : 'invalid');
    return LicenseState(
      status: expired ? LicenseStateStatus.expired : LicenseStateStatus.invalid,
      reason: validation.reason,
      activatedAt: DateTime.fromMillisecondsSinceEpoch(row.activatedAt),
    );
  }

  /// Active une cle de licence. Retourne l'etat resultant : en cas d'echec,
  /// rien n'est ecrit en base.
  Future<LicenseActivationResult> activate(String rawToken) async {
    final installId = await installationId();
    final verifier = _verifierFactory(installId);
    final validation = await verifier.verify(rawToken);

    if (!validation.isValid) {
      return LicenseActivationResult.failure(
        validation.reason ?? LicenseFailureReason.malformed,
      );
    }

    final payload = validation.payload!;
    final token = _normalize(rawToken);
    final parts = token.split('.');
    final payloadJson = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    final signature = parts[2];
    final now = DateTime.now();

    await _licensesDao.save(
      LicensesCompanion.insert(
        id: payload.licenseId,
        keyMasked: maskToken(token),
        edition: payload.edition,
        productVersion: payload.purchasedVersion,
        issuedAt: payload.issuedAt.millisecondsSinceEpoch,
        activatedAt: now.millisecondsSinceEpoch,
        payloadJson: payloadJson,
        signature: signature,
        expiresAt: Value(payload.expiresAt?.millisecondsSinceEpoch),
        installationId: Value(installId),
        // Champs du format v2 (migration v7 -> v8, ADR-25). Pour une
        // licence v1, les valeurs sont derivees dans LicensePayload :
        // produit TADBIRI, pays MA, type permanent/limited selon
        // expiresAt, 1 appareil, purchasedAt = issuedAt.
        schemaVersion: Value(payload.schemaVersion),
        product: Value(payload.product),
        country: Value(payload.country),
        licenseType: Value(payload.licenseType),
        maxDevices: Value(payload.maxDevices),
        purchasedAt: Value(payload.purchasedAt.millisecondsSinceEpoch),
        updatesUntil: Value(payload.updatesUntil?.millisecondsSinceEpoch),
        appVersionMin: Value(payload.appVersionMin),
        appVersionMax: Value(payload.appVersionMax),
        keyId: Value(payload.keyId),
      ),
    );

    await _auditDao.record(
      action: 'license.activated',
      entityType: 'license',
      entityId: payload.licenseId,
      afterJson: jsonEncode({
        'edition': payload.edition,
        'productVersion': payload.purchasedVersion,
        'expiresAt': payload.expiresAt?.toIso8601String(),
        'schemaVersion': payload.schemaVersion,
        'licenseType': payload.licenseType,
        'updatesUntil': payload.updatesUntil?.toIso8601String(),
        'keyId': payload.keyId,
      }),
      deviceId: installId,
    );

    return LicenseActivationResult.success(
      LicenseState(
        status: LicenseStateStatus.active,
        payload: payload,
        activatedAt: now,
      ),
    );
  }

  /// Masque une cle pour l'affichage : jamais la cle complete a l'ecran.
  static String maskToken(String token) {
    if (token.length <= 18) {
      return '****';
    }
    return '${token.substring(0, 10)}…${token.substring(token.length - 6)}';
  }

  String _normalize(String token) {
    final trimmed = token.trim();
    final parts = trimmed.split('.');
    final payload = parts[1].replaceAll('=', '');
    final signature = parts[2].replaceAll('=', '');
    return '$licenseTokenPrefix.$payload.$signature';
  }

  String _tokenFromRow(License row) {
    // On reconstruit exactement le texte signe : base64url du JSON stocke.
    final segment = base64Url
        .encode(utf8.encode(row.payloadJson))
        .replaceAll('=', '');
    return '$licenseTokenPrefix.$segment.${row.signature}';
  }
}

/// Resultat d'une tentative d'activation.
final class LicenseActivationResult {
  const LicenseActivationResult._({this.state, this.reason});

  factory LicenseActivationResult.success(LicenseState state) =>
      LicenseActivationResult._(state: state);

  factory LicenseActivationResult.failure(LicenseFailureReason reason) =>
      LicenseActivationResult._(reason: reason);

  final LicenseState? state;
  final LicenseFailureReason? reason;

  bool get isSuccess => state != null;
}
