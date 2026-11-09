import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/users_dao.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/localization/locale_controller.dart';
import 'package:tadbiri/core/security/auth_service.dart';
import 'package:tadbiri/core/security/pin_hasher.dart';
import 'package:tadbiri/core/theme/app_theme.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';
import 'package:tadbiri/features/startup/application/app_session.dart';
import 'package:tadbiri/features/startup/presentation/onboarding_screen.dart';

import '../../helpers/test_database.dart';

/// Parcours reel de premiere ouverture : langue -> commerce -> PIN.
///
/// Les etapes sont verifiees contre la **base de donnees**, pas contre des
/// variables d'interface : c'est ce qui prouve que la configuration est
/// reellement enregistree.
void main() {
  late AppDatabase database;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('l\'assistant enregistre le commerce puis cree le PIN', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialLocaleProvider.overrideWithValue(const Locale('fr')),
          initialSessionProvider.overrideWithValue(
            const AppSessionState(
              onboardingCompleted: false,
              license: LicenseState.none(),
              hasAdminPin: false,
              locked: false,
            ),
          ),
          // PBKDF2 a cout reduit : le test verifie le flux, pas la resistance
          // cryptographique (couverte par pin_hasher_test).
          authServiceProvider.overrideWith(
            (ref) => AuthService(
              usersDao: UsersDao(database),
              auditDao: AuditDao(database),
              hasher: const PinHasher(iterations: 1000),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light(const Locale('fr')),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // --- Etape 1 : langue ---
    expect(find.text('Bienvenue dans TADBIRI'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    // --- Etape 2 : commerce ---
    expect(find.text('Nom du commerce *'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Épicerie Test');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    // La saisie est deja persistee avant l'etape suivante.
    final settings = await database.select(database.shopSettings).getSingle();
    expect(settings.shopName, 'Épicerie Test');

    // --- Etape 3 : PIN (saisie puis confirmation) ---
    expect(find.text('Créez votre code PIN'), findsOneWidget);
    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(find.text('Confirmez le code PIN'), findsOneWidget);
    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    // --- Etape 4 : licence ---
    expect(find.text('Activation de la licence'), findsOneWidget);

    // Le compte administrateur existe avec un PIN derive, jamais en clair.
    final users = await database.select(database.users).get();
    expect(users.length, 1);
    expect(users.single.role, 'admin');
    expect(users.single.pinHash, isNot('1234'));
    expect(users.single.pinSalt, isNotEmpty);

    final logs = await database.select(database.auditLogs).get();
    expect(logs.any((log) => log.action == 'auth.pin.created'), isTrue);
  });

  testWidgets('un PIN de confirmation different est refuse', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          initialLocaleProvider.overrideWithValue(const Locale('fr')),
          authServiceProvider.overrideWith(
            (ref) => AuthService(
              usersDao: UsersDao(database),
              auditDao: AuditDao(database),
              hasher: const PinHasher(iterations: 1000),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light(const Locale('fr')),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Boutique');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    for (final digit in ['1', '1', '1', '1']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    for (final digit in ['2', '2', '2', '2']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(find.text('Les deux codes ne correspondent pas'), findsOneWidget);
    expect(
      await database.select(database.users).get(),
      isEmpty,
      reason: 'aucun compte ne doit etre cree si les codes different',
    );
  });
}
