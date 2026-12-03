import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/features/finance/data/finance_dao.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late FinanceDao dao;
  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    dao = FinanceDao(database);
    for (final entry in [('p1', 'Top', 1000), ('p2', 'Flop', 500)]) {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: entry.$1,
              name: entry.$2,
              unitId: 'unit_piece',
              priceRetailCentimes: Value(entry.$3),
              costAvgCentimes: Value(entry.$3 ~/ 2),
            ),
          );
      await database
          .into(database.productVariants)
          .insert(
            ProductVariantsCompanion.insert(
              id: 'v_${entry.$1}',
              productId: entry.$1,
            ),
          );
    }
    await _sale(database, 's1', 'validated', 20261101, 'p1', 5000, 1000, 500);
    await _sale(database, 's2', 'validated', 20261110, 'p2', 1000, 500, 250);
    await _sale(database, 's3', 'cancelled', 20261110, 'p1', 9000, 1000, 500);
  });
  tearDown(() => database.close());

  test('top/flop exclut annulations et distingue le classement', () async {
    final top = await dao.productPerformance();
    final flop = await dao.productPerformance(ascending: true);
    expect(top.first.productName, 'Top');
    expect(top.first.quantityMilli, 5000);
    expect(top.first.revenueCentimes, 5000);
    expect(top.first.marginCentimes, 2500);
    expect(flop.first.productName, 'Flop');
  });

  test('filtre la période avec les dates métier', () async {
    final result = await dao.productPerformance(
      fromDate: 20261105,
      toDate: 20261130,
    );
    expect(result, hasLength(1));
    expect(result.single.productName, 'Flop');
  });
}

Future<void> _sale(
  AppDatabase db,
  String id,
  String status,
  int date,
  String productId,
  int qty,
  int price,
  int cost,
) async {
  final total = qty * price ~/ 1000;
  await db
      .into(db.sales)
      .insert(
        SalesCompanion.insert(
          id: id,
          number: 'V-$id',
          status: Value(status),
          subtotalCentimes: Value(total),
          totalCentimes: Value(total),
          costTotalCentimes: Value(qty * cost ~/ 1000),
          dueCentimes: status == 'cancelled' ? const Value(0) : Value(total),
          soldAt: date,
          businessDate: date,
          cancelledAt: status == 'cancelled'
              ? const Value(1)
              : const Value.absent(),
        ),
      );
  await db
      .into(db.saleItems)
      .insert(
        SaleItemsCompanion.insert(
          id: 'i_$id',
          saleId: id,
          productId: productId,
          variantId: 'v_$productId',
          productNameSnapshot: productId,
          qtyMilli: qty,
          unitPriceCentimes: price,
          costUnitCentimes: Value(cost),
          lineTotalCentimes: total,
        ),
      );
}
