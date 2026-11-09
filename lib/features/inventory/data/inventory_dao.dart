import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/catalog_tables.dart';
import '../../../core/database/tables/stock_tables.dart';
import '../domain/inventory.dart';

part 'inventory_dao.g.dart';

/// Acces aux sessions d'inventaire.
@DriftAccessor(
  tables: [InventorySessions, InventoryEntries, ProductVariants, Products],
)
class InventoryDao extends DatabaseAccessor<AppDatabase>
    with _$InventoryDaoMixin {
  InventoryDao(super.db);

  static const Uuid _uuid = Uuid();

  Future<InventorySessionRow?> openSession() {
    return (select(inventorySessions)
          ..where((t) => t.status.equals('open'))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<String> createSession({
    required String number,
    required String? userId,
    String? note,
  }) async {
    final id = _uuid.v7();
    await into(inventorySessions).insert(
      InventorySessionsCompanion.insert(
        id: id,
        number: number,
        startedAt: DateTime.now().millisecondsSinceEpoch,
        userId: Value(userId),
        note: Value(note),
      ),
    );
    return id;
  }

  /// Photographie du stock theorique de toutes les variantes suivies.
  Future<void> snapshotEntries(String sessionId) async {
    final rows =
        await (select(productVariants).join([
              innerJoin(
                products,
                products.id.equalsExp(productVariants.productId),
              ),
            ])..where(
              products.deletedAt.isNull() &
                  products.trackStock.equals(true) &
                  productVariants.isActive.equals(true),
            ))
            .get();

    await batch((batch) {
      for (final row in rows) {
        final variant = row.readTable(productVariants);
        batch.insert(
          inventoryEntries,
          InventoryEntriesCompanion.insert(
            id: _uuid.v7(),
            sessionId: sessionId,
            variantId: variant.id,
            systemQtyMilli: variant.stockMilli,
          ),
        );
      }
    });
  }

  Future<List<InventoryEntryView>> entries(String sessionId) async {
    final rows =
        await (select(inventoryEntries).join([
                innerJoin(
                  productVariants,
                  productVariants.id.equalsExp(inventoryEntries.variantId),
                ),
                innerJoin(
                  products,
                  products.id.equalsExp(productVariants.productId),
                ),
              ])
              ..where(inventoryEntries.sessionId.equals(sessionId))
              ..orderBy([OrderingTerm.asc(products.name)]))
            .get();

    return rows.map((row) {
      final entry = row.readTable(inventoryEntries);
      final variant = row.readTable(productVariants);
      final product = row.readTable(products);
      return InventoryEntryView(
        entryId: entry.id,
        variantId: entry.variantId,
        productName: product.name,
        variantLabel: variant.label,
        systemQtyMilli: entry.systemQtyMilli,
        countedQtyMilli: entry.countedQtyMilli,
        unitSymbol: null,
      );
    }).toList();
  }

  Future<void> updateCounted(String entryId, int? countedMilli) {
    return (update(inventoryEntries)..where((t) => t.id.equals(entryId))).write(
      InventoryEntriesCompanion(countedQtyMilli: Value(countedMilli)),
    );
  }

  Future<void> attachMovement(String entryId, String movementId) {
    return (update(inventoryEntries)..where((t) => t.id.equals(entryId))).write(
      InventoryEntriesCompanion(movementId: Value(movementId)),
    );
  }

  Future<void> closeSession(String sessionId, int closedAt) {
    return (update(
      inventorySessions,
    )..where((t) => t.id.equals(sessionId))).write(
      InventorySessionsCompanion(
        status: const Value('closed'),
        closedAt: Value(closedAt),
      ),
    );
  }

  Future<void> cancelSession(String sessionId) {
    return (update(
      inventorySessions,
    )..where((t) => t.id.equals(sessionId))).write(
      InventorySessionsCompanion(
        status: const Value('cancelled'),
        closedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<List<InventorySessionRow>> recentSessions({int limit = 20}) {
    return (select(inventorySessions)
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(limit))
        .get();
  }
}
