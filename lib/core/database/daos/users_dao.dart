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

  Future<User?> findActiveById(String id) {
    return (select(users)..where(
          (t) =>
              t.id.equals(id) & t.isActive.equals(true) & t.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<User?> findByUsername(String username) {
    return (select(users)..where(
          (t) => t.username.lower().equals(username.trim().toLowerCase()),
        ))
        .getSingleOrNull();
  }

  Future<List<User>> allActive() {
    return (select(users)
          ..where((t) => t.isActive.equals(true) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
        .get();
  }

  Future<List<User>> allUsers() {
    return (select(users)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
        .get();
  }

  Future<void> insertUser(UsersCompanion user) => into(users).insert(user);

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    required String? username,
    required String role,
    required bool isActive,
  }) {
    return (update(users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(
        fullName: Value(fullName),
        username: Value(username),
        role: Value(role),
        isActive: Value(isActive),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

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
