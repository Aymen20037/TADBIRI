import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/features/sales/presentation/sales_screen.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('affiche les ventes reelles de la base', (tester) async {
    await database
        .into(database.customers)
        .insert(
          CustomersCompanion.insert(id: 'customer_1', name: 'Client Atlas'),
        );
    await database
        .into(database.sales)
        .insert(
          SalesCompanion.insert(
            id: 'sale_1',
            number: 'V-2026-000001',
            customerId: const Value('customer_1'),
            subtotalCentimes: const Value(3000),
            totalCentimes: const Value(3000),
            paidCentimes: const Value(2000),
            dueCentimes: const Value(1000),
            soldAt: DateTime(2026, 11, 13, 10, 30).millisecondsSinceEpoch,
            businessDate: 20261113,
          ),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          locale: Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: SalesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('V-2026-000001'), findsOneWidget);
    expect(find.text('Client Atlas'), findsOneWidget);
    expect(find.text('À crédit'), findsOneWidget);
    expect(find.textContaining('10,00'), findsOneWidget);

    await tester.tap(find.text('Encaisser'));
    await tester.pumpAndSettle();
    expect(find.text('Mode de paiement'), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    var stored = await (database.select(
      database.sales,
    )..where((table) => table.id.equals('sale_1'))).getSingle();
    expect(stored.paidCentimes, 3000);
    expect(stored.dueCentimes, 0);

    await tester.tap(find.text('Annuler la vente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Erreur de saisie');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    stored = await (database.select(
      database.sales,
    )..where((table) => table.id.equals('sale_1'))).getSingle();
    expect(stored.status, 'cancelled');
    expect(stored.cancelReason, 'Erreur de saisie');
  });
}
