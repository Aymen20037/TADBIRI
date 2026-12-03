import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/finance_tables.dart';
import '../../../core/database/tables/reference_tables.dart';
import '../../payments/domain/payment.dart';
import '../domain/finance.dart';

part 'finance_dao.g.dart';

@DriftAccessor(
  tables: [
    CashSessions,
    CashMovements,
    Expenses,
    ExpenseCategories,
    PaymentMethods,
  ],
)
class FinanceDao extends DatabaseAccessor<AppDatabase> with _$FinanceDaoMixin {
  FinanceDao(super.db);

  Future<CashSessionRow?> openSessionRow() => (select(
    cashSessions,
  )..where((t) => t.status.equals('open'))).getSingleOrNull();

  Future<int> movementTotal(String sessionId) async {
    final expression = cashMovements.amountCentimes.sum();
    final query = selectOnly(cashMovements)
      ..addColumns([expression])
      ..where(cashMovements.sessionId.equals(sessionId));
    return (await query.getSingle()).read(expression) ?? 0;
  }

  Future<CashSessionSummary?> openSession() async {
    final row = await openSessionRow();
    if (row == null) return null;
    return _session(row, await movementTotal(row.id));
  }

  Future<List<CashSessionSummary>> recentSessions({int limit = 30}) async {
    final rows =
        await (select(cashSessions)
              ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
              ..limit(limit))
            .get();
    return Future.wait([for (final row in rows) _summaryWithTotal(row)]);
  }

  Future<CashSessionSummary> _summaryWithTotal(CashSessionRow row) async =>
      _session(row, await movementTotal(row.id));

  CashSessionSummary _session(CashSessionRow row, int movement) =>
      CashSessionSummary(
        id: row.id,
        number: row.number,
        openedAt: DateTime.fromMillisecondsSinceEpoch(row.openedAt),
        closedAt: row.closedAt == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row.closedAt!),
        openingCentimes: row.openingCentimes,
        movementCentimes: movement,
        countedClosingCentimes: row.countedClosingCentimes,
        expectedClosingCentimes: row.expectedClosingCentimes,
        differenceCentimes: row.differenceCentimes,
        status: row.status,
        note: row.note,
      );

  Future<List<ExpenseCategoryOption>> activeCategories() async {
    final rows =
        await (select(expenseCategories)
              ..where((t) => t.isActive.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return [for (final row in rows) ExpenseCategoryOption(row.id, row.name)];
  }

  Future<List<PaymentMethodOption>> activeMethods() async {
    final rows =
        await (select(paymentMethods)
              ..where((t) => t.isActive.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
    return [
      for (final row in rows)
        PaymentMethodOption(
          id: row.id,
          code: row.code,
          name: row.name,
          isCashDrawer: row.isCashDrawer,
        ),
    ];
  }

  Future<List<ExpenseSummary>> expensesList({int limit = 100}) async {
    final query =
        select(expenses).join([
            innerJoin(
              expenseCategories,
              expenseCategories.id.equalsExp(expenses.categoryId),
            ),
            leftOuterJoin(
              paymentMethods,
              paymentMethods.id.equalsExp(expenses.methodId),
            ),
          ])
          ..where(expenses.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(expenses.expenseDate)])
          ..limit(limit);
    final rows = await query.get();
    return [
      for (final result in rows)
        ExpenseSummary(
          id: result.readTable(expenses).id,
          number: result.readTable(expenses).number,
          categoryId: result.readTable(expenses).categoryId,
          categoryName: result.readTable(expenseCategories).name,
          amountCentimes: result.readTable(expenses).amountCentimes,
          expenseDate: result.readTable(expenses).expenseDate,
          methodName: result.readTableOrNull(paymentMethods)?.name,
          description: result.readTable(expenses).description,
        ),
    ];
  }

  Future<FinanceOverview> overview() async {
    final row = await customSelect('''
      SELECT
        COALESCE((SELECT SUM(total_centimes) FROM sales WHERE status = 'validated'), 0) AS sales_total,
        COALESCE((SELECT SUM(received_total_centimes) FROM purchases WHERE status <> 'cancelled'), 0) AS purchases_total,
        COALESCE((SELECT SUM(amount_centimes) FROM expenses WHERE deleted_at IS NULL), 0) AS expenses_total,
        COALESCE((SELECT SUM(total_centimes - cost_total_centimes) FROM sales WHERE status = 'validated'), 0) AS gross_profit,
        COALESCE((SELECT SUM(due_centimes) FROM sales WHERE status = 'validated'), 0) AS receivables,
        COALESCE((SELECT SUM(due_centimes) FROM purchases WHERE status <> 'cancelled'), 0) AS payables
    ''').getSingle();
    return FinanceOverview(
      salesCentimes: row.read<int>('sales_total'),
      purchasesCentimes: row.read<int>('purchases_total'),
      expensesCentimes: row.read<int>('expenses_total'),
      grossProfitCentimes: row.read<int>('gross_profit'),
      receivablesCentimes: row.read<int>('receivables'),
      payablesCentimes: row.read<int>('payables'),
    );
  }

  Future<List<ProductPerformance>> productPerformance({
    int? fromDate,
    int? toDate,
    String? categoryId,
    bool ascending = false,
    int limit = 20,
  }) async {
    final clauses = <String>["s.status = 'validated'"];
    final variables = <Variable<Object>>[];
    if (fromDate != null) {
      clauses.add('s.business_date >= ?');
      variables.add(Variable<int>(fromDate));
    }
    if (toDate != null) {
      clauses.add('s.business_date <= ?');
      variables.add(Variable<int>(toDate));
    }
    if (categoryId != null) {
      clauses.add('p.category_id = ?');
      variables.add(Variable<String>(categoryId));
    }
    variables.add(Variable<int>(limit));
    final rows = await customSelect(
      '''
      SELECT p.id, p.name,
        SUM(si.qty_milli) AS quantity_milli,
        SUM(si.line_total_centimes) AS revenue_centimes,
        SUM(si.line_total_centimes -
          CAST((si.qty_milli * si.cost_unit_centimes + 500) / 1000 AS INTEGER)) AS margin_centimes
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      JOIN products p ON p.id = si.product_id
      WHERE ${clauses.join(' AND ')}
      GROUP BY p.id, p.name
      ORDER BY quantity_milli ${ascending ? 'ASC' : 'DESC'}, revenue_centimes DESC
      LIMIT ?
      ''',
      variables: variables,
      readsFrom: {db.sales, db.saleItems, db.products},
    ).get();
    return [
      for (final row in rows)
        ProductPerformance(
          productId: row.read<String>('id'),
          productName: row.read<String>('name'),
          quantityMilli: row.read<int>('quantity_milli'),
          revenueCentimes: row.read<int>('revenue_centimes'),
          marginCentimes: row.read<int>('margin_centimes'),
        ),
    ];
  }
}
