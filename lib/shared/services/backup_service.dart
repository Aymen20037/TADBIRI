import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/audit_dao.dart';

final class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.installationId,
    required this.databaseSha256,
  });

  final int formatVersion;
  final int schemaVersion;
  final DateTime createdAt;
  final String installationId;
  final String databaseSha256;

  Map<String, Object?> toJson() => {
    'formatVersion': formatVersion,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'installationId': installationId,
    'databaseSha256': databaseSha256,
  };

  factory BackupManifest.fromJson(Map<String, Object?> json) => BackupManifest(
    formatVersion: json['formatVersion'] as int,
    schemaVersion: json['schemaVersion'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String),
    installationId: json['installationId'] as String,
    databaseSha256: json['databaseSha256'] as String,
  );
}

final class ValidatedBackup {
  const ValidatedBackup({required this.manifest, required this.databaseBytes});
  final BackupManifest manifest;
  final Uint8List databaseBytes;
}

final class BackupService {
  BackupService({
    required AppDatabase database,
    required AuditDao auditDao,
    required String databasePath,
    required String installationId,
  }) : _database = database,
       _auditDao = auditDao,
       _databasePath = p.normalize(p.absolute(databasePath)),
       _installationId = installationId;

  final AppDatabase _database;
  final AuditDao _auditDao;
  final String _databasePath;
  final String _installationId;

  Future<Uint8List> create({String? userId}) async {
    final temp = await Directory.systemTemp.createTemp('tadbiri_backup_');
    try {
      final snapshot = File(p.join(temp.path, 'tadbiri.sqlite'));
      final escaped = snapshot.path.replaceAll("'", "''");
      await _database.customStatement("VACUUM INTO '$escaped'");
      final databaseBytes = await snapshot.readAsBytes();
      final digest = sha256.convert(databaseBytes).toString();
      final manifest = BackupManifest(
        formatVersion: 1,
        schemaVersion: _database.schemaVersion,
        createdAt: DateTime.now(),
        installationId: _installationId,
        databaseSha256: digest,
      );
      final manifestBytes = utf8.encode(jsonEncode(manifest.toJson()));
      final checksumBytes = utf8.encode('$digest  tadbiri.sqlite\n');
      final archive = Archive()
        ..addFile(
          ArchiveFile('tadbiri.sqlite', databaseBytes.length, databaseBytes),
        )
        ..addFile(
          ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
        )
        ..addFile(
          ArchiveFile('checksums.sha256', checksumBytes.length, checksumBytes),
        );
      final encoded = ZipEncoder().encode(archive);
      if (encoded == null) throw StateError('Création ZIP impossible.');
      await _auditDao.record(
        action: 'backup.created',
        userId: userId,
        entityType: 'database',
        afterJson: jsonEncode({'sha256': digest}),
      );
      return Uint8List.fromList(encoded);
    } finally {
      if (await temp.exists()) await temp.delete(recursive: true);
    }
  }

  Future<ValidatedBackup> validate(Uint8List bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final databaseEntry = archive.findFile('tadbiri.sqlite');
    final manifestEntry = archive.findFile('manifest.json');
    final checksumEntry = archive.findFile('checksums.sha256');
    if (databaseEntry == null ||
        manifestEntry == null ||
        checksumEntry == null) {
      throw const FormatException('Archive TADBIRI incomplète.');
    }
    final databaseBytes = Uint8List.fromList(
      databaseEntry.content as List<int>,
    );
    final manifestJson = jsonDecode(
      utf8.decode(manifestEntry.content as List<int>),
    );
    if (manifestJson is! Map<String, Object?>) {
      throw const FormatException('Manifeste invalide.');
    }
    final manifest = BackupManifest.fromJson(manifestJson);
    if (manifest.formatVersion != 1) {
      throw const FormatException('Version de sauvegarde non supportée.');
    }
    if (manifest.schemaVersion > _database.schemaVersion) {
      throw const FormatException(
        'Cette sauvegarde nécessite une version plus récente de TADBIRI.',
      );
    }
    final actualHash = sha256.convert(databaseBytes).toString();
    final checksumText = utf8.decode(checksumEntry.content as List<int>);
    if (actualHash != manifest.databaseSha256 ||
        !checksumText.startsWith(actualHash)) {
      throw const FormatException('Checksum de sauvegarde invalide.');
    }
    final temp = await Directory.systemTemp.createTemp('tadbiri_verify_');
    try {
      final file = File(p.join(temp.path, 'verify.sqlite'));
      await file.writeAsBytes(databaseBytes, flush: true);
      final sqlite = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        final integrity = sqlite
            .select('PRAGMA integrity_check')
            .first
            .values
            .first;
        if (integrity != 'ok') {
          throw const FormatException('Base SQLite corrompue.');
        }
        final version = sqlite.userVersion;
        if (version != manifest.schemaVersion) {
          throw const FormatException('Version SQLite incohérente.');
        }
      } finally {
        sqlite.close();
      }
    } finally {
      if (await temp.exists()) await temp.delete(recursive: true);
    }
    return ValidatedBackup(manifest: manifest, databaseBytes: databaseBytes);
  }

  /// Remplace la base après validation et crée d'abord une archive de secours.
  /// L'appelant doit fermer immédiatement l'application après succès.
  Future<String> restore(Uint8List bytes, {String? userId}) async {
    final validated = await validate(bytes);
    final databaseFile = File(_databasePath);
    final parent = databaseFile.parent;
    final safetyDirectory = Directory(p.join(parent.path, 'backups'));
    await safetyDirectory.create(recursive: true);
    final safetyBytes = await create(userId: userId);
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    final safetyPath = p.join(
      safetyDirectory.path,
      'before-restore-$stamp.tdbk',
    );
    await File(safetyPath).writeAsBytes(safetyBytes, flush: true);

    final replacement = File(p.join(parent.path, 'tadbiri.restore.tmp'));
    await replacement.writeAsBytes(validated.databaseBytes, flush: true);
    await _auditDao.record(
      action: 'backup.restore.requested',
      userId: userId,
      entityType: 'database',
      afterJson: jsonEncode(validated.manifest.toJson()),
    );
    await _database.close();
    if (await databaseFile.exists()) await databaseFile.delete();
    await replacement.rename(databaseFile.path);
    for (final suffix in ['-wal', '-shm']) {
      final sidecar = File('${databaseFile.path}$suffix');
      if (await sidecar.exists()) await sidecar.delete();
    }
    return safetyPath;
  }
}
