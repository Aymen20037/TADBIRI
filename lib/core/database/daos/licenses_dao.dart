import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/security_tables.dart';

part 'licenses_dao.g.dart';

/// Acces a la licence de l'installation.
@DriftAccessor(tables: [Licenses])
class LicensesDao extends DatabaseAccessor<AppDatabase>
    with _$LicensesDaoMixin {
  LicensesDao(super.db);

  /// Licence courante. Une installation ne possede qu'une licence active :
  /// l'activation remplace la precedente (apres trace d'audit).
  Future<License?> current() async {
    return (select(licenses)
          ..orderBy([(t) => OrderingTerm.desc(t.activatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> save(LicensesCompanion license) =>
      into(licenses).insert(license, mode: InsertMode.insertOrReplace);

  Future<void> markVerified(String id) {
    return (update(licenses)..where((t) => t.id.equals(id))).write(
      LicensesCompanion(
        lastVerifiedAt: Value(DateTime.now().millisecondsSinceEpoch),
        status: const Value('active'),
      ),
    );
  }

  Future<void> updateStatus(String id, String status) {
    return (update(licenses)..where((t) => t.id.equals(id))).write(
      LicensesCompanion(status: Value(status)),
    );
  }

  Future<void> deleteAll() => delete(licenses).go();
}
