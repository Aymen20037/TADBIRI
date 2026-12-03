import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/navigation/routes.dart';
import 'package:tadbiri/features/sales/presentation/pos_screen.dart';
import 'package:tadbiri/features/sales/presentation/sales_screen.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: 'product_oil',
            name: 'Huile test',
            unitId: 'unit_l',
            barcode: const Value('6110000000012'),
            priceRetailCentimes: const Value(1500),
            costAvgCentimes: const Value(1000),
          ),
        );
    await database
        .into(database.productVariants)
        .insert(
          ProductVariantsCompanion.insert(
            id: 'variant_oil',
            productId: 'product_oil',
            stockMilli: const Value(10000),
            isDefault: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('valide une vente comptant depuis le POS', (tester) async {
    final router = GoRouter(
      initialLocation: '/pos',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('termine')),
        ),
        GoRoute(path: '/pos', builder: (context, state) => const PosScreen()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: MaterialApp.router(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Huile test'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Régler le total').last);
    await tester.tap(find.text('Valider la vente').last);
    await tester.pumpAndSettle();

    final sales = await database.select(database.sales).get();
    expect(sales, hasLength(1));
    expect(sales.single.totalCentimes, 1500);
    expect(sales.single.paidCentimes, 1500);

    final variant = await (database.select(
      database.productVariants,
    )..where((table) => table.id.equals('variant_oil'))).getSingle();
    expect(variant.stockMilli, 9000);
  });

  testWidgets('ouvre la vraie route Nouvelle vente depuis les ventes', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: Routes.sales,
      routes: [
        GoRoute(
          path: Routes.sales,
          builder: (context, state) => const SalesScreen(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (context, state) => const PosScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: MaterialApp.router(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle vente'), findsOneWidget);
    await tester.tap(find.text('Nouvelle vente'));
    await tester.pumpAndSettle();

    expect(find.byType(PosScreen), findsOneWidget);
    expect(find.text('Point de vente'), findsOneWidget);
    expect(
      find.text('Le panier est vide. Ajoutez un produit pour commencer.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('recherche par code-barres puis retire la ligne du panier', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: Routes.pos,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        GoRoute(path: Routes.pos, builder: (_, _) => const PosScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: MaterialApp.router(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '6110000000012');
    await tester.pumpAndSettle();
    expect(find.text('Huile test'), findsOneWidget);
    await tester.tap(find.text('Huile test'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Huile test'), findsOneWidget);

    await tester.tap(find.byTooltip('Retirer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Le panier est vide. Ajoutez un produit pour commencer.'),
      findsOneWidget,
    );
  });
}
