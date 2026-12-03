import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/app.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/localization/locale_controller.dart';
import 'package:tadbiri/features/finance/presentation/reports_screen.dart';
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

  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('les filtres des rapports ne debordent pas sur mobile', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          locale: Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ReportsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rapports financiers'), findsOneWidget);
    expect(find.text('Toutes les catégories'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la navigation reelle Plus vers Caisse reste stable', (
    tester,
  ) async {
    usePhoneViewport(tester);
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
    await tester.tap(find.text('Plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caisse'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();

    expect(find.text('Historique des sessions'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Ouvrir la caisse'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '100');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();

    expect(find.textContaining('C-'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
