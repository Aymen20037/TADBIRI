import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';

import '../generated_migrations/schema.dart';

/// Verifie que les migrations v1 -> ... -> v8 sont correctes et **sans
/// perte de donnees**.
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

    await verifier.migrateAndValidate(database, 8);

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
    await verifier.migrateAndValidate(database, 8);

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
    expect(await database.select(database.customers).get(), isEmpty);
    expect(await database.select(database.suppliers).get(), isEmpty);
    expect(await database.select(database.sales).get(), isEmpty);
    expect(await database.select(database.purchases).get(), isEmpty);
    expect(await database.select(database.payments).get(), isEmpty);
    expect(await database.select(database.cashSessions).get(), isEmpty);
    expect(await database.select(database.cashMovements).get(), isEmpty);
    expect(await database.select(database.expenses).get(), isEmpty);
    expect(await database.select(database.documents).get(), isEmpty);

    await database.close();
  });

  test('une base v2 migre vers v5 en conservant le catalogue', () async {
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
    await verifier.migrateAndValidate(database, 8);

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

  test('une base v3 migre vers v5 en conservant le stock', () async {
    final schema = await verifier.schemaAt(3);

    schema.rawDatabase.execute('''
      INSERT INTO products (id, sku, name, name_ar, description, category_id,
                            unit_id, barcode, barcode_carton, units_per_carton,
                            price_retail_centimes, price_semi_wholesale_centimes,
                            price_wholesale_centimes, price_carton_centimes,
                            cost_avg_centimes, tax_rate_id, price_includes_tax,
                            min_stock_milli, track_stock, image_path, is_active,
                            created_at, updated_at, deleted_at)
      VALUES ('p_v3', NULL, 'Produit v3', NULL, NULL, NULL,
              'unit_piece', NULL, NULL, NULL, 2500, NULL, NULL, NULL, 1750,
              NULL, 1, 0, 1, NULL, 1, 0, 0, NULL)
    ''');
    schema.rawDatabase.execute('''
      INSERT INTO product_variants (id, product_id, label, sku, barcode, size,
                                    color, reference, stock_milli, is_default,
                                    is_active, position, created_at, updated_at)
      VALUES ('v_v3', 'p_v3', NULL, NULL, NULL, NULL, NULL, NULL,
              7000, 1, 1, 0, 0, 0)
    ''');

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 8);

    final product = await (database.select(
      database.products,
    )..where((t) => t.id.equals('p_v3'))).getSingle();
    final variant = await (database.select(
      database.productVariants,
    )..where((t) => t.id.equals('v_v3'))).getSingle();

    expect(product.costAvgCentimes, 1750);
    expect(variant.stockMilli, 7000);
    expect(await database.select(database.sales).get(), isEmpty);
    expect(await database.select(database.purchases).get(), isEmpty);

    await database.close();
  });

  test('une base v4 migre vers v5 en conservant les ventes', () async {
    final schema = await verifier.schemaAt(4);
    schema.rawDatabase.execute('''
      INSERT INTO sales (id, number, status, subtotal_centimes,
        line_discount_centimes, discount_centimes, tax_centimes,
        total_centimes, cost_total_centimes, paid_centimes, due_centimes,
        sold_at, business_date, created_at, updated_at)
      VALUES ('sale_v4', 'V-2026-000001', 'validated', 1000, 0, 0, 0,
        1000, 600, 1000, 0, 1, 20260101, 1, 1)
    ''');

    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 8);

    final sale = await (database.select(
      database.sales,
    )..where((t) => t.id.equals('sale_v4'))).getSingle();
    expect(sale.totalCentimes, 1000);
    expect(await database.select(database.cashSessions).get(), isEmpty);
    expect(await database.select(database.expenses).get(), isEmpty);
    await database.close();
  });

  test('une base v5 migre vers v6 en conservant les documents', () async {
    final schema = await verifier.schemaAt(5);
    schema.rawDatabase.execute('''
      INSERT INTO documents (id, type, number, status, issue_date,
        subtotal_centimes, discount_centimes, tax_centimes, total_centimes,
        created_at, updated_at)
      VALUES ('doc_v5', 'invoice', 'FAC-2026-000001', 'issued', 20260101,
        1000, 0, 0, 1000, 1, 1)
    ''');
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 8);
    final document = await database.select(database.documents).getSingle();
    expect(document.number, 'FAC-2026-000001');
    expect(document.shopName, '');
    expect(document.currencySymbol, 'DH');
    await database.close();
  });

  test('une base v6 migre vers v7 en conservant les utilisateurs', () async {
    final schema = await verifier.schemaAt(6);
    schema.rawDatabase.execute('''
      INSERT INTO users (id, full_name, username, pin_hash, pin_salt,
        pin_iterations, role, is_active, failed_attempts, created_at, updated_at)
      VALUES ('user_v6', 'Utilisateur v6', 'legacy', 'hash', 'salt',
        100000, 'cashier', 1, 0, 1, 1)
    ''');
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 8);
    final user = await database.select(database.users).getSingle();
    expect(user.fullName, 'Utilisateur v6');
    expect(user.role, 'cashier');
    final indexes = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='index' "
          "AND name IN ('ux_users_username', 'idx_audit_action_date')",
        )
        .get();
    expect(indexes, hasLength(2));
    await database.close();
  });

  test('une base v7 migre vers v8 en conservant une licence v1', () async {
    final schema = await verifier.schemaAt(7);
    schema.rawDatabase.execute('''
      INSERT INTO licenses (id, key_masked, edition, product_version,
        issued_at, activated_at, expires_at, installation_id, payload_json,
        signature, status, last_verified_at, created_at)
      VALUES ('lic-v1-legacy', 'TDB1.abcdefgh…uvwxyz', 'standard', '0.1.x',
        1767225600000, 1767225600000, NULL, NULL, '{}', 'c2ln', 'active',
        NULL, 0)
    ''');
    final database = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(database, 8);

    final license = await database.select(database.licenses).getSingle();
    expect(license.id, 'lic-v1-legacy');
    expect(license.edition, 'standard');
    expect(license.productVersion, '0.1.x');
    expect(license.status, 'active');
    // Nouveaux champs v2 : valeurs par defaut, sans perte de la licence.
    expect(license.schemaVersion, 1);
    expect(license.product, 'TADBIRI');
    expect(license.country, 'MA');
    expect(license.licenseType, 'permanent');
    expect(license.maxDevices, 1);
    expect(license.purchasedAt, isNull);
    expect(license.updatesUntil, isNull);
    expect(license.keyId, isNull);
    await database.close();
  });
}
