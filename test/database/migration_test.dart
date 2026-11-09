import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';

import '../generated_migrations/schema.dart';

/// Verifie que les migrations v1 -> v2 -> v3 sont correctes et **sans perte de
/// donnees**.
///
/// Les schemas d'anciennes versions sont exportes dans `drift_schemas/` : sans
/// eux, il serait impossible de reconstituer une base d'ancienne version.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('une base v1 atteint le schema courant', () async {
    final connection = await verifier.startAt(1);
    final database = AppDatabase(connection);

    await verifier.migrateAndValidate(database, 3);

    await database.close();
  });

  test('les donnees v1 survivent aux migrations', () async {
    final schema = await verifier.schemaAt(1);

    schema.rawDatabase.execute('''
      INSERT INTO units (id, code, name_fr, name_ar, symbol, allows_decimals,
                         is_active, position)
      VALUES ('unit_custom', 'custom', 'Unite personnalisee', NULL, 'cu', 0, 1, 99)
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO categories (id, parent_id, name, name_ar, position, is_active,
                              deleted_at)
      VALUES ('cat_custom', NULL, 'Epicerie', NULL, 1, 1, NULL)
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO products (id, sku, name, name_ar, description, category_id,
                            unit_id, barcode, barcode_carton, units_per_carton,
                            price_retail_centimes, price_semi_wholesale_centimes,
                            price_wholesale_centimes, price_carton_centimes,
                            cost_avg_centimes, tax_rate_id, price_includes_tax,
                            min_stock_milli, track_stock, image_path, is_active,
                            created_at, updated_at, deleted_at)
      VALUES ('p_legacy', NULL, 'Produit existant', NULL, NULL, 'cat_custom',
              'unit_custom', NULL, NULL, NULL, 5000, NULL, NULL, NULL, 3200,
              NULL, 1, 500, 1, NULL, 1, 0, 0, NULL)
    ''');

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 3);

    final units = await database.select(database.units).get();
    expect(
      units.any((unit) => unit.id == 'unit_custom'),
      isTrue,
      reason: 'les unites existantes ne doivent pas etre perdues',
    );

    final products = await database.select(database.products).get();
    final legacy = products.firstWhere((product) => product.id == 'p_legacy');
    expect(legacy.name, 'Produit existant');
    expect(legacy.priceRetailCentimes, 5000);
    expect(legacy.costAvgCentimes, 3200);

    // Tables de securite (v2) et de stock (v3) presentes et vides.
    expect(await database.select(database.users).get(), isEmpty);
    expect(await database.select(database.licenses).get(), isEmpty);
    expect(await database.select(database.auditLogs).get(), isEmpty);
    expect(await database.select(database.stockMovements).get(), isEmpty);
    expect(await database.select(database.inventorySessions).get(), isEmpty);
    expect(await database.select(database.inventoryEntries).get(), isEmpty);

    await database.close();
  });

  test('une base v2 migre vers v3 en conservant le catalogue', () async {
    final schema = await verifier.schemaAt(2);

    schema.rawDatabase.execute('''
      INSERT INTO products (id, sku, name, name_ar, description, category_id,
                            unit_id, barcode, barcode_carton, units_per_carton,
                            price_retail_centimes, price_semi_wholesale_centimes,
                            price_wholesale_centimes, price_carton_centimes,
                            cost_avg_centimes, tax_rate_id, price_includes_tax,
                            min_stock_milli, track_stock, image_path, is_active,
                            created_at, updated_at, deleted_at)
      VALUES ('p_v2', NULL, 'Produit v2', NULL, NULL, NULL,
              'unit_piece', NULL, NULL, NULL, 1500, NULL, NULL, NULL, 900,
              NULL, 1, 0, 1, NULL, 1, 0, 0, NULL)
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO product_variants (id, product_id, label, sku, barcode, size,
                                    color, reference, stock_milli, is_default,
                                    is_active, position, created_at, updated_at)
      VALUES ('v_v2', 'p_v2', NULL, NULL, NULL, NULL, NULL, NULL, 4000, 1, 1, 0, 0, 0)
    ''');

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 3);

    final product = await (database.select(
      database.products,
    )..where((t) => t.id.equals('p_v2'))).getSingle();
    expect(product.name, 'Produit v2');

    final variant = await (database.select(
      database.productVariants,
    )..where((t) => t.id.equals('v_v2'))).getSingle();
    expect(variant.stockMilli, 4000);

    // Le grand livre de stock demarre vide : le stock existant n'est pas
    // retroactivement inventé en mouvement.
    expect(await database.select(database.stockMovements).get(), isEmpty);

    await database.close();
  });
}
