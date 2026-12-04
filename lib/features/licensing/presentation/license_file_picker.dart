import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../domain/license_file.dart';

/// Selection d'un fichier de licence `.tdbl` par l'utilisateur.
///
/// Retourne :
/// - `null` si l'utilisateur annule la selection ;
/// - `''` si le fichier choisi est vide (le contenu est alors signale comme
///   tel, et non confondu avec une annulation) ;
/// - sinon le contenu texte du fichier, decode en UTF-8 (les octets
///   invalides sont toleres : l'extraction les rejettera comme format non
///   pris en charge).
///
/// La fonction est injectable dans `LicenseActivationView`
/// (`pickLicenseFileContent`) pour que les tests puissent fournir un contenu
/// sans ouvrir le selecteur de fichiers du systeme.
Future<String?> pickLicenseFileContent() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const [licenseFileExtension],
  );
  if (result.isEmpty) {
    return null;
  }
  final bytes = await result.first.readAsBytes();
  if (bytes.isEmpty) {
    return '';
  }
  return utf8.decode(bytes, allowMalformed: true);
}
