import 'package:drift/drift.dart';

import '../../../features/purchases/domain/purchase.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/catalog_tables.dart';
import '../../../core/database/tables/sales_tables.dart';

part 'purchases_dao.g.dart';

/// Acces aux achats, lignes de commande et receptions.
@DriftAccessor(tables: [Purchases, PurchaseItems, Products, Suppliers])
class PurchasesDao extends DatabaseAccessor<AppDatabase>
    with _$PurchasesDaoMixin {
  PurchasesDao(super.db);

  Future<void> insertPurchase(PurchasesCompanion purchase) =>
      into(purchases).insert(purchase);

  Future<void> insertItems(List<PurchaseItemsCompanion> items) async {
    if (items.isEmpty) {
      return;
    }
    await batch((batch) => batch.insertAll(purchaseItems, items));
  }

  Future<Purchase?> findById(String id) async {
    final row = await (select(
      purchases,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final mapped = await _map([row]);
    return mapped.isEmpty ? null : mapped.first;
  }

  Future<List<Purchase>> list({
    int limit = 100,
    bool includeCancelled = true,
  }) async {
    final statement = select(purchases);
    if (!includeCancelled) {
      statement.where((t) => t.status.isNotValue('cancelled'));
    }
    statement
      ..orderBy([(t) => OrderingTerm.desc(t.orderedAt)])
      ..limit(limit);
    return _map(await statement.get());
  }

  /// Enregistre la quantite recue sur une ligne et met a jour le total recu.
  Future<void> updateItemReceived({
    required String itemId,
    required int qtyReceivedMilli,
  }) {
    return (update(purchaseItems)..where((t) => t.id.equals(itemId))).write(
      PurchaseItemsCompanion(qtyReceivedMilli: Value(qtyReceivedMilli)),
    );
  }

  Future<void> updateReceptionState({
    required String purchaseId,
    required String status,
    required int receivedTotalCentimes,
    required int dueCentimes,
    int? receivedAt,
  }) {
    return (update(purchases)..where((t) => t.id.equals(purchaseId))).write(
      PurchasesCompanion(
        status: Value(status),
        receivedTotalCentimes: Value(receivedTotalCentimes),
        dueCentimes: Value(dueCentimes),
        receivedAt: Value(receivedAt),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> updatePaymentState({
    required String purchaseId,
    required int paidCentimes,
    required int dueCentimes,
  }) {
    return (update(purchases)..where((t) => t.id.equals(purchaseId))).write(
      PurchasesCompanion(
        paidCentimes: Value(paidCentimes),
        dueCentimes: Value(dueCentimes),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> markCancelled({
    required String purchaseId,
    required int cancelledAt,
    String? userId,
    String? reason,
  }) {
    return (update(purchases)..where((t) => t.id.equals(purchaseId))).write(
      PurchasesCompanion(
        status: const Value('cancelled'),
        cancelledAt: Value(cancelledAt),
        cancelledBy: Value(userId),
        cancelReason: Value(reason),
        paidCentimes: const Value(0),
        dueCentimes: const Value(0),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<List<Purchase>> _map(List<PurchaseRow> rows) async {
    if (rows.isEmpty) {
      return const [];
    }
    final ids = rows.map((row) => row.id).toList();

    final itemRows =
        await (select(purchaseItems)
              ..where((t) => t.purchaseId.isIn(ids))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();

    final productIds = itemRows.map((item) => item.productId).toSet().toList();
    final productRows = productIds.isEmpty
        ? const <ProductRow>[]
        : await (select(products)..where((t) => t.id.isIn(productIds))).get();
    final productNames = {for (final row in productRows) row.id: row.name};

    final itemsByPurchase = <String, List<PurchaseItem>>{};
    for (final item in itemRows) {
      itemsByPurchase
          .putIfAbsent(item.purchaseId, () => [])
          .add(
            PurchaseItem(
              id: item.id,
              productId: item.productId,
              variantId: item.variantId,
              productName: productNames[item.productId] ?? '',
              qtyOrderedMilli: item.qtyOrderedMilli,
              qtyReceivedMilli: item.qtyReceivedMilli,
              unitCostCentimes: item.unitCostCentimes,
              lineTotalCentimes: item.lineTotalCentimes,
            ),
          );
    }

    final supplierIds = rows
        .map((row) => row.supplierId)
        .whereType<String>()
        .toSet()
        .toList();
    final supplierRows = supplierIds.isEmpty
        ? const <SupplierRow>[]
        : await (select(suppliers)..where((t) => t.id.isIn(supplierIds))).get();
    final supplierNames = {for (final row in supplierRows) row.id: row.name};

    return rows
        .map(
          (row) => Purchase(
            id: row.id,
            number: row.number,
            status: PurchaseStatus.fromDb(row.status),
            supplierId: row.supplierId,
            supplierName: row.supplierId == null
                ? null
                : supplierNames[row.supplierId],
            subtotalCentimes: row.subtotalCentimes,
            discountCentimes: row.discountCentimes,
            totalCentimes: row.totalCentimes,
            receivedTotalCentimes: row.receivedTotalCentimes,
            paidCentimes: row.paidCentimes,
            dueCentimes: row.dueCentimes,
            orderedAt: DateTime.fromMillisecondsSinceEpoch(row.orderedAt),
            receivedAt: row.receivedAt == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(row.receivedAt!),
            note: row.note,
            items: itemsByPurchase[row.id] ?? const [],
          ),
        )
        .toList();
  }
}
