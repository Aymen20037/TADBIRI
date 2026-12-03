import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/shared/services/backup_service.dart';

void main() {
  test('sauvegarde, verifie et restaure une base SQLite complete', () async {
    final directory = await Directory.systemTemp.createTemp(
      'tadbiri_backup_test_',
    );
    final databaseFile = File(
      '${directory.path}${Platform.pathSeparator}tadbiri.sqlite',
    );
    var database = AppDatabase(NativeDatabase(databaseFile));
    addTearDown(() async {
      try {
        await database.close();
      } on Object {
        // La restauration ferme volontairement la première connexion.
      }
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    await database.customSelect('SELECT 1').get();
    await database
        .into(database.appKv)
        .insert(AppKvCompanion.insert(key: 'backup_test', value: 'avant'));
    final service = BackupService(
      database: database,
      auditDao: AuditDao(database),
      databasePath: databaseFile.path,
      installationId: 'installation-test',
    );
    final bytes = await service.create(userId: 'admin');
    final validated = await service.validate(bytes);
    expect(validated.manifest.schemaVersion, database.schemaVersion);
    expect(validated.manifest.installationId, 'installation-test');

    await (database.update(database.appKv)
          ..where((row) => row.key.equals('backup_test')))
        .write(const AppKvCompanion(value: Value('apres')));
    await service.restore(bytes, userId: 'admin');

    database = AppDatabase(NativeDatabase(databaseFile));
    final restored = await (database.select(
      database.appKv,
    )..where((row) => row.key.equals('backup_test'))).getSingle();
    expect(restored.value, 'avant');
  });
}
