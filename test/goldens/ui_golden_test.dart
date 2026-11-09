import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/localization/locale_controller.dart';
import 'package:tadbiri/core/theme/app_theme.dart';
import 'package:tadbiri/features/dashboard/presentation/dashboard_screen.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';
import 'package:tadbiri/features/more/presentation/more_screen.dart';
import 'package:tadbiri/features/products/presentation/products_screen.dart';
import 'package:tadbiri/features/startup/application/app_session.dart';
import 'package:tadbiri/features/startup/presentation/lock_screen.dart';
import 'package:tadbiri/features/startup/presentation/onboarding_screen.dart';

import '../helpers/test_database.dart';

/// Captures de reference de l'interface (rendu reel, polices embarquees).
///
/// Elles servent a deux choses :
/// 1. produire des images verifiables sans telephone ni emulateur ;
/// 2. detecter une regression visuelle (debordement, mauvais RTL, police
///    absente) sans ouvrir l'application.
///
/// Mise a jour volontaire : `flutter test --update-goldens test/goldens`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;

  setUpAll(() async {
    await _loadFonts();
    database = await _seedDatabase();
  });

  tearDownAll(() async {
    await database.close();
  });

  Widget harness(Locale locale, Widget child) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        initialLocaleProvider.overrideWithValue(locale),
        initialSessionProvider.overrideWithValue(
          const AppSessionState(
            onboardingCompleted: true,
            license: LicenseState(status: LicenseStateStatus.active),
            hasAdminPin: true,
            locked: false,
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light(locale),
        home: child,
      ),
    );
  }

  /// Prepare l'ecran et active les vraies ombres pour la duree du test.
  ///
  /// Flutter exige que les variables de debug soient restaurees **avant la fin
  /// du corps du test** : la restauration est donc faite par [capture] et non
  /// dans un `tearDown` (qui s'execute trop tard).
  Future<void> pumpScreen(
    WidgetTester tester,
    Locale locale,
    Widget child,
  ) async {
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(harness(locale, child));

    // Les images sont decodees en asynchrone reel : sans precache, la capture
    // montre un emplacement vide a la place du logo.
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/images/logo.png'),
        tester.element(find.byType(MaterialApp)),
      );
    });
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String file) async {
    try {
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
    } finally {
      debugDisableShadows = true;
    }
  }

  testWidgets('tableau de bord - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const DashboardScreen());
    await capture(tester, 'dashboard_fr.png');
  });

  testWidgets('tableau de bord - arabe (RTL)', (tester) async {
    await pumpScreen(tester, const Locale('ar'), const DashboardScreen());
    await capture(tester, 'dashboard_ar.png');
  });

  testWidgets('menu Plus - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const MoreScreen());
    await capture(tester, 'more_fr.png');
  });

  testWidgets('menu Plus - arabe (RTL)', (tester) async {
    await pumpScreen(tester, const Locale('ar'), const MoreScreen());
    await capture(tester, 'more_ar.png');
  });

  testWidgets('assistant de demarrage - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const OnboardingScreen());
    await capture(tester, 'onboarding_fr.png');
  });

  testWidgets('catalogue produits - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const ProductsScreen());
    await capture(tester, 'products_fr.png');
  });

  testWidgets('catalogue produits - arabe (RTL)', (tester) async {
    await pumpScreen(tester, const Locale('ar'), const ProductsScreen());
    await capture(tester, 'products_ar.png');
  });

  testWidgets('ecran de verrouillage - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const LockScreen());
    await capture(tester, 'lock_fr.png');
  });
}

/// Jeu de donnees minimal mais realiste : des produits avec un cout moyen et du
/// stock, pour que le tableau de bord et le catalogue affichent des valeurs
/// calculees et non zero.
Future<AppDatabase> _seedDatabase() async {
  final db = createTestDatabase();
  await db.customSelect('SELECT 1').get();

  Future<void> addProduct({
    required String id,
    required String name,
    required String unitId,
    required int price,
    required int cost,
    required int stockMilli,
    int minStockMilli = 0,
    String? barcode,
  }) async {
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: id,
            name: name,
            unitId: unitId,
            priceRetailCentimes: Value(price),
            costAvgCentimes: Value(cost),
            minStockMilli: Value(minStockMilli),
            barcode: Value(barcode),
          ),
        );
    await db
        .into(db.productVariants)
        .insert(
          ProductVariantsCompanion.insert(
            id: 'variant_$id',
            productId: id,
            stockMilli: Value(stockMilli),
            isDefault: const Value(true),
          ),
        );
  }

  await addProduct(
    id: 'p_huile',
    name: 'Huile 5L',
    unitId: 'unit_l',
    price: 7500,
    cost: 5800,
    stockMilli: 24000,
    minStockMilli: 6000,
    barcode: '6110000000017',
  );
  await addProduct(
    id: 'p_sucre',
    name: 'Sucre 1kg',
    unitId: 'unit_kg',
    price: 1200,
    cost: 900,
    stockMilli: 15000,
    minStockMilli: 5000,
  );
  await addProduct(
    id: 'p_farine',
    name: 'Farine 1kg',
    unitId: 'unit_kg',
    price: 900,
    cost: 650,
    stockMilli: 2000,
    minStockMilli: 5000,
  );
  await addProduct(
    id: 'p_the',
    name: 'Thé vert 200g',
    unitId: 'unit_pack',
    price: 3500,
    cost: 2600,
    stockMilli: 0,
  );

  return db;
}

/// Charge les vraies polices : sans cela, `flutter test` rend des rectangles
/// a la place du texte et les captures n'ont aucune valeur.
Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons');
  icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();

  final inter = FontLoader('Inter');
  for (final file in [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]) {
    inter.addFont(rootBundle.load(file));
  }
  await inter.load();

  final arabic = FontLoader('NotoSansArabic');
  for (final file in [
    'assets/fonts/NotoSansArabic-Regular.ttf',
    'assets/fonts/NotoSansArabic-Medium.ttf',
    'assets/fonts/NotoSansArabic-SemiBold.ttf',
    'assets/fonts/NotoSansArabic-Bold.ttf',
  ]) {
    arabic.addFont(rootBundle.load(file));
  }
  await arabic.load();
}
