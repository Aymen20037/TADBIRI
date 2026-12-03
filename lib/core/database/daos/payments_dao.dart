import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../features/payments/domain/payment.dart';
import '../app_database.dart';
import '../tables/reference_tables.dart';
import '../tables/sales_tables.dart';
import '../tables/finance_tables.dart';

part 'payments_dao.g.dart';

/// Acces aux paiements (encaissements et reglements).
@DriftAccessor(tables: [Payments, PaymentMethods, CashSessions, CashMovements])
class PaymentsDao extends DatabaseAccessor<AppDatabase>
    with _$PaymentsDaoMixin {
  PaymentsDao(super.db);
  static const Uuid _uuid = Uuid();

  Future<List<PaymentMethodOption>> activeMethods() async {
    final rows =
        await (select(paymentMethods)
              ..where((table) => table.isActive.equals(true))
              ..orderBy([(table) => OrderingTerm.asc(table.position)]))
            .get();
    return rows
        .map(
          (row) => PaymentMethodOption(
            id: row.id,
            code: row.code,
            name: row.name,
            isCashDrawer: row.isCashDrawer,
          ),
        )
        .toList();
  }

  Future<void> insert(PaymentsCompanion payment) async {
    final method = await (select(
      paymentMethods,
    )..where((t) => t.id.equals(payment.methodId.value))).getSingle();
    final session = method.isCashDrawer
        ? await (select(
            cashSessions,
          )..where((t) => t.status.equals('open'))).getSingleOrNull()
        : null;
    final effective = session == null
        ? payment
        : payment.copyWith(cashSessionId: Value(session.id));
    final row = await into(payments).insertReturning(effective);
    if (session == null) return;

    final incoming = row.direction == 'in';
    final type = incoming
        ? (row.customerId == null ? 'sale_in' : 'customer_in')
        : (row.supplierId == null ? 'purchase_out' : 'supplier_out');
    await into(cashMovements).insert(
      CashMovementsCompanion.insert(
        id: _uuid.v7(),
        sessionId: session.id,
        type: type,
        amountCentimes: incoming ? row.amountCentimes : -row.amountCentimes,
        paymentId: Value(row.id),
        referenceType: Value(row.saleId != null ? 'sale' : 'purchase'),
        referenceId: Value(row.saleId ?? row.purchaseId),
        note: Value(row.note),
        occurredAt: row.occurredAt,
        userId: Value(row.userId),
        createdAt: row.createdAt,
      ),
    );
  }

  Future<List<Payment>> forSale(String saleId) async {
    final rows =
        await (select(payments)
              ..where((t) => t.saleId.equals(saleId))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    return _map(rows);
  }

  Future<List<Payment>> forPurchase(String purchaseId) async {
    final rows =
        await (select(payments)
              ..where((t) => t.purchaseId.equals(purchaseId))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    return _map(rows);
  }

  Future<List<Payment>> forCustomer(String customerId) async {
    final rows =
        await (select(payments)
              ..where((t) => t.customerId.equals(customerId))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    return _map(rows);
  }

  Future<List<Payment>> forSupplier(String supplierId) async {
    final rows =
        await (select(payments)
              ..where((t) => t.supplierId.equals(supplierId))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    return _map(rows);
  }

  Future<List<Payment>> recent({int limit = 50}) async {
    final rows =
        await (select(payments)
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
              ..limit(limit))
            .get();
    return _map(rows);
  }

  Future<List<Payment>> _map(List<PaymentRow> rows) async {
    if (rows.isEmpty) {
      return const [];
    }
    final methodIds = rows.map((row) => row.methodId).toSet().toList();
    final methodRows = await (select(
      paymentMethods,
    )..where((t) => t.id.isIn(methodIds))).get();
    final methodNames = {for (final row in methodRows) row.id: row.name};

    return rows
        .map(
          (row) => Payment(
            id: row.id,
            number: row.number,
            direction: PaymentDirection.fromDb(row.direction),
            methodId: row.methodId,
            methodName: methodNames[row.methodId],
            amountCentimes: row.amountCentimes,
            occurredAt: DateTime.fromMillisecondsSinceEpoch(row.occurredAt),
            saleId: row.saleId,
            purchaseId: row.purchaseId,
            customerId: row.customerId,
            supplierId: row.supplierId,
            reference: row.reference,
            note: row.note,
          ),
        )
        .toList();
  }
}
