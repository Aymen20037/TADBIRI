import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/daos/audit_dao.dart';
import '../database/daos/users_dao.dart';
import 'permissions.dart';
import 'pin_hasher.dart';

final class UserAdministrationService {
  UserAdministrationService({
    required UsersDao usersDao,
    required AuditDao auditDao,
    PinHasher hasher = const PinHasher(),
  }) : _usersDao = usersDao,
       _auditDao = auditDao,
       _hasher = hasher;

  final UsersDao _usersDao;
  final AuditDao _auditDao;
  final PinHasher _hasher;
  static const Uuid _uuid = Uuid();

  Future<List<User>> list() => _usersDao.allUsers();

  Future<User> create({
    required String fullName,
    required String? username,
    required String pin,
    required UserRole role,
    required String actorUserId,
  }) async {
    final name = fullName.trim();
    final login = _normalizeUsername(username);
    if (name.isEmpty || !PinHasher.isValidPin(pin)) {
      throw const FormatException('Utilisateur ou PIN invalide.');
    }
    if (login != null && await _usersDao.findByUsername(login) != null) {
      throw const FormatException("Ce nom d'utilisateur existe déjà.");
    }
    final credentials = await _hasher.hash(pin);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v7();
    await _usersDao.insertUser(
      UsersCompanion(
        id: Value(id),
        fullName: Value(name),
        username: Value(login),
        pinHash: Value(credentials.hashBase64),
        pinSalt: Value(credentials.saltBase64),
        pinIterations: Value(credentials.iterations),
        role: Value(role.dbValue),
        isActive: const Value(true),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await _auditDao.record(
      action: 'user.created',
      userId: actorUserId,
      entityType: 'user',
      entityId: id,
      afterJson: jsonEncode({'name': name, 'role': role.dbValue}),
    );
    return (await _usersDao.findById(id))!;
  }

  Future<void> update({
    required User user,
    required String fullName,
    required String? username,
    required UserRole role,
    required bool isActive,
    required String actorUserId,
  }) async {
    final name = fullName.trim();
    final login = _normalizeUsername(username);
    if (name.isEmpty) throw const FormatException('Nom requis.');
    final duplicate = login == null
        ? null
        : await _usersDao.findByUsername(login);
    if (duplicate != null && duplicate.id != user.id) {
      throw const FormatException("Ce nom d'utilisateur existe déjà.");
    }
    if (user.id == actorUserId && !isActive) {
      throw const FormatException(
        'Vous ne pouvez pas désactiver votre compte.',
      );
    }
    if (user.role == UserRole.admin.dbValue &&
        (role != UserRole.admin || !isActive)) {
      final activeAdmins = (await _usersDao.allActive())
          .where((item) => item.role == UserRole.admin.dbValue)
          .length;
      if (activeAdmins <= 1) {
        throw const FormatException(
          'Le dernier administrateur doit rester actif.',
        );
      }
    }
    await _usersDao.updateProfile(
      userId: user.id,
      fullName: name,
      username: login,
      role: role.dbValue,
      isActive: isActive,
    );
    await _auditDao.record(
      action: 'user.updated',
      userId: actorUserId,
      entityType: 'user',
      entityId: user.id,
      beforeJson: jsonEncode({'name': user.fullName, 'role': user.role}),
      afterJson: jsonEncode({
        'name': name,
        'role': role.dbValue,
        'active': isActive,
      }),
    );
  }

  Future<void> resetPin({
    required User user,
    required String pin,
    required String actorUserId,
  }) async {
    if (!PinHasher.isValidPin(pin)) {
      throw const FormatException('PIN invalide.');
    }
    final credentials = await _hasher.hash(pin);
    await _usersDao.replacePin(
      userId: user.id,
      pinHash: credentials.hashBase64,
      pinSalt: credentials.saltBase64,
      pinIterations: credentials.iterations,
    );
    await _auditDao.record(
      action: 'user.pin.reset',
      userId: actorUserId,
      entityType: 'user',
      entityId: user.id,
    );
  }

  String? _normalizeUsername(String? value) {
    final normalized = value?.trim().toLowerCase();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
