import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/errors/app_failure.dart';
import 'package:tadbiri/core/values/money.dart';
import 'package:tadbiri/core/values/quantity.dart';
import 'package:tadbiri/features/products/data/products_dao.dart';
import 'package:tadbiri/features/products/domain/product.dart';
import 'package:tadbiri/features/products/domain/product_service.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/stock_movement.dart';
import 'package:tadbiri/features/inventory/domain/stock_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ProductsDao productsDao;
  late ProductService productService;
  late StockDao stockDao;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    productsDao = ProductsDao(database);
    stockDao = StockDao(database);
    final audit = AuditDao(database);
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
  });

  tearDown(() async {
    await database.close();
  });

  test('cree un produit avec sa variante par defaut', () async {
    final id = await productService.create(
      name: 'Sucre 1kg',
      unitId: 'unit_kg',
      priceRetailCentimes: 1200,
      priceWholesaleCentimes: 1000,
      minStockMilli: 5000,
    );

    final product = await productService.findById(id);

    expect(product, isNotNull);
    expect(product!.name, 'Sucre 1kg');
    expect(product.retailPrice, const Money(1200));
    expect(product.variants.length, 1);
    expect(product.defaultVariant!.isDefault, isTrue);
    expect(product.minStock, Quantity.parse('5'));
  });

  test('le stock initial cree un mouvement et met a jour le stock', () async {
    final id = await productService.create(
      name: 'Farine',
      unitId: 'unit_kg',
      priceRetailCentimes: 900,
      openingStock: Quantity.parse('12,5'),
      openingUnitCostCentimes: 650,
    );

    final product = await productService.findById(id);
    expect(product!.totalStockMilli, 12500);
    expect(product.totalStock, Quantity.parse('12,5'));

    final history = await stockDao.history(productId: id);
    expect(history.length, 1);
    expect(history.single.type, StockMovementType.opening);
    expect(history.single.qtyDeltaMilli, 12500);
  });

  test('refuse un nom vide', () async {
    await expectLater(
      productService.create(
        name: '   ',
        unitId: 'unit_piece',
        priceRetailCentimes: 100,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await productsDao.productCount(), 0);
  });

  test('refuse un prix negatif', () async {
    await expectLater(
      productService.create(
        name: 'Produit',
        unitId: 'unit_piece',
        priceRetailCentimes: -1,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('refuse un code-barres deja utilise', () async {
    await productService.create(
      name: 'Premier',
      unitId: 'unit_piece',
      priceRetailCentimes: 100,
      barcode: '6111234567890',
    );

    await expectLater(
      productService.create(
        name: 'Second',
        unitId: 'unit_piece',
        priceRetailCentimes: 200,
        barcode: '6111234567890',
      ),
      throwsA(isA<ConflictFailure>()),
    );

    expect(
      await productsDao.productCount(),
      1,
      reason: 'le produit en conflit ne doit pas etre cree',
    );
  });

  test('retrouve un produit par son code-barres', () async {
    await productService.create(
      name: 'The vert',
      unitId: 'unit_pack',
      priceRetailCentimes: 3500,
      barcode: '6110000000017',
    );

    final found = await productService.findByBarcode('6110000000017');
    expect(found?.name, 'The vert');

    expect(await productService.findByBarcode('0000000000000'), isNull);
  });

  test('la recherche filtre par nom et par categorie', () async {
    final categoryId = await productsDao.createCategory(name: 'Boissons');
    await productService.create(
      name: 'Jus orange',
      unitId: 'unit_l',
      priceRetailCentimes: 800,
      categoryId: categoryId,
    );
    await productService.create(
      name: 'Pain',
      unitId: 'unit_piece',
      priceRetailCentimes: 200,
    );

    final byName = await productService.search(query: 'jus');
    expect(byName.length, 1);
    expect(byName.single.name, 'Jus orange');

    final byCategory = await productService.search(categoryId: categoryId);
    expect(byCategory.length, 1);
    expect(byCategory.single.categoryName, 'Boissons');
  });

  test('les filtres rupture et stock faible sont exacts', () async {
    await productService.create(
      name: 'En rupture',
      unitId: 'unit_piece',
      priceRetailCentimes: 100,
      minStockMilli: 5000,
    );
    await productService.create(
      name: 'Stock faible',
      unitId: 'unit_piece',
      priceRetailCentimes: 100,
      minStockMilli: 5000,
      openingStock: Quantity.parse('2'),
    );
    await productService.create(
      name: 'Stock correct',
      unitId: 'unit_piece',
      priceRetailCentimes: 100,
      minStockMilli: 5000,
      openingStock: Quantity.parse('50'),
    );

    final out = await productService.search(
      filter: ProductStockFilter.outOfStock,
    );
    expect(out.map((p) => p.name), ['En rupture']);

    final low = await productService.search(
      filter: ProductStockFilter.lowStock,
    );
    expect(low.map((p) => p.name), ['Stock faible']);
  });

  test(
    'l\'archivage retire le produit de la liste mais conserve l\'historique',
    () async {
      final id = await productService.create(
        name: 'Produit archive',
        unitId: 'unit_piece',
        priceRetailCentimes: 100,
        openingStock: Quantity.parse('5'),
      );

      await productService.archive(id);

      expect(await productService.findById(id), isNotNull);
      final visible = await productService.search();
      expect(visible.any((p) => p.id == id), isFalse);
      expect(
        await stockDao.movementCount(),
        1,
        reason: 'les mouvements restent dans le grand livre',
      );
    },
  );

  test('la mise a jour modifie les prix sans toucher au stock', () async {
    final id = await productService.create(
      name: 'Produit',
      unitId: 'unit_piece',
      priceRetailCentimes: 100,
      openingStock: Quantity.parse('4'),
    );

    await productService.update(
      id: id,
      name: 'Produit renomme',
      unitId: 'unit_piece',
      priceRetailCentimes: 150,
      priceWholesaleCentimes: 120,
    );

    final product = await productService.findById(id);
    expect(product!.name, 'Produit renomme');
    expect(product.priceRetailCentimes, 150);
    expect(product.priceWholesaleCentimes, 120);
    expect(product.totalStockMilli, 4000);
  });
}
