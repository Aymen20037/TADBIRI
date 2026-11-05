import '../../../core/localization/gen/app_localizations.dart';
import '../domain/license.dart';

/// Traduction des echecs de licence en messages utilisateur.
///
/// L'interface ne doit jamais afficher un code technique : chaque raison a une
/// phrase comprehensible, dans la langue de l'utilisateur.
String licenseFailureMessage(
  AppLocalizations l10n,
  LicenseFailureReason? reason,
) {
  switch (reason) {
    case LicenseFailureReason.expired:
      return l10n.licenseExpired;
    case LicenseFailureReason.deviceMismatch:
      return l10n.licenseDeviceMismatch;
    case LicenseFailureReason.badSignature:
      return l10n.licenseBadSignature;
    case LicenseFailureReason.unsupportedVersion:
      return l10n.licenseUnsupported;
    case LicenseFailureReason.malformed:
    case null:
      return l10n.licenseInvalid;
  }
}
