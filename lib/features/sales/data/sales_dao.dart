import 'package:drift/drift.dart';

import '../../../core/values/price_tier.dart';
import '../domain/sale.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sales_tables.dart';

part 'sales_dao.g.dart';

/// Acces aux ventes et a leurs lignes.
@DriftAccessor(tables: [Sales, SaleItems, Customers])
class SalesDao extends DatabaseAccessor<AppDatabase> with _$SalesDaoMixin {
  SalesDao(super.db);

  Future<void> insertSale(SalesCompanion sale) => into(sales).insert(sale);

  Future<void> insertItems(List<SaleItemsCompanion> items) async {
    if (items.isEmpty) {
      return;
    }
    await batch((batch) => batch.insertAll(saleItems, items));
  }

  Future<Sale?> findById(String id) async {
    final row = await (select(
      sales,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final mapped = await _mapSales([row]);
    return mapped.isEmpty ? null : mapped.first;
  }

  Future<List<Sale>> list({
    DateTime? from,
    DateTime? to,
    String? customerId,
    bool includeCancelled = true,
    int limit = 100,
  }) async {
    final statement = select(sales);
    if (!includeCancelled) {
      statement.where((t) => t.status.equals('validated'));
    }
    if (customerId != null) {
      statement.where((t) => t.customerId.equals(customerId));
    }
    if (from != null) {
      statement.where(
        (t) => t.soldAt.isBiggerOrEqualValue(from.millisecondsSinceEpoch),
      );
    }
    if (to != null) {
      statement.where(
        (t) => t.soldAt.isSmallerThanValue(to.millisecondsSinceEpoch),
      );
    }
    statement
      ..orderBy([(t) => OrderingTerm.desc(t.soldAt)])
      ..limit(limit);

    return _mapSales(await statement.get());
  }

  Future<void> updatePaymentState({
    required String saleId,
    required int paidCentimes,
    required int dueCentimes,
  }) {
    return (update(sales)..where((t) => t.id.equals(saleId))).write(
      SalesCompanion(
        paidCentimes: Value(paidCentimes),
        dueCentimes: Value(dueCentimes),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> markCancelled({
    required String saleId,
    required int cancelledAt,
    String? userId,
    String? reason,
  }) {
    return (update(sales)..where((t) => t.id.equals(saleId))).write(
      SalesCompanion(
        status: const Value('cancelled'),
        cancelledAt: Value(cancelledAt),
        cancelledBy: Value(userId),
        cancelReason: Value(reason),
        dueCentimes: const Value(0),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<int> count({bool includeCancelled = false}) async {
    final row = await customSelect(
      includeCancelled
          ? 'SELECT COUNT(*) AS c FROM sales'
          : "SELECT COUNT(*) AS c FROM sales WHERE status = 'validated'",
      readsFrom: {sales},
    ).getSingle();
    return row.read<int>('c');
  }

  Future<List<Sale>> _mapSales(List<SaleRow> rows) async {
    if (rows.isEmpty) {
      return const [];
    }
    final ids = rows.map((row) => row.id).toList();

    final itemRows =
        await (select(saleItems)
              ..where((t) => t.saleId.isIn(ids))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
    final itemsBySale = <String, List<SaleItem>>{};
    for (final item in itemRows) {
      itemsBySale
          .putIfAbsent(item.saleId, () => [])
          .add(
            SaleItem(
              id: item.id,
              productId: item.productId,
              variantId: item.variantId,
              productName: item.productNameSnapshot,
              unitSymbol: item.unitSymbolSnapshot,
              qtyMilli: item.qtyMilli,
              unitPriceCentimes: item.unitPriceCentimes,
              discountCentimes: item.discountCentimes,
              lineTotalCentimes: item.lineTotalCentimes,
              costUnitCentimes: item.costUnitCentimes,
            ),
          );
    }

    final customerIds = rows
        .map((row) => row.customerId)
        .whereType<String>()
        .toSet()
        .toList();
    final customerRows = customerIds.isEmpty
        ? const <CustomerRow>[]
        : await (select(customers)..where((t) => t.id.isIn(customerIds))).get();
    final customerNames = {for (final row in customerRows) row.id: row.name};

    return rows
        .map(
          (row) => Sale(
            id: row.id,
            number: row.number,
            status: SaleStatus.fromDb(row.status),
            priceTier: PriceTier.fromDb(row.priceTier),
            customerId: row.customerId,
            customerName: row.customerId == null
                ? null
                : customerNames[row.customerId],
            subtotalCentimes: row.subtotalCentimes,
            discountCentimes: row.discountCentimes,
            taxCentimes: row.taxCentimes,
            totalCentimes: row.totalCentimes,
            costTotalCentimes: row.costTotalCentimes,
            paidCentimes: row.paidCentimes,
            dueCentimes: row.dueCentimes,
            soldAt: DateTime.fromMillisecondsSinceEpoch(row.soldAt),
            note: row.note,
            cancelReason: row.cancelReason,
            cancelledAt: row.cancelledAt == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(row.cancelledAt!),
            items: itemsBySale[row.id] ?? const [],
          ),
        )
        .toList();
  }
}
