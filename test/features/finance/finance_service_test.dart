import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/numbering_dao.dart';
import 'package:tadbiri/core/database/daos/payments_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/features/finance/data/finance_dao.dart';
import 'package:tadbiri/features/finance/domain/finance_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late FinanceDao dao;
  late FinanceService service;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    dao = FinanceDao(database);
    service = FinanceService(
      database: database,
      dao: dao,
      numberingDao: NumberingDao(database),
      auditDao: AuditDao(database),
    );
  });

  tearDown(() => database.close());

  test('ouverture unique, mouvements et fermeture calculent l ecart', () async {
    final now = DateTime(2026, 11, 19, 8);
    await service.openCash(openingCentimes: 10000, now: now);
    expect((await service.openSession())!.number, 'C-2026-000001');

    await expectLater(
      service.openCash(openingCentimes: 0, now: now),
      throwsA(isA<ConflictFailure>()),
    );

    await service.addCashMovement(
      type: 'deposit_in',
      amountCentimes: 2500,
      now: now,
    );
    await service.addCashMovement(
      type: 'withdrawal_out',
      amountCentimes: 500,
      now: now,
    );
    expect((await service.openSession())!.expectedNowCentimes, 12000);

    await service.closeCash(countedCentimes: 11800, now: now);
    expect(await service.openSession(), isNull);
    final closed = (await service.recentSessions()).single;
    expect(closed.expectedClosingCentimes, 12000);
    expect(closed.differenceCentimes, -200);
  });

  test(
    'depense especes exige une caisse et cree le mouvement atomique',
    () async {
      await expectLater(
        service.createExpense(
          categoryId: 'exp_rent',
          methodId: 'pm_cash',
          amountCentimes: 3000,
        ),
        throwsA(isA<ConflictFailure>()),
      );
      expect(await service.expenses(), isEmpty);

      await service.openCash(openingCentimes: 10000);
      final id = await service.createExpense(
        categoryId: 'exp_rent',
        methodId: 'pm_cash',
        amountCentimes: 3000,
        description: 'Loyer test',
      );

      expect(id, isNotEmpty);
      expect((await service.expenses()).single.number, startsWith('D-'));
      expect((await service.openSession())!.expectedNowCentimes, 7000);
      expect(await database.select(database.cashMovements).get(), hasLength(1));
    },
  );

  test('depense non especes ne touche pas la caisse', () async {
    await service.createExpense(
      categoryId: 'exp_phone',
      methodId: 'pm_card',
      amountCentimes: 1200,
    );
    expect(await database.select(database.cashMovements).get(), isEmpty);
    expect((await service.overview()).expensesCentimes, 1200);
  });

  test('un paiement especes alimente la session ouverte', () async {
    await service.openCash(openingCentimes: 5000);
    final now = DateTime.now().millisecondsSinceEpoch;
    await PaymentsDao(database).insert(
      PaymentsCompanion.insert(
        id: 'payment_cash',
        number: 'P-2026-000001',
        direction: 'in',
        methodId: 'pm_cash',
        amountCentimes: 2500,
        occurredAt: now,
        businessDate: 20261119,
        createdAt: Value(now),
      ),
    );

    expect((await service.openSession())!.expectedNowCentimes, 7500);
    final payment = await (database.select(
      database.payments,
    )..where((t) => t.id.equals('payment_cash'))).getSingle();
    expect(payment.cashSessionId, isNotNull);
  });
}
