import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/numbering_dao.dart';
import 'package:tadbiri/core/database/daos/parties_dao.dart';
import 'package:tadbiri/core/database/daos/payments_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/core/values/price_tier.dart';
import 'package:tadbiri/core/values/quantity.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/stock_movement.dart';
import 'package:tadbiri/features/inventory/domain/stock_service.dart';
import 'package:tadbiri/features/products/data/products_dao.dart';
import 'package:tadbiri/features/products/domain/product_service.dart';
import 'package:tadbiri/features/sales/data/sales_dao.dart';
import 'package:tadbiri/features/sales/domain/sale.dart';
import 'package:tadbiri/features/sales/domain/sales_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late SalesService sales;
  late PartiesDao parties;
  late StockDao stockDao;
  late ProductsDao productsDao;
  late ProductService productService;
  late PaymentsDao paymentsDao;
  late String productId;
  late String variantId;
  late String customerId;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();

    final audit = AuditDao(database);
    stockDao = StockDao(database);
    productsDao = ProductsDao(database);
    final stockService = StockService(
      database: database,
      stockDao: stockDao,
      auditDao: audit,
    );
    productService = ProductService(
      database: database,
      productsDao: productsDao,
      stockService: stockService,
      auditDao: audit,
    );
    parties = PartiesDao(database);
    paymentsDao = PaymentsDao(database);
    sales = SalesService(
      database: database,
      salesDao: SalesDao(database),
      stockService: stockService,
      productsDao: productsDao,
      numberingDao: NumberingDao(database),
      paymentsDao: paymentsDao,
      partiesDao: parties,
      auditDao: audit,
    );

    productId = await productService.create(
      name: 'Huile 5L',
      unitId: 'unit_l',
      priceRetailCentimes: 1500,
      priceWholesaleCentimes: 1200,
      openingStock: Quantity.parse('10'),
      openingUnitCostCentimes: 1000,
    );
    final product = await productService.findById(productId);
    variantId = product!.defaultVariant!.id;

    customerId = await parties.createCustomer(name: 'Client Test');
  });

  tearDown(() async {
    await database.close();
  });

  SaleLineInput line({
    int qtyMilli = 2000,
    int price = 1500,
    int lineDiscountCentimes = 0,
  }) {
    return SaleLineInput(
      productId: productId,
      variantId: variantId,
      qtyMilli: qtyMilli,
      unitPriceCentimes: price,
      lineDiscountCentimes: lineDiscountCentimes,
    );
  }

  Future<int> stockMilli() async => (await stockDao.variantStock(variantId))!;

  test('une vente comptant decremente le stock et encaisse le total', () async {
    final sale = await sales.createSale(
      lines: [line()],
      priceTier: PriceTier.retail,
      payments: const [
        SalePaymentInput(amountCentimes: 3000, methodId: 'pm_cash'),
      ],
    );

    expect(sale.number, startsWith('V-'));
    expect(sale.totalCentimes, 3000);
    expect(sale.paidCentimes, 3000);
    expect(sale.dueCentimes, 0);
    expect(sale.isCredit, isFalse);
    expect(sale.items.single.productName, 'Huile 5L');
    expect(sale.items.single.qtyMilli, 2000);

    expect(await stockMilli(), 8000, reason: '10 - 2 = 8 unites');

    final movements = await stockDao.history(productId: productId);
    final saleMovement = movements.firstWhere(
      (movement) => movement.type == StockMovementType.saleOut,
    );
    expect(saleMovement.qtyDeltaMilli, -2000);
    expect(saleMovement.referenceType, 'sale');
  });

  test('une vente a credit cree une creance client', () async {
    final sale = await sales.createSale(
      lines: [line()],
      customerId: customerId,
    );

    expect(sale.dueCentimes, 3000);
    expect(sale.paidCentimes, 0);
    expect(sale.isCredit, isTrue);

    final customer = await parties.customer(customerId);
    expect(customer!.balanceCentimes, 3000);

    // Encaissement ulterieur.
    final updated = await sales.addPayment(
      saleId: sale.id,
      amountCentimes: 2000,
      methodId: 'pm_cash',
    );
    expect(updated.paidCentimes, 2000);
    expect(updated.dueCentimes, 1000);

    final afterPayment = await parties.customer(customerId);
    expect(afterPayment!.balanceCentimes, 1000);
  });

  test('une vente a credit sans client est refusee', () async {
    await expectLater(
      sales.createSale(lines: [line()]),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await stockMilli(), 10000, reason: 'aucune vente, aucun mouvement');
  });

  test('un paiement nul ou negatif est refuse avant toute ecriture', () async {
    await expectLater(
      sales.createSale(
        lines: [line()],
        payments: const [
          SalePaymentInput(amountCentimes: -100, methodId: 'pm_cash'),
        ],
      ),
      throwsA(isA<ValidationFailure>()),
    );

    expect(await stockMilli(), 10000);
    expect(await sales.list(), isEmpty);
  });

  test('une variante appartenant a un autre produit est refusee', () async {
    final otherProductId = await productService.create(
      name: 'Autre produit',
      unitId: 'unit_piece',
      priceRetailCentimes: 500,
    );
    final otherVariantId = (await productService.findById(otherProductId))!
        .defaultVariant!
        .id;

    await expectLater(
      sales.createSale(
        lines: [
          SaleLineInput(
            productId: productId,
            variantId: otherVariantId,
            qtyMilli: 1000,
            unitPriceCentimes: 1500,
          ),
        ],
        customerId: customerId,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('la remise de ligne enregistree est la valeur plafonnee', () async {
    final sale = await sales.createSale(
      lines: [line(qtyMilli: 1000, lineDiscountCentimes: 99999)],
    );

    expect(sale.totalCentimes, 0);
    expect(sale.items.single.discountCentimes, 1500);
    expect(sale.items.single.lineTotalCentimes, 0);
  });

  test('une remise en pourcentage reduit le total', () async {
    final sale = await sales.createSale(
      lines: [line(qtyMilli: 4000)],
      discountType: 'percent',
      discountValue: 1000, // 10 %
      payments: const [
        SalePaymentInput(amountCentimes: 5400, methodId: 'pm_cash'),
      ],
    );

    expect(sale.subtotalCentimes, 6000);
    expect(sale.discountCentimes, 600);
    expect(sale.totalCentimes, 5400);
  });

  test('une remise superieure au total est plafonnee', () async {
    final sale = await sales.createSale(
      lines: [line(qtyMilli: 1000)],
      discountType: 'amount',
      discountValue: 99999,
      customerId: customerId,
    );

    expect(sale.totalCentimes, 0);
    expect(sale.discountCentimes, 1500);
  });

  test('le stock insuffisant bloque la vente quand la regle l exige', () async {
    await expectLater(
      sales.createSale(
        lines: [line(qtyMilli: 50000)],
        allowNegativeStock: false,
        customerId: customerId,
      ),
      throwsA(isA<ConflictFailure>()),
    );

    expect(await stockMilli(), 10000, reason: 'transaction annulee');
    final all = await sales.list();
    expect(all, isEmpty, reason: 'aucune vente ne doit rester en base');
  });

  test('le stock negatif est accepte par defaut', () async {
    final sale = await sales.createSale(
      lines: [line(qtyMilli: 12000)],
      customerId: customerId,
    );

    expect(sale.totalCentimes, 18000);
    expect(await stockMilli(), -2000);
  });

  test('la limite de credit est respectee', () async {
    final limited = await parties.createCustomer(
      name: 'Client limite',
      creditLimitCentimes: 1000,
    );

    await expectLater(
      sales.createSale(lines: [line()], customerId: limited),
      throwsA(isA<ConflictFailure>()),
    );
  });

  test(
    'deux ventes concurrentes respectent ensemble la limite de credit',
    () async {
      final limited = await parties.createCustomer(
        name: 'Client concurrent',
        creditLimitCentimes: 4000,
      );

      final outcomes = await Future.wait([
        for (var i = 0; i < 2; i++)
          sales
              .createSale(lines: [line()], customerId: limited)
              .then<bool>((_) => true)
              .catchError((Object _) => false),
      ]);

      expect(outcomes.where((success) => success).length, 1);
      expect((await parties.customer(limited))!.balanceCentimes, 3000);
    },
  );

  test('annuler une vente restaure le stock et rembourse', () async {
    final sale = await sales.createSale(
      lines: [line()],
      payments: const [
        SalePaymentInput(amountCentimes: 3000, methodId: 'pm_cash'),
      ],
    );
    expect(await stockMilli(), 8000);

    final cancelled = await sales.cancelSale(
      saleId: sale.id,
      reason: 'Erreur de saisie',
    );

    expect(cancelled.status, SaleStatus.cancelled);
    expect(cancelled.cancelReason, 'Erreur de saisie');
    expect(await stockMilli(), 10000, reason: 'stock restaure');

    final movements = await stockDao.history(productId: productId);
    expect(
      movements.any((m) => m.type == StockMovementType.saleReturnIn),
      isTrue,
    );

    final paymentRows = await paymentsDao.forSale(sale.id);
    expect(paymentRows.length, 2, reason: 'encaissement + remboursement');
    expect(paymentRows.any((payment) => !payment.isInbound), isTrue);
  });

  test('annuler conserve les modes des paiements mixtes', () async {
    final sale = await sales.createSale(
      lines: [line()],
      payments: const [
        SalePaymentInput(amountCentimes: 1000, methodId: 'pm_cash'),
        SalePaymentInput(amountCentimes: 2000, methodId: 'pm_card'),
      ],
    );

    await sales.cancelSale(saleId: sale.id, reason: 'Retour complet');

    final rows = await paymentsDao.forSale(sale.id);
    final refunds = rows.where((payment) => !payment.isInbound).toList();
    expect(refunds.length, 2);
    expect(refunds.map((payment) => payment.methodId).toSet(), {
      'pm_cash',
      'pm_card',
    });
    expect(
      refunds.fold<int>(0, (sum, payment) => sum + payment.amountCentimes),
      3000,
    );
  });

  test('deux encaissements concurrents ne depassent pas le reste du', () async {
    final sale = await sales.createSale(
      lines: [line()],
      customerId: customerId,
    );

    final outcomes = await Future.wait([
      for (var i = 0; i < 2; i++)
        sales
            .addPayment(
              saleId: sale.id,
              amountCentimes: 2000,
              methodId: 'pm_cash',
            )
            .then<bool>((_) => true)
            .catchError((Object _) => false),
    ]);

    expect(outcomes.where((success) => success).length, 1);
    final updated = (await sales.findById(sale.id))!;
    expect(updated.paidCentimes, 2000);
    expect(updated.dueCentimes, 1000);
  });

  test('annuler deux fois est refuse', () async {
    final sale = await sales.createSale(
      lines: [line()],
      customerId: customerId,
    );
    await sales.cancelSale(saleId: sale.id, reason: 'Test');

    await expectLater(
      sales.cancelSale(saleId: sale.id, reason: 'Test'),
      throwsA(isA<ConflictFailure>()),
    );
  });

  test('annuler une vente a credit annule la creance', () async {
    final sale = await sales.createSale(
      lines: [line()],
      customerId: customerId,
    );
    expect((await parties.customer(customerId))!.balanceCentimes, 3000);

    await sales.cancelSale(saleId: sale.id, reason: 'Retour');

    expect((await parties.customer(customerId))!.balanceCentimes, 0);
  });

  test('les ventes annulees restent dans l historique', () async {
    final sale = await sales.createSale(
      lines: [line()],
      customerId: customerId,
    );
    await sales.cancelSale(saleId: sale.id, reason: 'Test');

    final all = await sales.list();
    expect(all.length, 1);
    expect(all.single.status, SaleStatus.cancelled);
  });

  test('le benefice brut deduit le cout des marchandises', () async {
    final sale = await sales.createSale(
      lines: [line()],
      payments: const [
        SalePaymentInput(amountCentimes: 3000, methodId: 'pm_cash'),
      ],
    );

    // 2 x 15,00 vendus, cout 2 x 10,00 => 10,00 de marge, TVA 0 sur ce produit.
    expect(sale.costTotalCentimes, 2000);
    expect(sale.grossProfit.centimes, 1000);
    expect(sale.taxCentimes, 0);
  });

  test('les quantites decimales sont exactes', () async {
    final sale = await sales.createSale(
      lines: [line(qtyMilli: 1500, price: 1234)],
      customerId: customerId,
    );
    // 1,5 x 12,34 = 18,51
    expect(sale.totalCentimes, 1851);
    expect(await stockMilli(), 8500);
  });
}
