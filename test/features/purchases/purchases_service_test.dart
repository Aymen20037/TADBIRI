import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/numbering_dao.dart';
import 'package:tadbiri/core/database/daos/parties_dao.dart';
import 'package:tadbiri/core/database/daos/payments_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/core/values/quantity.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/stock_movement.dart';
import 'package:tadbiri/features/inventory/domain/stock_service.dart';
import 'package:tadbiri/features/products/data/products_dao.dart';
import 'package:tadbiri/features/products/domain/product_service.dart';
import 'package:tadbiri/features/purchases/data/purchases_dao.dart';
import 'package:tadbiri/features/purchases/domain/purchase.dart';
import 'package:tadbiri/features/purchases/domain/purchases_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late PurchasesService purchases;
  late PartiesDao parties;
  late StockDao stockDao;
  late ProductsDao productsDao;
  late PaymentsDao paymentsDao;
  late String productId;
  late String variantId;
  late String supplierId;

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
    final productService = ProductService(
      database: database,
      productsDao: productsDao,
      stockService: stockService,
      auditDao: audit,
    );
    parties = PartiesDao(database);
    paymentsDao = PaymentsDao(database);
    purchases = PurchasesService(
      database: database,
      purchasesDao: PurchasesDao(database),
      stockService: stockService,
      stockDao: stockDao,
      productsDao: productsDao,
      numberingDao: NumberingDao(database),
      paymentsDao: paymentsDao,
      auditDao: audit,
    );

    productId = await productService.create(
      name: 'Sucre 1kg',
      unitId: 'unit_kg',
      priceRetailCentimes: 1200,
      openingStock: Quantity.parse('10'),
      openingUnitCostCentimes: 1000,
    );
    variantId = (await productService.findById(productId))!.defaultVariant!.id;
    supplierId = await parties.createSupplier(name: 'Grossiste Test');
  });

  tearDown(() async {
    await database.close();
  });

  PurchaseLineInput line({int qtyMilli = 10000, int cost = 1400}) {
    return PurchaseLineInput(
      productId: productId,
      variantId: variantId,
      qtyMilli: qtyMilli,
      unitCostCentimes: cost,
    );
  }

  Future<int> stockMilli() async => (await stockDao.variantStock(variantId))!;

  Future<int> cump() async =>
      (await productsDao.findById(productId))!.costAvgCentimes;

  test('une commande ne touche ni au stock ni au CUMP', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    expect(purchase.number, startsWith('A-'));
    expect(purchase.status, PurchaseStatus.ordered);
    expect(purchase.totalCentimes, 14000);
    expect(purchase.receivedTotalCentimes, 0);
    expect(purchase.dueCentimes, 0);
    expect((await parties.supplier(supplierId))!.balanceCentimes, 0);

    expect(await stockMilli(), 10000, reason: 'commande non recue');
    expect(await cump(), 1000);
    expect(await stockDao.movementCount(), 1, reason: 'seul le stock initial');
  });

  test('la reception met a jour le stock et le CUMP', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    final received = await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 10000},
    );

    expect(received.status, PurchaseStatus.received);
    expect(received.receivedAt, isNotNull);
    expect(received.receivedTotalCentimes, 14000);
    expect(received.dueCentimes, 14000);
    expect(await stockMilli(), 20000);

    // (10 x 10,00 + 10 x 14,00) / 20 = 12,00
    expect(await cump(), 1200);

    final movements = await stockDao.history(productId: productId);
    final reception = movements.firstWhere(
      (movement) => movement.type == StockMovementType.purchaseIn,
    );
    expect(reception.qtyDeltaMilli, 10000);
    expect(reception.unitCostCentimes, 1400);
    expect(reception.referenceType, 'purchase');
  });

  test('une reception partielle laisse le statut intermediaire', () async {
    final purchase = await purchases.createPurchase(
      lines: [line(qtyMilli: 10000)],
      supplierId: supplierId,
    );

    final partial = await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 4000},
    );

    expect(partial.status, PurchaseStatus.partiallyReceived);
    expect(partial.items.single.qtyReceivedMilli, 4000);
    expect(partial.items.single.remainingMilli, 6000);
    expect(partial.receivedTotalCentimes, 5600);
    expect(partial.dueCentimes, 5600);
    expect(await stockMilli(), 14000);

    final complete = await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 6000},
    );
    expect(complete.status, PurchaseStatus.received);
    expect(await stockMilli(), 20000);
  });

  test('une reception ne peut pas depasser la quantite commandee', () async {
    final purchase = await purchases.createPurchase(
      lines: [line(qtyMilli: 5000)],
      supplierId: supplierId,
    );

    final received = await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 999999},
    );

    expect(received.items.single.qtyReceivedMilli, 5000);
    expect(await stockMilli(), 15000);
  });

  test('deux receptions concurrentes ne depassent pas la commande', () async {
    final purchase = await purchases.createPurchase(
      lines: [line(qtyMilli: 10000)],
      supplierId: supplierId,
    );

    await Future.wait([
      for (var i = 0; i < 2; i++)
        purchases.receive(
          purchaseId: purchase.id,
          receivedByItemId: {purchase.items.single.id: 7000},
        ),
    ]);

    final updated = (await purchases.findById(purchase.id))!;
    expect(updated.items.single.qtyReceivedMilli, 10000);
    expect(updated.status, PurchaseStatus.received);
    expect(await stockMilli(), 20000);
  });

  test('un paiement avant reception devient une avance fournisseur', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    expect((await parties.supplier(supplierId))!.balanceCentimes, 0);

    final advanced = await purchases.addPayment(
      purchaseId: purchase.id,
      amountCentimes: 10000,
      methodId: 'pm_cash',
    );

    expect(advanced.paidCentimes, 10000);
    expect(advanced.dueCentimes, 0);
    expect((await parties.supplier(supplierId))!.balanceCentimes, -10000);

    final received = await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 10000},
    );
    expect(received.receivedTotalCentimes, 14000);
    expect(received.dueCentimes, 4000);
    expect((await parties.supplier(supplierId))!.balanceCentimes, 4000);
  });

  test('un paiement superieur au solde de commande est refuse', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    await expectLater(
      purchases.addPayment(
        purchaseId: purchase.id,
        amountCentimes: 20000,
        methodId: 'pm_cash',
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('deux paiements concurrents ne depassent pas la commande', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    final outcomes = await Future.wait([
      for (var i = 0; i < 2; i++)
        purchases
            .addPayment(
              purchaseId: purchase.id,
              amountCentimes: 10000,
              methodId: 'pm_cash',
            )
            .then<bool>((_) => true)
            .catchError((Object _) => false),
    ]);

    expect(outcomes.where((success) => success).length, 1);
    final updated = (await purchases.findById(purchase.id))!;
    expect(updated.paidCentimes, 10000);
    expect(updated.dueCentimes, 0);
    expect((await parties.supplier(supplierId))!.balanceCentimes, -10000);
  });

  test('une commande non recue peut etre annulee', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );

    final cancelled = await purchases.cancel(
      purchaseId: purchase.id,
      reason: 'Erreur fournisseur',
    );

    expect(cancelled.status, PurchaseStatus.cancelled);
    expect((await parties.supplier(supplierId))!.balanceCentimes, 0);
  });

  test('annuler une commande rembourse son avance', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );
    await purchases.addPayment(
      purchaseId: purchase.id,
      amountCentimes: 5000,
      methodId: 'pm_card',
    );

    final cancelled = await purchases.cancel(
      purchaseId: purchase.id,
      reason: 'Commande abandonnee',
    );

    expect(cancelled.status, PurchaseStatus.cancelled);
    expect(cancelled.paidCentimes, 0);
    expect((await parties.supplier(supplierId))!.balanceCentimes, 0);
    final payments = await paymentsDao.forPurchase(purchase.id);
    expect(payments.length, 2);
    expect(payments.any((payment) => payment.isInbound), isTrue);
    expect(payments.every((payment) => payment.methodId == 'pm_card'), isTrue);
  });

  test('un achat deja receptionne ne peut pas etre annule', () async {
    final purchase = await purchases.createPurchase(
      lines: [line()],
      supplierId: supplierId,
    );
    await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 10000},
    );

    await expectLater(
      purchases.cancel(purchaseId: purchase.id, reason: 'Trop tard'),
      throwsA(isA<ConflictFailure>()),
    );
  });

  test('le CUMP repart du cout d entree quand le stock est nul', () async {
    // Produit sans stock initial.
    final freshId =
        await ProductService(
          database: database,
          productsDao: productsDao,
          stockService: StockService(
            database: database,
            stockDao: stockDao,
            auditDao: AuditDao(database),
          ),
          auditDao: AuditDao(database),
        ).create(
          name: 'Nouveau produit',
          unitId: 'unit_piece',
          priceRetailCentimes: 500,
        );
    final fresh = (await productsDao.findById(freshId))!;

    final purchase = await purchases.createPurchase(
      lines: [
        PurchaseLineInput(
          productId: fresh.id,
          variantId: fresh.defaultVariant!.id,
          qtyMilli: 3000,
          unitCostCentimes: 250,
        ),
      ],
      supplierId: supplierId,
    );
    await purchases.receive(
      purchaseId: purchase.id,
      receivedByItemId: {purchase.items.single.id: 3000},
    );

    final updated = (await productsDao.findById(fresh.id))!;
    expect(updated.costAvgCentimes, 250);
    expect(updated.totalStockMilli, 3000);
  });
}
