import '../../../core/localization/gen/app_localizations.dart';
import '../domain/license.dart';
import '../domain/license_file.dart';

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
    case LicenseFailureReason.versionMismatch:
      // Version de licence ou plage de versions d'application non prise en
      // charge : le message existant reste comprehensible. Des chaines
      // dediees pourront etre ajoutees lors de la refonte des ecrans.
      return l10n.licenseUnsupported;
    case LicenseFailureReason.productMismatch:
      return l10n.licenseProductMismatch;
    case LicenseFailureReason.malformed:
    case null:
      return l10n.licenseInvalid;
  }
}

/// Traduction des echecs de lecture d'un fichier `.tdbl`.
///
/// Un jeton tronque (`malformed`) n'a pas de message dedie : il est signale
/// comme une cle invalide, comme pour un collage manuel incomplet.
String licenseFileFailureMessage(
  AppLocalizations l10n,
  LicenseFileFailure failure,
) {
  switch (failure) {
    case LicenseFileFailure.empty:
      return l10n.licenseFileEmpty;
    case LicenseFileFailure.unsupportedFormat:
      return l10n.licenseFileUnsupported;
    case LicenseFileFailure.malformed:
      return l10n.licenseInvalid;
  }
}
