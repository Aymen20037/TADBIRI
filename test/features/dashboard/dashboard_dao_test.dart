import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/features/dashboard/data/dashboard_dao.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late DashboardDao dao;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    dao = DashboardDao(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> addProduct({
    required String id,
    required int costCentimes,
    required int stockMilli,
    int minStockMilli = 0,
    bool trackStock = true,
  }) async {
    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            name: 'Produit $id',
            unitId: 'unit_piece',
            costAvgCentimes: Value(costCentimes),
            minStockMilli: Value(minStockMilli),
            trackStock: Value(trackStock),
          ),
        );
    await database
        .into(database.productVariants)
        .insert(
          ProductVariantsCompanion.insert(
            id: 'variant_$id',
            productId: id,
            stockMilli: Value(stockMilli),
            isDefault: const Value(true),
          ),
        );
  }

  test('une base vide renvoie des zeros reels', () async {
    final summary = await dao.catalogSummary();

    expect(summary.productCount, 0);
    expect(summary.stockValueCentimes, 0);
    expect(summary.outOfStockCount, 0);
    expect(summary.lowStockCount, 0);
    expect(summary.isEmpty, isTrue);
  });

  test('calcule la valeur du stock avec le CUMP', () async {
    // 5 unites a 10 DH => 50 DH ; 0,5 unite a 20 DH => 10 DH
    await addProduct(id: 'p1', costCentimes: 1000, stockMilli: 5000);
    await addProduct(id: 'p2', costCentimes: 2000, stockMilli: 500);

    final summary = await dao.catalogSummary();

    expect(summary.productCount, 2);
    expect(summary.stockValueCentimes, 6000, reason: '50 DH + 10 DH = 60 DH');
  });

  test('compte les ruptures et les stocks faibles', () async {
    await addProduct(id: 'ok', costCentimes: 1000, stockMilli: 10000);
    await addProduct(
      id: 'low',
      costCentimes: 1000,
      stockMilli: 1000,
      minStockMilli: 3000,
    );
    await addProduct(id: 'out', costCentimes: 1000, stockMilli: 0);

    final summary = await dao.catalogSummary();

    expect(summary.outOfStockCount, 1);
    expect(summary.lowStockCount, 1);
  });

  test(
    'distingue chiffre d affaires, encaissements, marge et dettes',
    () async {
      final now = DateTime(2026, 1, 2).millisecondsSinceEpoch;
      await database
          .into(database.sales)
          .insert(
            SalesCompanion.insert(
              id: 'sale_dashboard',
              number: 'V-TEST',
              subtotalCentimes: const Value(10000),
              taxCentimes: const Value(1000),
              totalCentimes: const Value(10000),
              costTotalCentimes: const Value(6000),
              paidCentimes: const Value(4000),
              dueCentimes: const Value(6000),
              soldAt: now,
              businessDate: 20260102,
            ),
          );
      await database
          .into(database.payments)
          .insert(
            PaymentsCompanion.insert(
              id: 'payment_dashboard',
              number: 'P-TEST',
              direction: 'in',
              methodId: 'pm_cash',
              amountCentimes: 4000,
              saleId: const Value('sale_dashboard'),
              occurredAt: now,
              businessDate: 20260102,
            ),
          );
      await database
          .into(database.purchases)
          .insert(
            PurchasesCompanion.insert(
              id: 'purchase_dashboard',
              number: 'A-TEST',
              status: const Value('received'),
              subtotalCentimes: const Value(5000),
              totalCentimes: const Value(5000),
              receivedTotalCentimes: const Value(5000),
              paidCentimes: const Value(2000),
              dueCentimes: const Value(3000),
              orderedAt: now,
              businessDate: 20260102,
            ),
          );

      final summary = await dao.catalogSummary();

      expect(summary.turnoverCentimes, 10000);
      expect(summary.collectedCentimes, 4000);
      expect(summary.receivablesCentimes, 6000);
      expect(summary.grossMarginCentimes, 3000);
      expect(summary.supplierDebtCentimes, 3000);
    },
  );

  test(
    'ignore les produits non suivis en stock et les produits supprimes',
    () async {
      await addProduct(
        id: 'service',
        costCentimes: 5000,
        stockMilli: 0,
        trackStock: false,
      );
      await addProduct(id: 'ok', costCentimes: 1000, stockMilli: 1000);

      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'deleted',
              name: 'Supprime',
              unitId: 'unit_piece',
              costAvgCentimes: const Value(9000),
              deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );
      await database
          .into(database.productVariants)
          .insert(
            ProductVariantsCompanion.insert(
              id: 'variant_deleted',
              productId: 'deleted',
              stockMilli: const Value(10000),
            ),
          );

      final summary = await dao.catalogSummary();

      expect(summary.productCount, 2, reason: 'service + ok, sans le supprime');
      expect(summary.stockValueCentimes, 1000);
      expect(
        summary.outOfStockCount,
        0,
        reason: 'le produit sans suivi de stock ne compte pas',
      );
    },
  );
}
