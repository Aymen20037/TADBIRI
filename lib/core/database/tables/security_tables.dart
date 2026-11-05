import 'package:drift/drift.dart';

/// Comptes locaux.
///
/// Le PIN n'est **jamais** stocke en clair ni de maniere reversible : on garde
/// uniquement un derive PBKDF2-HMAC-SHA256 avec un sel aleatoire par compte.
/// `pinIterations` est stocke par utilisateur pour pouvoir augmenter le cout
/// plus tard sans invalider les PIN existants (re-hachage a la connexion).
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get fullName => text()();
  TextColumn get username => text().nullable()();
  TextColumn get pinHash => text()();
  TextColumn get pinSalt => text()();
  IntColumn get pinIterations => integer()();

  /// `admin`, `manager`, `cashier`, `employee` (permissions detaillees en phase 6).
  TextColumn get role => text().withDefault(const Constant('admin'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// Protection contre le force brute : compteur + verrouillage temporaire.
  IntColumn get failedAttempts => integer().withDefault(const Constant(0))();
  IntColumn get lockedUntil => integer().nullable()();

  IntColumn get lastLoginAt => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Licence activee sur cette installation.
///
/// Le jeton recu est conserve integralement (`payloadJson` + `signature`) afin de
/// pouvoir re-verifier la signature a chaque demarrage, **hors ligne**.
class Licenses extends Table {
  TextColumn get id => text()();
  TextColumn get keyMasked => text()();
  TextColumn get edition => text()();
  TextColumn get productVersion => text()();

  IntColumn get issuedAt => integer()();
  IntColumn get activatedAt => integer()();
  IntColumn get expiresAt => integer().nullable()();

  /// Identifiant d'installation auquel la licence est liee (si fourni).
  TextColumn get installationId => text().nullable()();

  TextColumn get payloadJson => text()();
  TextColumn get signature => text()();

  /// `active`, `expired`, `revoked`.
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get lastVerifiedAt => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Journal des operations sensibles (activation, changement de PIN, annulation).
///
/// En ajout seul : aucune mise a jour, aucune suppression. Ne contient **aucun**
/// secret (pas de PIN, pas de cle de licence complete).
class AuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get action => text()();
  TextColumn get entityType => text().nullable()();
  TextColumn get entityId => text().nullable()();
  TextColumn get beforeJson => text().nullable()();
  TextColumn get afterJson => text().nullable()();
  IntColumn get occurredAt => integer()();
  TextColumn get deviceId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
