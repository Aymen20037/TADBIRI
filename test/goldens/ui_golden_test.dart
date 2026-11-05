import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/localization/locale_controller.dart';
import 'package:tadbiri/core/theme/app_theme.dart';
import 'package:tadbiri/features/dashboard/presentation/dashboard_screen.dart';
import 'package:tadbiri/features/more/presentation/more_screen.dart';

/// Captures de reference de l'interface (rendu reel, polices embarquées).
///
/// Elles servent a deux choses :
/// 1. produire des images verifiables sans telephone ni emulateur ;
/// 2. detecter une regression visuelle (debordement, mauvais RTL, police
///    absente) sans ouvrir l'application.
///
/// Mise a jour volontaire : `flutter test --update-goldens test/goldens`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
  });

  Widget harness(Locale locale, Widget child) {
    return ProviderScope(
      overrides: [
        initialLocaleProvider.overrideWithValue(locale),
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

  Future<void> pumpScreen(
    WidgetTester tester,
    Locale locale,
    Widget child,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(harness(locale, child));
    await tester.pumpAndSettle();
  }

  testWidgets('tableau de bord - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const DashboardScreen());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('dashboard_fr.png'),
    );
  });

  testWidgets('tableau de bord - arabe (RTL)', (tester) async {
    await pumpScreen(tester, const Locale('ar'), const DashboardScreen());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('dashboard_ar.png'),
    );
  });

  testWidgets('menu Plus - francais', (tester) async {
    await pumpScreen(tester, const Locale('fr'), const MoreScreen());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('more_fr.png'),
    );
  });

  testWidgets('menu Plus - arabe (RTL)', (tester) async {
    await pumpScreen(tester, const Locale('ar'), const MoreScreen());
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('more_ar.png'),
    );
  });
}

/// Charge les vraies polices : sans cela, `flutter test` rend des rectangles
/// a la place du texte et les captures n'ont aucune valeur.
Future<void> _loadFonts() async {
  // Icones Material : indispensables pour que les captures montrent les icones
  // reelles et non des carres "tofu".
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
