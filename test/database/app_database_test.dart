import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/app_settings_dao.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    // Force l'ouverture (onCreate + seed) avant les assertions.
    await database.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await database.close();
  });

  test('le schema courant cree les donnees de reference', () async {
    final units = await database.select(database.units).get();
    expect(units.length, 7);
    expect(
      units.any((u) => u.code == 'kg' && u.allowsDecimals),
      isTrue,
      reason: 'le kilogramme doit autoriser les quantites decimales',
    );

    final taxes = await database.select(database.taxRates).get();
    expect(taxes.any((t) => t.rateBp == 2000 && t.isDefault), isTrue);

    final methods = await database.select(database.paymentMethods).get();
    expect(methods.any((m) => m.isCashDrawer), isTrue);

    final expenses = await database.select(database.expenseCategories).get();
    expect(expenses.length, greaterThanOrEqualTo(8));
  });

  test('la configuration du commerce est creee une seule fois', () async {
    final dao = AppSettingsDao(database);
    final first = await dao.ensureShopSettings();
    final second = await dao.ensureShopSettings();

    expect(first.id, second.id);
    expect(second.currencyCode, 'MAD');
    expect(second.locale, 'fr');
    final rows = await database.select(database.shopSettings).get();
    expect(rows.length, 1);
  });

  test('les cles etrangeres sont verifiees', () async {
    await expectLater(
      database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'p_invalid',
              name: 'Produit invalide',
              unitId: 'unit_inexistante',
            ),
          ),
      throwsA(anything),
      reason: 'un produit ne peut pas pointer vers une unite inexistante',
    );
  });

  test(
    'un produit valide peut etre cree avec sa variante par defaut',
    () async {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'p_1',
              name: 'Huile 5L',
              unitId: 'unit_l',
              priceRetailCentimes: const Value(6500),
            ),
          );
      await database
          .into(database.productVariants)
          .insert(
            ProductVariantsCompanion.insert(
              id: 'v_1',
              productId: 'p_1',
              isDefault: const Value(true),
            ),
          );

      final product = await (database.select(
        database.products,
      )..where((t) => t.id.equals('p_1'))).getSingle();
      expect(product.priceRetailCentimes, 6500);

      final variant = await (database.select(
        database.productVariants,
      )..where((t) => t.productId.equals('p_1'))).getSingle();
      expect(variant.isDefault, isTrue);
      expect(variant.stockMilli, 0);
    },
  );

  test('le code-barres est unique quand il est renseigne', () async {
    Future<void> insertProduct(String id) => database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            name: 'Produit $id',
            unitId: 'unit_piece',
            barcode: const Value('6111234567890'),
          ),
        );

    await insertProduct('p_a');
    await expectLater(insertProduct('p_b'), throwsA(anything));
  });

  test(
    'la suppression d\'un produit supprime ses variantes (cascade)',
    () async {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'p_cascade',
              name: 'Produit cascade',
              unitId: 'unit_piece',
            ),
          );
      await database
          .into(database.productVariants)
          .insert(
            ProductVariantsCompanion.insert(
              id: 'v_cascade',
              productId: 'p_cascade',
              isDefault: const Value(true),
            ),
          );

      await (database.delete(
        database.products,
      )..where((t) => t.id.equals('p_cascade'))).go();

      final variants = await database.select(database.productVariants).get();
      expect(variants, isEmpty);
    },
  );

  test('app_kv persiste et met a jour une valeur', () async {
    final dao = AppSettingsDao(database);
    expect(await dao.read('app.locale') == null, isTrue);
    await dao.write('app.locale', 'ar');
    expect(await dao.read('app.locale'), 'ar');

    await dao.write('app.locale', 'fr');
    expect(await dao.read('app.locale'), 'fr');
    final rows = await database.select(database.appKv).get();
    expect(rows.length, 1, reason: 'une cle = une ligne');
  });

  test('une base neuve cree les index et le garde-fou des ventes', () async {
    final objects = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type IN ('index', 'trigger')",
        )
        .get();
    final names = objects.map((row) => row.read<String>('name')).toSet();

    expect(names, contains('idx_sales_status'));
    expect(names, contains('idx_purchases_supplier'));
    expect(names, contains('idx_payments_supplier'));
    expect(names, contains('trg_sales_immutable_totals'));
  });

  test('une vente validee refuse la modification de ses totaux', () async {
    await database
        .into(database.sales)
        .insert(
          SalesCompanion.insert(
            id: 'sale_immutable',
            number: 'V-2026-000001',
            subtotalCentimes: const Value(1000),
            totalCentimes: const Value(1000),
            dueCentimes: const Value(1000),
            soldAt: 1,
            businessDate: 20261113,
          ),
        );

    await expectLater(
      database.customStatement(
        'UPDATE sales SET subtotal_centimes = 999 '
        "WHERE id = 'sale_immutable'",
      ),
      throwsA(anything),
    );
  });

  test(
    'les paiements exigent un mode existant et un montant positif',
    () async {
      PaymentsCompanion payment({
        required String id,
        required String methodId,
        required int amountCentimes,
      }) => PaymentsCompanion.insert(
        id: id,
        number: 'P-$id',
        direction: 'in',
        methodId: methodId,
        amountCentimes: amountCentimes,
        occurredAt: 1,
        businessDate: 20261113,
      );

      await expectLater(
        database
            .into(database.payments)
            .insert(
              payment(
                id: 'invalid_method',
                methodId: 'missing',
                amountCentimes: 100,
              ),
            ),
        throwsA(anything),
      );
      await expectLater(
        database
            .into(database.payments)
            .insert(
              payment(
                id: 'invalid_amount',
                methodId: 'pm_cash',
                amountCentimes: 0,
              ),
            ),
        throwsA(anything),
      );
    },
  );
}
