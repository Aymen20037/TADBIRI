import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/users_dao.dart';
import 'package:tadbiri/core/security/auth_service.dart';
import 'package:tadbiri/core/security/pin_hasher.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late AuthService auth;
  late DateTime now;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    now = DateTime(2026, 11, 5, 10);
    auth = AuthService(
      usersDao: UsersDao(database),
      auditDao: AuditDao(database),
      hasher: const PinHasher(iterations: 1000),
      clock: () => now,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('aucun PIN au depart', () async {
    expect(await auth.hasAdminPin(), isFalse);

    final attempt = await auth.verifyPin('1234');
    expect(attempt.outcome, AuthOutcome.noUser);
  });

  test('cree le PIN administrateur et authentifie', () async {
    final user = await auth.setAdminPin(pin: '1234', fullName: 'Test');

    expect(user.role, 'admin');
    expect(await auth.hasAdminPin(), isTrue);
    expect(user.pinHash, isNot('1234'), reason: 'jamais de PIN en clair');

    final attempt = await auth.verifyPin('1234');
    expect(attempt.outcome, AuthOutcome.success);
    expect(attempt.user!.id, user.id);
  });

  test('un mauvais PIN decremente les essais restants', () async {
    await auth.setAdminPin(pin: '1234');

    final first = await auth.verifyPin('0000');
    expect(first.outcome, AuthOutcome.wrongPin);
    expect(first.remainingAttempts, AuthService.maxAttempts - 1);
    expect(first.lockedFor, isNull);

    final second = await auth.verifyPin('0000');
    expect(second.remainingAttempts, AuthService.maxAttempts - 2);
  });

  test('verrouille apres cinq echecs et refuse le bon PIN pendant le delai', () async {
    await auth.setAdminPin(pin: '1234');

    for (var i = 0; i < AuthService.maxAttempts; i++) {
      await auth.verifyPin('0000');
    }

    // Meme avec le bon PIN, l'acces reste bloque pendant la duree de penalite.
    final blocked = await auth.verifyPin('1234');
    expect(blocked.outcome, AuthOutcome.locked);
    expect(blocked.lockedFor, isNotNull);
    expect(blocked.lockedFor!.inSeconds, greaterThan(0));

    // Apres le delai, le bon PIN fonctionne a nouveau.
    now = now.add(blocked.lockedFor! + const Duration(seconds: 1));
    final retry = await auth.verifyPin('1234');
    expect(retry.outcome, AuthOutcome.success);
  });

  test('un succes remet le compteur d\'echecs a zero', () async {
    await auth.setAdminPin(pin: '1234');

    await auth.verifyPin('0000');
    await auth.verifyPin('0000');
    final success = await auth.verifyPin('1234');
    expect(success.outcome, AuthOutcome.success);

    final user = await auth.verifyPin('1234');
    expect(user.outcome, AuthOutcome.success);
    expect(user.user!.failedAttempts, 0);
  });

  test('le delai de verrouillage augmente puis plafonne', () {
    expect(AuthService.lockDurationFor(1), Duration.zero);
    expect(AuthService.lockDurationFor(4), Duration.zero);
    expect(AuthService.lockDurationFor(5), const Duration(seconds: 30));
    expect(AuthService.lockDurationFor(6), const Duration(seconds: 60));
    expect(AuthService.lockDurationFor(7), const Duration(seconds: 120));
    expect(AuthService.lockDurationFor(20), const Duration(minutes: 15));
  });

  test('le changement de PIN invalide l\'ancien', () async {
    final user = await auth.setAdminPin(pin: '1234');
    await auth.setAdminPin(pin: '9876', userId: user.id);

    final oldPin = await auth.verifyPin('1234');
    expect(oldPin.outcome, AuthOutcome.wrongPin);

    final newPin = await auth.verifyPin('9876');
    expect(newPin.outcome, AuthOutcome.success);
  });
}
