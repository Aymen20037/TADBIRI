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
                         THEN 1 ELSE 0 END), 0) AS low_stock,
        (SELECT COALESCE(SUM(total_centimes), 0) FROM sales
          WHERE status = 'validated') AS turnover,
        (SELECT COALESCE(SUM(CASE WHEN direction = 'in'
          THEN amount_centimes ELSE -amount_centimes END), 0)
          FROM payments WHERE sale_id IS NOT NULL) AS collected,
        (SELECT COALESCE(SUM(due_centimes), 0) FROM sales
          WHERE status = 'validated') AS receivables,
        (SELECT COALESCE(SUM(total_centimes - tax_centimes - cost_total_centimes), 0)
          FROM sales WHERE status = 'validated') AS gross_margin,
        (SELECT COALESCE(SUM(CASE
          WHEN received_total_centimes > paid_centimes
          THEN received_total_centimes - paid_centimes ELSE 0 END), 0)
          FROM purchases WHERE status <> 'cancelled') AS supplier_debt
      FROM product_variants v
      JOIN products p ON p.id = v.product_id
      WHERE v.is_active = 1 AND p.track_stock = 1 AND p.deleted_at IS NULL
      ''',
      readsFrom: {
        products,
        productVariants,
        attachedDatabase.sales,
        attachedDatabase.purchases,
        attachedDatabase.payments,
      },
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
      turnoverCentimes: row.read<int>('turnover'),
      collectedCentimes: row.read<int>('collected'),
      receivablesCentimes: row.read<int>('receivables'),
      grossMarginCentimes: row.read<int>('gross_margin'),
      supplierDebtCentimes: row.read<int>('supplier_debt'),
    );
  }
}
