import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/users_dao.dart';
import 'package:tadbiri/core/security/permissions.dart';
import 'package:tadbiri/core/security/pin_hasher.dart';
import 'package:tadbiri/core/security/user_administration_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late UsersDao usersDao;
  late UserAdministrationService service;

  setUp(() async {
    database = createTestDatabase();
    usersDao = UsersDao(database);
    final credentials = await const PinHasher().hash('1234');
    await usersDao.insertUser(
      UsersCompanion(
        id: const Value('admin'),
        fullName: const Value('Administrateur'),
        pinHash: Value(credentials.hashBase64),
        pinSalt: Value(credentials.saltBase64),
        pinIterations: Value(credentials.iterations),
        role: const Value('admin'),
        isActive: const Value(true),
      ),
    );
    service = UserAdministrationService(
      usersDao: usersDao,
      auditDao: AuditDao(database),
    );
  });

  tearDown(() => database.close());

  test('cree un caissier avec PIN hache et audit', () async {
    final user = await service.create(
      fullName: 'Caisse 1',
      username: 'CAISSE',
      pin: '5678',
      role: UserRole.cashier,
      actorUserId: 'admin',
    );
    expect(user.username, 'caisse');
    expect(user.role, 'cashier');
    expect(user.pinHash, isNot('5678'));
    expect(
      (await database.select(database.auditLogs).get()).single.action,
      'user.created',
    );
  });

  test('refuse de desactiver le dernier administrateur', () async {
    final admin = (await usersDao.findById('admin'))!;
    expect(
      () => service.update(
        user: admin,
        fullName: admin.fullName,
        username: null,
        role: UserRole.manager,
        isActive: true,
        actorUserId: 'another-admin',
      ),
      throwsFormatException,
    );
  });
}
