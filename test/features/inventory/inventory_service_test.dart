import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/core/values/quantity.dart';
import 'package:tadbiri/features/inventory/data/inventory_dao.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/inventory_service.dart';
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
  late InventoryService inventoryService;
  late ProductService productService;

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
    inventoryService = InventoryService(
      database: database,
      inventoryDao: InventoryDao(database),
      stockService: stockService,
      auditDao: audit,
    );
    productService = ProductService(
      database: database,
      productsDao: productsDao,
      stockService: stockService,
      auditDao: audit,
    );

    await productService.create(
      name: 'Produit A',
      unitId: 'unit_piece',
      priceRetailCentimes: 1000,
      openingStock: Quantity.parse('10'),
    );
    await productService.create(
      name: 'Produit B',
      unitId: 'unit_piece',
      priceRetailCentimes: 2000,
      openingStock: Quantity.parse('5'),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('demarre un inventaire avec une photographie du stock', () async {
    expect(await inventoryService.currentSession(), isNull);

    await inventoryService.start();

    final session = await inventoryService.currentSession();
    expect(session, isNotNull);
    expect(session!.isOpen, isTrue);
    expect(session.entries.length, 2);
    expect(session.number, startsWith('INV-'));
    expect(
      session.entries.map((entry) => entry.systemQtyMilli).toList()..sort(),
      [5000, 10000],
    );
  });

  test('refuse un second inventaire simultane', () async {
    await inventoryService.start();

    await expectLater(
      inventoryService.start(),
      throwsA(isA<ConflictFailure>()),
    );
  });

  test(
    'la cloture genere un mouvement par ecart et corrige le stock',
    () async {
      await inventoryService.start();
      final session = await inventoryService.currentSession();
      final entries = session!.entries;

      // Produit A : 10 comptes pour 7 => perte de 3
      final entryA = entries.firstWhere((e) => e.productName == 'Produit A');
      await inventoryService.saveCount(entryA.entryId, Quantity.parse('7'));

      // Produit B : compte identique => aucun mouvement
      final entryB = entries.firstWhere((e) => e.productName == 'Produit B');
      await inventoryService.saveCount(entryB.entryId, Quantity.parse('5'));

      final movements = await inventoryService.close();
      expect(movements, 1);

      final productA = (await productService.search()).firstWhere(
        (product) => product.name == 'Produit A',
      );
      expect(productA.totalStockMilli, 7000);

      final history = await stockDao.history(productId: productA.id);
      final inventoryLoss = history.firstWhere(
        (movement) => movement.type == StockMovementType.inventoryLoss,
      );
      expect(inventoryLoss.qtyDeltaMilli, -3000);

      expect(await inventoryService.currentSession(), isNull);
    },
  );

  test('un gain d\'inventaire augmente le stock', () async {
    await inventoryService.start();
    final session = await inventoryService.currentSession();
    final entry = session!.entries.firstWhere(
      (e) => e.productName == 'Produit B',
    );
    await inventoryService.saveCount(entry.entryId, Quantity.parse('9'));

    await inventoryService.close();

    final productB = (await productService.search()).firstWhere(
      (product) => product.name == 'Produit B',
    );
    expect(productB.totalStockMilli, 9000);

    final history = await stockDao.history(productId: productB.id);
    expect(
      history.any((m) => m.type == StockMovementType.inventoryGain),
      isTrue,
    );
  });

  test('l\'annulation ne touche pas au stock', () async {
    await inventoryService.start();
    final session = await inventoryService.currentSession();
    await inventoryService.saveCount(
      session!.entries.first.entryId,
      Quantity.parse('999'),
    );

    await inventoryService.cancel();

    expect(await inventoryService.currentSession(), isNull);
    final products = await productService.search();
    expect(products.map((p) => p.totalStockMilli).toList()..sort(), [
      5000,
      10000,
    ]);
  });

  test('la cloture sans comptage ne cree aucun mouvement', () async {
    await inventoryService.start();
    final before = await stockDao.movementCount();

    final movements = await inventoryService.close();

    expect(movements, 0);
    expect(await stockDao.movementCount(), before);
  });
}
