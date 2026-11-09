import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/core/values/quantity.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/stock_movement.dart';
import 'package:tadbiri/features/inventory/domain/stock_service.dart';
import 'package:tadbiri/features/products/data/products_dao.dart';
import 'package:tadbiri/features/products/domain/product_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ProductsDao productsDao;
  late StockDao stockDao;
  late StockService stockService;
  late ProductService productService;
  late String variantId;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    productsDao = ProductsDao(database);
    stockDao = StockDao(database);
    final audit = AuditDao(database);
    stockService = StockService(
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

    final productId = await productService.create(
      name: 'Huile 5L',
      unitId: 'unit_l',
      priceRetailCentimes: 7500,
      openingStock: Quantity.parse('10'),
    );
    final product = await productService.findById(productId);
    variantId = product!.defaultVariant!.id;
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> stockOf(String variant) async =>
      (await stockDao.variantStock(variant)) ?? 0;

  test('le stock initial est enregistre comme un mouvement', () async {
    expect(await stockOf(variantId), 10000);

    final history = await stockDao.history();
    expect(history.length, 1);
    expect(history.single.type, StockMovementType.opening);
    expect(history.single.qtyDeltaMilli, 10000);
  });

  test('une entree augmente le stock et laisse une trace', () async {
    await stockService.record(
      variantId: variantId,
      type: StockMovementType.purchaseIn,
      quantity: Quantity.parse('5'),
    );

    expect(await stockOf(variantId), 15000);

    final history = await stockDao.history();
    expect(history.first.type, StockMovementType.purchaseIn);
    expect(history.first.qtyDeltaMilli, 5000);
  });

  test('une sortie diminue le stock et stocke un delta negatif', () async {
    await stockService.record(
      variantId: variantId,
      type: StockMovementType.saleOut,
      quantity: Quantity.parse('2,5'),
    );

    expect(await stockOf(variantId), 7500);

    final history = await stockDao.history();
    expect(history.first.qtyDeltaMilli, -2500);
    expect(history.first.isEntry, isFalse);
  });

  test('refuse une quantite nulle', () async {
    await expectLater(
      stockService.record(
        variantId: variantId,
        type: StockMovementType.purchaseIn,
        quantity: Quantity.zero,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await stockOf(variantId), 10000, reason: 'aucun mouvement ecrit');
  });

  test('exige un motif pour un ajustement', () async {
    await expectLater(
      stockService.record(
        variantId: variantId,
        type: StockMovementType.adjustmentOut,
        quantity: Quantity.parse('1'),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await stockOf(variantId), 10000);
  });

  test('bloque le stock negatif quand la regle l\'exige', () async {
    await expectLater(
      stockService.record(
        variantId: variantId,
        type: StockMovementType.saleOut,
        quantity: Quantity.parse('50'),
        allowNegative: false,
      ),
      throwsA(isA<ConflictFailure>()),
    );
    expect(await stockOf(variantId), 10000, reason: 'transaction annulee');
    expect(await stockDao.movementCount(), 1, reason: 'seul le stock initial');
  });

  test('autorise le stock negatif par defaut', () async {
    await stockService.record(
      variantId: variantId,
      type: StockMovementType.saleOut,
      quantity: Quantity.parse('12'),
    );
    expect(await stockOf(variantId), -2000);
  });

  test('ajuste le stock a la quantite comptee', () async {
    final movement = await stockService.adjustToCounted(
      variantId: variantId,
      counted: Quantity.parse('7'),
      reason: 'Casse',
    );

    expect(movement, isNotNull);
    expect(movement!.type, StockMovementType.adjustmentOut);
    expect(movement.qtyDeltaMilli, -3000);
    expect(await stockOf(variantId), 7000);
  });

  test('aucun mouvement si le compte est deja correct', () async {
    final before = await stockDao.movementCount();

    final movement = await stockService.adjustToCounted(
      variantId: variantId,
      counted: Quantity.parse('10'),
      reason: 'Verification',
    );

    expect(movement, isNull);
    expect(await stockDao.movementCount(), before);
  });

  test('le cache de stock reste coherent avec le grand livre', () async {
    await stockService.record(
      variantId: variantId,
      type: StockMovementType.purchaseIn,
      quantity: Quantity.parse('3'),
    );
    await stockService.record(
      variantId: variantId,
      type: StockMovementType.saleOut,
      quantity: Quantity.parse('1,5'),
    );

    final reconciliation = await stockDao.reconcile();
    final row = reconciliation.firstWhere((r) => r.variantId == variantId);

    expect(row.isConsistent, isTrue);
    expect(row.cachedMilli, row.ledgerMilli);
    expect(row.ledgerMilli, 11500);
  });

  test('un mouvement inconnu de variante est refuse', () async {
    await expectLater(
      stockService.record(
        variantId: 'inexistant',
        type: StockMovementType.purchaseIn,
        quantity: Quantity.parse('1'),
      ),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
