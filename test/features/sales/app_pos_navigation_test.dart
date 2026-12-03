import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/app.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/locale_controller.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';
import 'package:tadbiri/features/startup/application/app_session.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
  });

  tearDown(() => database.close());

  Future<void> pumpProductionApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialLocaleProvider.overrideWithValue(const Locale('fr')),
          initialSessionProvider.overrideWithValue(
            const AppSessionState(
              onboardingCompleted: true,
              license: LicenseState(status: LicenseStateStatus.active),
              hasAdminPin: false,
              locked: false,
            ),
          ),
        ],
        child: const TadbiriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPos(WidgetTester tester) async {
    await tester.tap(find.text('Ventes'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle vente'), findsOneWidget);
    await tester.tap(find.text('Nouvelle vente'));
    await tester.pumpAndSettle();
    expect(find.text('Point de vente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets('le routeur de production affiche le POS avec une base vide', (
    tester,
  ) async {
    await pumpProductionApp(tester);
    await openPos(tester);

    expect(
      find.text('Le panier est vide. Ajoutez un produit pour commencer.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun produit disponible'), findsOneWidget);
  });

  testWidgets(
    'le routeur de production charge un produit et revient aux ventes',
    (tester) async {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'product_route',
              name: 'Produit navigation',
              unitId: 'unit_piece',
              priceRetailCentimes: const Value(2500),
            ),
          );
      await database
          .into(database.productVariants)
          .insert(
            ProductVariantsCompanion.insert(
              id: 'variant_route',
              productId: 'product_route',
              stockMilli: const Value(5000),
              isDefault: const Value(true),
            ),
          );

      await pumpProductionApp(tester);
      await openPos(tester);
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      expect(find.text('Produit navigation'), findsOneWidget);
      expect(find.textContaining('25,00'), findsOneWidget);

      await tester.tap(find.text('Produit navigation'));
      await tester.pumpAndSettle();
      expect(find.text('Produit navigation'), findsOneWidget);
      expect(find.textContaining('25,00'), findsWidgets);

      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle vente'), findsOneWidget);
      expect(find.text('Ventes'), findsWidgets);
    },
  );
}
