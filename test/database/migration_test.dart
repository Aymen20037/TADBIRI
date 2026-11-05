import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';

import '../generated_migrations/schema.dart';

/// Verifie que la migration v1 -> v2 (utilisateurs, licences, journal d'audit)
/// est correcte et **sans perte de donnees**.
///
/// Le schema v1 est exporte dans `drift_schemas/drift_schema_v1.json` : sans ce
/// fichier, il serait impossible de reconstituer une base d'ancienne version.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('le schema v2 est atteint depuis une base v1', () async {
    final connection = await verifier.startAt(1);
    final database = AppDatabase(connection);

    await verifier.migrateAndValidate(database, 2);

    await database.close();
  });

  test('les donnees existantes survivent a la migration', () async {
    final schema = await verifier.schemaAt(1);

    // Donnees ecrites avec la structure v1 (avant l'ajout des tables securite).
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
    await verifier.migrateAndValidate(database, 2);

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

    // Les nouvelles tables existent et sont vides sur une base migree.
    expect(await database.select(database.users).get(), isEmpty);
    expect(await database.select(database.licenses).get(), isEmpty);
    expect(await database.select(database.auditLogs).get(), isEmpty);

    await database.close();
  });
}
