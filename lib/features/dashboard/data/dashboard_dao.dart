import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/catalog_tables.dart';
import '../../../core/values/rounding.dart';
import '../domain/catalog_summary.dart';

part 'dashboard_dao.g.dart';

/// Requetes d'agregation du tableau de bord.
///
/// Le calcul de la valeur du stock se fait en entiers : on somme
/// `stock_milli * cout_centimes`, puis on divise par 1000 **une seule fois**,
/// avec l'arrondi unique de l'application. Diviser dans SQL tronquerait.
@DriftAccessor(tables: [Products, ProductVariants])
class DashboardDao extends DatabaseAccessor<AppDatabase>
    with _$DashboardDaoMixin {
  DashboardDao(super.db);

  Future<CatalogSummary> catalogSummary() async {
    final rows = await customSelect(
      '''
      SELECT
        (SELECT COUNT(*) FROM products
          WHERE deleted_at IS NULL AND is_active = 1) AS product_count,
        COALESCE(SUM(v.stock_milli * p.cost_avg_centimes), 0) AS stock_value_raw,
        COALESCE(SUM(CASE WHEN v.stock_milli <= 0 THEN 1 ELSE 0 END), 0)
          AS out_of_stock,
        COALESCE(SUM(CASE WHEN v.stock_milli > 0
                           AND p.min_stock_milli > 0
                           AND v.stock_milli <= p.min_stock_milli
                         THEN 1 ELSE 0 END), 0) AS low_stock
      FROM product_variants v
      JOIN products p ON p.id = v.product_id
      WHERE v.is_active = 1 AND p.track_stock = 1 AND p.deleted_at IS NULL
      ''',
      readsFrom: {products, productVariants},
    ).get();

    if (rows.isEmpty) {
      return const CatalogSummary.empty();
    }

    final row = rows.first;
    return CatalogSummary(
      productCount: row.read<int>('product_count'),
      stockValueCentimes: divideRoundInt(
        row.read<int>('stock_value_raw'),
        1000,
      ),
      outOfStockCount: row.read<int>('out_of_stock'),
      lowStockCount: row.read<int>('low_stock'),
    );
  }
}
