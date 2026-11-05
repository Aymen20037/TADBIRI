import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/security_tables.dart';

part 'users_dao.g.dart';

/// Acces aux comptes locaux.
@DriftAccessor(tables: [Users])
class UsersDao extends DatabaseAccessor<AppDatabase> with _$UsersDaoMixin {
  UsersDao(super.db);

  /// Compte administrateur actif (une seule installation = un administrateur
  /// en phase 2 ; les autres profils arrivent en phase 6).
  Future<User?> findActiveAdmin() {
    return (select(users)
          ..where((t) => t.role.equals('admin') & t.isActive.equals(true))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<User?> findById(String id) {
    return (select(users)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<User>> allActive() {
    return (select(users)..where((t) => t.isActive.equals(true))).get();
  }

  Future<void> insertUser(UsersCompanion user) => into(users).insert(user);

  Future<void> replacePin({
    required String userId,
    required String pinHash,
    required String pinSalt,
    required int pinIterations,
  }) {
    return (update(users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(
        pinHash: Value(pinHash),
        pinSalt: Value(pinSalt),
        pinIterations: Value(pinIterations),
        failedAttempts: const Value(0),
        lockedUntil: const Value(null),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> registerFailure({
    required String userId,
    required int failedAttempts,
    int? lockedUntil,
  }) {
    return (update(users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(
        failedAttempts: Value(failedAttempts),
        lockedUntil: Value(lockedUntil),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> resetFailures(String userId) {
    return (update(users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(
        failedAttempts: const Value(0),
        lockedUntil: const Value(null),
        lastLoginAt: Value(DateTime.now().millisecondsSinceEpoch),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }
}
