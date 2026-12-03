import 'dart:math';

import 'package:drift/drift.dart' show Value;

import '../database/app_database.dart';
import '../database/daos/audit_dao.dart';
import '../database/daos/users_dao.dart';
import 'pin_hasher.dart';

/// Authentification locale par PIN, avec verrouillage progressif.
///
/// Un PIN de 4 a 6 chiffres ne resiste pas a une attaque hors ligne : la vraie
/// protection est le **nombre limite d'essais** et le delai croissant. C'est
/// donc ici, et pas dans l'interface, que la regle est appliquee.
class AuthService {
  AuthService({
    required UsersDao usersDao,
    required AuditDao auditDao,
    PinHasher hasher = const PinHasher(),
    DateTime Function()? clock,
  }) : _usersDao = usersDao,
       _auditDao = auditDao,
       _hasher = hasher,
       _clock = clock ?? DateTime.now;

  final UsersDao _usersDao;
  final AuditDao _auditDao;
  final PinHasher _hasher;
  final DateTime Function() _clock;

  /// Nombre d'essais avant le premier verrouillage.
  static const int maxAttempts = 5;

  /// Duree de verrouillage : 30 s, puis double a chaque echec supplementaire,
  /// plafonnee a 15 minutes.
  static Duration lockDurationFor(int failedAttempts) {
    if (failedAttempts < maxAttempts) {
      return Duration.zero;
    }
    final extra = min(failedAttempts - maxAttempts, 5);
    final seconds = min(30 * pow(2, extra).toInt(), 900);
    return Duration(seconds: seconds);
  }

  Future<bool> hasAdminPin() async =>
      (await _usersDao.findActiveAdmin()) != null;

  /// Cree le PIN administrateur (premiere configuration) ou le remplace.
  Future<User> setAdminPin({
    required String pin,
    String fullName = 'Administrateur',
    String? userId,
  }) async {
    final credentials = await _hasher.hash(pin);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (userId != null) {
      await _usersDao.replacePin(
        userId: userId,
        pinHash: credentials.hashBase64,
        pinSalt: credentials.saltBase64,
        pinIterations: credentials.iterations,
      );
      await _auditDao.record(
        action: 'auth.pin.changed',
        userId: userId,
        entityType: 'user',
        entityId: userId,
      );
      return (await _usersDao.findById(userId))!;
    }

    final existing = await _usersDao.findActiveAdmin();
    if (existing != null) {
      await _usersDao.replacePin(
        userId: existing.id,
        pinHash: credentials.hashBase64,
        pinSalt: credentials.saltBase64,
        pinIterations: credentials.iterations,
      );
      await _auditDao.record(
        action: 'auth.pin.changed',
        userId: existing.id,
        entityType: 'user',
        entityId: existing.id,
      );
      return (await _usersDao.findById(existing.id))!;
    }

    const id = 'user_admin';
    await _usersDao.insertUser(
      UsersCompanion(
        id: const Value(id),
        fullName: Value(fullName),
        pinHash: Value(credentials.hashBase64),
        pinSalt: Value(credentials.saltBase64),
        pinIterations: Value(credentials.iterations),
        role: const Value('admin'),
        isActive: const Value(true),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await _auditDao.record(
      action: 'auth.pin.created',
      userId: id,
      entityType: 'user',
      entityId: id,
    );
    return (await _usersDao.findById(id))!;
  }

  /// Verifie un PIN. Ne leve jamais : retourne toujours un resultat explicite.
  Future<AuthAttempt> verifyPin(String pin, {String? userId}) async {
    final now = _clock();
    final user = userId == null
        ? await _usersDao.findActiveAdmin()
        : await _usersDao.findActiveById(userId);
    if (user == null) {
      return const AuthAttempt.noUser();
    }

    final lockedUntilMs = user.lockedUntil;
    if (lockedUntilMs != null) {
      final lockedUntil = DateTime.fromMillisecondsSinceEpoch(lockedUntilMs);
      if (now.isBefore(lockedUntil)) {
        return AuthAttempt.locked(lockedUntil.difference(now));
      }
    }

    final isValid = await _hasher.verify(
      pin: pin,
      hashBase64: user.pinHash,
      saltBase64: user.pinSalt,
      iterations: user.pinIterations,
    );

    if (isValid) {
      await _usersDao.resetFailures(user.id);
      await _auditDao.record(
        action: 'auth.pin.success',
        userId: user.id,
        entityType: 'user',
        entityId: user.id,
      );
      return AuthAttempt.success(user);
    }

    final attempts = user.failedAttempts + 1;
    final lock = lockDurationFor(attempts);
    await _usersDao.registerFailure(
      userId: user.id,
      failedAttempts: attempts,
      lockedUntil: lock > Duration.zero
          ? now.add(lock).millisecondsSinceEpoch
          : null,
    );
    await _auditDao.record(
      action: 'auth.pin.failure',
      userId: user.id,
      entityType: 'user',
      entityId: user.id,
      afterJson: '{"attempts":$attempts}',
    );

    return AuthAttempt.wrongPin(
      remainingAttempts: max(0, maxAttempts - attempts),
      lockedFor: lock > Duration.zero ? lock : null,
    );
  }
}

/// Resultat d'une verification de PIN.
final class AuthAttempt {
  const AuthAttempt._({
    required this.outcome,
    this.user,
    this.remainingAttempts = 0,
    this.lockedFor,
  });

  const AuthAttempt.success(User user)
    : this._(outcome: AuthOutcome.success, user: user);

  const AuthAttempt.wrongPin({
    required int remainingAttempts,
    Duration? lockedFor,
  }) : this._(
         outcome: AuthOutcome.wrongPin,
         remainingAttempts: remainingAttempts,
         lockedFor: lockedFor,
       );

  const AuthAttempt.locked(Duration remaining)
    : this._(outcome: AuthOutcome.locked, lockedFor: remaining);

  const AuthAttempt.noUser() : this._(outcome: AuthOutcome.noUser);

  final AuthOutcome outcome;
  final User? user;
  final int remainingAttempts;
  final Duration? lockedFor;

  bool get isSuccess => outcome == AuthOutcome.success;
}

enum AuthOutcome { success, wrongPin, locked, noUser }
