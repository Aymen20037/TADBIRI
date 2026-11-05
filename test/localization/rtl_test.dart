import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';

/// Verifie que la localisation fonctionne reellement, y compris le sens de
/// lecture : c'est la base du support arabe, pas un simple remplacement de mots.
void main() {
  Widget wrap(Locale locale, Widget child) {
    return MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Directionality(
          textDirection: Directionality.of(context),
          child: child,
        ),
      ),
    );
  }

  testWidgets('le francais est affiche en LTR', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Locale('fr'),
        Builder(
          builder: (context) => Text(AppLocalizations.of(context).navSales),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ventes'), findsOneWidget);
    final element = tester.element(find.text('Ventes'));
    expect(Directionality.of(element), TextDirection.ltr);
  });

  testWidgets('l arabe est affiche en RTL avec la bonne traduction', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const Locale('ar'),
        Builder(
          builder: (context) => Text(AppLocalizations.of(context).navSales),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('المبيعات'), findsOneWidget);
    final element = tester.element(find.text('المبيعات'));
    expect(Directionality.of(element), TextDirection.rtl);
  });

  test('les deux locales sont declarees supportees', () {
    final codes = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();
    expect(codes, containsAll(<String>['fr', 'ar']));
  });
}
