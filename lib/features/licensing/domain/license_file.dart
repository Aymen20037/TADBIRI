/// Fichier de licence `.tdbl` : format d'echange entre le License Manager
/// et l'application cliente.
///
/// Un fichier `.tdbl` est un fichier **texte contenant le jeton**
/// `TDB1.<payload>.<signature>` (voir `docs/07-activation-client.md`,
/// ADR-27). Le License Manager l'ecrit avec `license issue --out
/// licence.tdbl` (jeton suivi d'un retour a la ligne) ; l'application
/// l'importe hors ligne, sans serveur.
///
/// L'extraction est tolerante : espaces, retours a la ligne, BOM et texte
/// autour du jeton sont acceptes. Elle ne verifie **pas** la signature :
/// c'est le role de `LicenseVerifier`, appele ensuite par
/// `LicenseService.activate`. Un jeton tronque ou mal forme est donc
/// signale ici comme `malformed`, puis rejete definitivement par le
/// verificateur si jamais il passait.
library;

/// Extension des fichiers de licence.
const String licenseFileExtension = 'tdbl';

/// Echec de lecture d'un fichier `.tdbl`, avant toute verification
/// cryptographique.
enum LicenseFileFailure {
  /// Fichier vide (ou ne contenant que des espaces).
  empty,

  /// Le contenu ne ressemble pas a un fichier de licence : aucun jeton
  /// `TDB1...` n'y a ete trouve (mauvais fichier, mauvais format).
  unsupportedFormat,

  /// Un debut de jeton est present mais il est tronque ou mal forme.
  malformed,
}

/// Resultat de l'extraction d'un jeton depuis le contenu d'un fichier.
sealed class LicenseFileExtraction {
  const LicenseFileExtraction();
}

/// Un jeton a ete extrait du fichier.
final class LicenseFileToken extends LicenseFileExtraction {
  const LicenseFileToken(this.token);

  /// Jeton brut, tel qu'il sera passe au verificateur.
  final String token;
}

/// Aucun jeton utilisable dans le fichier.
final class LicenseFileError extends LicenseFileExtraction {
  const LicenseFileError(this.failure);

  final LicenseFileFailure failure;
}

/// Extrait le jeton de licence du contenu d'un fichier `.tdbl`.
///
/// - Contenu vide -> `LicenseFileFailure.empty`.
/// - Aucun jeton `TDB1...` -> `LicenseFileFailure.unsupportedFormat`.
/// - `TDB1` present mais jeton incomplet -> `LicenseFileFailure.malformed`.
LicenseFileExtraction extractLicenseToken(String content) {
  // BOM eventuel (editeur Windows) puis espaces exterieurs.
  final text = content.replaceAll('\uFEFF', '').trim();
  if (text.isEmpty) {
    return const LicenseFileError(LicenseFileFailure.empty);
  }

  final match = _tokenPattern.firstMatch(text);
  if (match != null) {
    return LicenseFileToken(match.group(0)!);
  }

  // Jeton coupe sur plusieurs lignes (copie manuelle, retour a la ligne
  // au milieu du jeton) : on ressoude en supprimant les espaces.
  final compact = text.replaceAll(RegExp(r'\s+'), '');
  final compactMatch = _tokenPattern.firstMatch(compact);
  if (compactMatch != null) {
    return LicenseFileToken(compactMatch.group(0)!);
  }

  if (text.contains('TDB1')) {
    return const LicenseFileError(LicenseFileFailure.malformed);
  }
  return const LicenseFileError(LicenseFileFailure.unsupportedFormat);
}

/// Un jeton `TDB1.<payload base64url>.<signature base64url>`. Le `=`
/// (remplissage base64) est tolere : le verificateur le retire avant
/// verification.
final _tokenPattern = RegExp(r'TDB1\.[A-Za-z0-9_\-=]+\.[A-Za-z0-9_\-=]+');
