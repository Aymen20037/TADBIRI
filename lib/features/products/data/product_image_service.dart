import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Copie les photos de produits dans le stockage prive de l'application.
///
/// On ne conserve **jamais** le chemin renvoye par le selecteur de fichiers :
/// il peut pointer vers un cache temporaire supprime par le systeme, ou vers une
/// autorisation qui expire. La photo est copiee dans un dossier de l'application
/// et c'est ce chemin relatif qui est stocke en base.
class ProductImageService {
  ProductImageService({Future<Directory> Function()? documentsDirectory})
    : _documentsDirectory =
          documentsDirectory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documentsDirectory;

  static const String _folder = 'product_images';
  static const Uuid _uuid = Uuid();

  Future<String> save(String sourcePath) async {
    final documents = await _documentsDirectory();
    final directory = Directory(p.join(documents.path, _folder));
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    final extension = p.extension(sourcePath);
    final fileName = '${_uuid.v7()}${extension.isEmpty ? '.jpg' : extension}';
    final destination = File(p.join(directory.path, fileName));
    await File(sourcePath).copy(destination.path);
    return p.join(_folder, fileName);
  }

  /// Resout un chemin relatif stocke en base vers un fichier absolu.
  Future<File?> resolve(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) {
      return null;
    }
    final documents = await _documentsDirectory();
    final file = File(p.join(documents.path, relativePath));
    return file.existsSync() ? file : null;
  }

  Future<void> delete(String? relativePath) async {
    final file = await resolve(relativePath);
    if (file != null) {
      await file.delete();
    }
  }
}
