import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/features/products/data/products_dao.dart';
import 'package:tadbiri/features/products/domain/csv_import.dart';
import 'package:tadbiri/features/products/domain/product_service.dart';
import 'package:tadbiri/features/inventory/data/stock_dao.dart';
import 'package:tadbiri/features/inventory/domain/stock_service.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ProductsDao productsDao;
  late ProductService productService;
  late CsvImportService importer;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    productsDao = ProductsDao(database);
    final audit = AuditDao(database);
    final stockService = StockService(
      database: database,
      stockDao: StockDao(database),
      auditDao: audit,
    );
    productService = ProductService(
      database: database,
      productsDao: productsDao,
      stockService: stockService,
      auditDao: audit,
    );
    importer = CsvImportService();
  });

  tearDown(() async {
    await database.close();
  });

  test('analyse un CSV avec en-tete et ignore le BOM', () {
    const content =
        '\uFEFFnom,unite,prix_detail,prix_gros,code_barres,stock,seuil\n'
        'Huile 5L,piece,75.50,70,6110000000017,12,3\n'
        'Sucre,kg,12,10,,5,\n';

    final parsed = importer.parse(content);

    expect(parsed.rows.length, 2);
    expect(parsed.invalidRows, isEmpty);
    expect(parsed.validRows.first.name, 'Huile 5L');
    expect(parsed.validRows.first.priceRetailCentimes, 7550);
    expect(parsed.validRows.first.priceWholesaleCentimes, 7000);
    expect(parsed.validRows.first.barcode, '6110000000017');
    expect(parsed.validRows.first.stock!.milli, 12000);
    expect(parsed.validRows.first.minStockMilli, 3000);
  });

  test('rejette les lignes sans nom ou avec valeurs invalides', () {
    const content =
        'nom,unite,prix_detail,stock\n'
        ',piece,10,1\n'
        'Produit,piece,abc,1\n'
        'Autre,piece,10,xyz\n'
        'Valide,piece,10,2\n';

    final parsed = importer.parse(content);

    expect(parsed.invalidRows.length, 3);
    expect(parsed.validRows.length, 1);
    expect(parsed.validRows.single.name, 'Valide');
  });

  test('accepte un export Excel francais (point-virgule + virgule decimale)', () {
    // Excel en locale francaise exporte en `;` pour garder la virgule decimale.
    const content = 'nom;unite;prix_detail;stock\nHuile;kg;12,50;2,5\n';
    final parsed = importer.parse(content);

    expect(parsed.validRows.single.priceRetailCentimes, 1250);
    expect(parsed.validRows.single.stock!.milli, 2500);
  });

  test('importe les lignes valides avec stock initial', () async {
    const content =
        'nom,unite,prix_detail,code_barres,stock\n'
        'Jus orange,piece,8,6110000000024,24\n'
        'Jus pomme,piece,8,,12\n';

    final parsed = importer.parse(content);
    final units = await productsDao.listUnits();
    final outcome = await importer.apply(
      parsed: parsed,
      products: productService,
      units: units,
    );

    expect(outcome.imported, 2);
    expect(outcome.skipped, 0);

    final products = await productService.search();
    expect(products.length, 2);
    final orange = products.firstWhere((p) => p.name == 'Jus orange');
    expect(orange.totalStockMilli, 24000);
    expect(orange.barcode, '6110000000024');
  });

  test(
    'compte les lignes refusees par le service (code-barres en double)',
    () async {
      await productService.create(
        name: 'Existant',
        unitId: 'unit_piece',
        priceRetailCentimes: 100,
        barcode: '6111111111111',
      );

      const content =
          'nom,unite,prix_detail,code_barres\n'
          'Doublon,piece,10,6111111111111\n'
          'Nouveau,piece,10,6222222222222\n';

      final parsed = importer.parse(content);
      final units = await productsDao.listUnits();
      final outcome = await importer.apply(
        parsed: parsed,
        products: productService,
        units: units,
      );

      expect(outcome.imported, 1);
      expect(outcome.skipped, 1);
    },
  );

  test('utilise l\'unite par defaut si le code est inconnu', () async {
    const content = 'nom,unite,prix_detail\nProduit,unité-inconnue,10\n';

    final parsed = importer.parse(content);
    final units = await productsDao.listUnits();
    await importer.apply(
      parsed: parsed,
      products: productService,
      units: units,
    );

    final product = (await productService.search()).single;
    expect(product.unitId, 'unit_piece');
  });
}
