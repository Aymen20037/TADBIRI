import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/catalog_tables.dart';
import '../../../core/database/tables/reference_tables.dart';
import '../../../core/database/tables/stock_tables.dart';
import '../domain/stock_movement.dart';

part 'stock_dao.g.dart';

/// Acces au grand livre de stock et a l'historique des mouvements.
@DriftAccessor(tables: [StockMovements, ProductVariants, Products, Units])
class StockDao extends DatabaseAccessor<AppDatabase> with _$StockDaoMixin {
  StockDao(super.db);

  Future<void> insertMovement(StockMovementsCompanion movement) =>
      into(stockMovements).insert(movement);

  /// Somme des mouvements d'une variante : la verite du stock.
  Future<int> ledgerMilli(String variantId) async {
    final row = await customSelect(
      'SELECT COALESCE(SUM(qty_delta_milli), 0) AS total '
      'FROM stock_movements WHERE variant_id = ?',
      variables: [Variable<String>(variantId)],
      readsFrom: {stockMovements},
    ).getSingle();
    return row.read<int>('total');
  }

  /// Met a jour le cache `stock_milli` (appele dans la transaction du mouvement).
  Future<void> setVariantStock(String variantId, int stockMilli) {
    return (update(
      productVariants,
    )..where((t) => t.id.equals(variantId))).write(
      ProductVariantsCompanion(
        stockMilli: Value(stockMilli),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<int?> variantStock(String variantId) async {
    final row = await (select(
      productVariants,
    )..where((t) => t.id.equals(variantId))).getSingleOrNull();
    return row?.stockMilli;
  }

  /// Stock total d'un produit (somme de ses variantes), en milli-unites.
  Future<int> productStockMilli(String productId) async {
    final row = await customSelect(
      'SELECT COALESCE(SUM(stock_milli), 0) AS total '
      'FROM product_variants WHERE product_id = ?',
      variables: [Variable<String>(productId)],
      readsFrom: {productVariants},
    ).getSingle();
    return row.read<int>('total');
  }

  /// Contexte necessaire pour valider un mouvement (produit + suivi de stock).
  Future<VariantContext?> variantContext(String variantId) async {
    final row = await (select(productVariants).join([
      innerJoin(products, products.id.equalsExp(productVariants.productId)),
    ])..where(productVariants.id.equals(variantId))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final variant = row.readTable(productVariants);
    final product = row.readTable(products);
    return VariantContext(
      variantId: variant.id,
      productId: product.id,
      productName: product.name,
      trackStock: product.trackStock,
      stockMilli: variant.stockMilli,
      unitSymbol: null,
    );
  }

  Future<List<StockMovement>> history({
    String? productId,
    String? variantId,
    int limit = 100,
  }) async {
    final query = select(stockMovements).join([
      innerJoin(products, products.id.equalsExp(stockMovements.productId)),
      innerJoin(
        productVariants,
        productVariants.id.equalsExp(stockMovements.variantId),
      ),
      leftOuterJoin(units, units.id.equalsExp(products.unitId)),
    ]);

    if (productId != null) {
      query.where(stockMovements.productId.equals(productId));
    }
    if (variantId != null) {
      query.where(stockMovements.variantId.equals(variantId));
    }
    query
      ..orderBy([OrderingTerm.desc(stockMovements.occurredAt)])
      ..limit(limit);

    final rows = await query.get();
    return rows
        .map(
          (row) => StockMovement(
            id: row.readTable(stockMovements).id,
            productId: row.readTable(stockMovements).productId,
            productName: row.readTable(products).name,
            variantId: row.readTable(stockMovements).variantId,
            variantLabel: row.readTable(productVariants).label,
            unitSymbol: row.readTableOrNull(units)?.symbol,
            type: StockMovementType.fromDb(row.readTable(stockMovements).type),
            qtyDeltaMilli: row.readTable(stockMovements).qtyDeltaMilli,
            occurredAt: DateTime.fromMillisecondsSinceEpoch(
              row.readTable(stockMovements).occurredAt,
            ),
            reason: row.readTable(stockMovements).reason,
            note: row.readTable(stockMovements).note,
            referenceType: row.readTable(stockMovements).referenceType,
            referenceId: row.readTable(stockMovements).referenceId,
            unitCostCentimes: row.readTable(stockMovements).unitCostCentimes,
          ),
        )
        .toList();
  }

  /// Compare le cache de stock a la somme des mouvements.
  ///
  /// Tout ecart signale une ecriture hors transaction : c'est un controle de
  /// coherence, pas une fonctionnalite utilisateur.
  Future<List<StockReconciliation>> reconcile() async {
    final rows = await customSelect(
      '''
      SELECT v.id AS variant_id,
             p.name AS product_name,
             v.label AS variant_label,
             v.stock_milli AS cached,
             COALESCE((SELECT SUM(m.qty_delta_milli) FROM stock_movements m
                       WHERE m.variant_id = v.id), 0) AS ledger
      FROM product_variants v
      JOIN products p ON p.id = v.product_id
      WHERE p.deleted_at IS NULL
      ORDER BY ABS(v.stock_milli - COALESCE((SELECT SUM(m.qty_delta_milli)
               FROM stock_movements m WHERE m.variant_id = v.id), 0)) DESC
      ''',
      readsFrom: {productVariants, products, stockMovements},
    ).get();

    return rows
        .map(
          (row) => StockReconciliation(
            variantId: row.read<String>('variant_id'),
            productName: row.read<String>('product_name'),
            variantLabel: row.read<String?>('variant_label'),
            cachedMilli: row.read<int>('cached'),
            ledgerMilli: row.read<int>('ledger'),
          ),
        )
        .toList();
  }

  Future<int> movementCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS c FROM stock_movements',
      readsFrom: {stockMovements},
    ).getSingle();
    return row.read<int>('c');
  }
}
