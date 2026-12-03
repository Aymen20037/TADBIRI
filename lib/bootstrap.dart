import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/database/daos/app_settings_dao.dart';
import 'core/database/daos/audit_dao.dart';
import 'core/database/daos/licenses_dao.dart';
import 'core/database/daos/users_dao.dart';
import 'core/database/database_providers.dart';
import 'core/localization/gen/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/security/installation.dart';
import 'core/theme/app_theme.dart';
import 'features/licensing/data/license_service.dart';
import 'features/startup/application/app_session.dart';
import 'features/startup/presentation/onboarding_screen.dart'
    show onboardingCompletedKey;

/// Demarrage : ouvre et verifie la base, puis determine l'etat de session
/// (configuration, licence, verrouillage) **avant** d'afficher l'interface.
///
/// Si la base ne s'ouvre pas, on affiche un ecran d'erreur explicite plutot
/// qu'une application qui semble fonctionner avec des donnees vides.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.defaults();
  try {
    // Ouvre reellement la connexion et execute une requete de controle.
    await database.customSelect('SELECT 1').get();

    final settingsDao = AppSettingsDao(database);
    final settings = await settingsDao.ensureShopSettings();
    final installation = InstallationService(settingsDao);
    final licenseService = LicenseService(
      licensesDao: LicensesDao(database),
      auditDao: AuditDao(database),
      installation: installation,
    );
    final usersDao = UsersDao(database);

    final storedLocale = await settingsDao.read(appLocaleKey);
    final locale = Locale(storedLocale == 'ar' ? 'ar' : 'fr');
    final onboardingCompleted =
        await settingsDao.read(onboardingCompletedKey) == 'true';
    final license = await licenseService.load();
    final admin = await usersDao.findActiveAdmin();
    final installationId = await installation.resolve();
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final databasePath = p.join(documentsDirectory.path, 'tadbiri.sqlite');

    final session = AppSessionState(
      onboardingCompleted: onboardingCompleted,
      license: license,
      hasAdminPin: admin != null,
      // Au demarrage a froid, une application protegee par PIN est verrouillee.
      locked: admin != null,
      adminUserId: admin?.id,
      installationId: installationId,
    );

    runApp(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          databaseFilePathProvider.overrideWithValue(databasePath),
          initialLocaleProvider.overrideWithValue(locale),
          initialSessionProvider.overrideWithValue(session),
          currencySymbolProvider.overrideWithValue(settings.currencySymbol),
        ],
        child: const TadbiriApp(),
      ),
    );
  } catch (error, stackTrace) {
    // Journalisation locale minimale : l'utilisateur voit un message clair,
    // le developpeur retrouve la cause dans les logs.
    debugPrint('TADBIRI startup failure: $error\n$stackTrace');
    runApp(StartupErrorApp(error: error));
  }
}

/// Ecran affiche uniquement si le demarrage echoue.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(const Locale('fr')),
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.errorTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.databaseErrorBody,
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
