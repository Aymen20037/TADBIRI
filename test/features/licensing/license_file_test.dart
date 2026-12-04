import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/licensing/domain/license_file.dart';

/// Tests de l'extraction d'un jeton depuis un fichier `.tdbl`.
///
/// L'extraction est pure (aucune verification cryptographique) : le
/// verificateur Ed25519 reste l'autorite qui accepte ou rejette le jeton.
void main() {
  // Jeton bien forme (segments base64url) : la signature n'est pas
  // verifiee ici, seule la forme compte.
  const token =
      'TDB1.cGF5bG9hZA.c2lnbmF0dXJl';
  const otherToken =
      'TDB1.YXV0cmUtcGF5bG9hZA.YXV0cmUtc2lnbmF0dXJl';

  test('extrait un jeton seul dans le fichier', () {
    final result = extractLicenseToken(token);

    expect(result, isA<LicenseFileToken>());
    expect((result as LicenseFileToken).token, token);
  });

  test('ignore le retour a la ligne final du License Manager', () {
    final result = extractLicenseToken('$token\n');

    expect((result as LicenseFileToken).token, token);
  });

  test('ignore le BOM et les espaces autour du jeton', () {
    final result = extractLicenseToken('\uFEFF  \n$token  \n');

    expect((result as LicenseFileToken).token, token);
  });

  test('extrait le jeton meme entoure de texte', () {
    final result = extractLicenseToken('Licence TADBIRI\n$token\nMerci.');

    expect((result as LicenseFileToken).token, token);
  });

  test('ressoude un jeton coupe sur plusieurs lignes', () {
    final cut = '${token.substring(0, 10)}\n${token.substring(10)}';
    final result = extractLicenseToken(cut);

    expect((result as LicenseFileToken).token, token);
  });

  test('retourne le premier jeton quand il y en a deux', () {
    final result = extractLicenseToken('$token\n$otherToken');

    expect((result as LicenseFileToken).token, token);
  });

  test('signale un fichier vide', () {
    for (final content in ['', '   ', '\n\n']) {
      final result = extractLicenseToken(content);

      expect(result, isA<LicenseFileError>());
      expect(
        (result as LicenseFileError).failure,
        LicenseFileFailure.empty,
      );
    }
  });

  test('signale un contenu sans jeton comme format non pris en charge', () {
    for (final content in [
      'bonjour',
      '{"license": "x"}',
      'TDB2.cGF5bG9hZA.c2lnbmF0dXJl',
    ]) {
      final result = extractLicenseToken(content);

      expect(result, isA<LicenseFileError>());
      expect(
        (result as LicenseFileError).failure,
        LicenseFileFailure.unsupportedFormat,
      );
    }
  });

  test('signale un jeton tronque comme mal forme', () {
    for (final content in ['TDB1.', 'TDB1.abc', 'TDB1']) {
      final result = extractLicenseToken(content);

      expect(result, isA<LicenseFileError>());
      expect(
        (result as LicenseFileError).failure,
        LicenseFileFailure.malformed,
      );
    }
  });
}
