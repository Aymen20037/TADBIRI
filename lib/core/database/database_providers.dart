import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/daos/app_settings_dao.dart';
import '../database/daos/audit_dao.dart';
import '../database/daos/licenses_dao.dart';
import '../database/daos/users_dao.dart';
import '../security/auth_service.dart';
import '../security/installation.dart';
import '../security/pin_hasher.dart';
import '../security/user_administration_service.dart';
import '../../features/licensing/data/license_service.dart';
import '../../features/startup/application/app_session.dart';
import '../../shared/services/backup_service.dart';

// --- Base de donnees -------------------------------------------------------

/// Base de donnees ouverte au demarrage (voir `bootstrap.dart`).
///
/// Le provider ne cree **pas** de base lui-meme : il est surcharge par
/// l'instance ouverte et deja verifiee au demarrage.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError(
    'appDatabaseProvider doit etre surcharge dans bootstrap.dart',
  ),
);

final Provider<String> databaseFilePathProvider = Provider<String>(
  (ref) => throw UnimplementedError(
    'databaseFilePathProvider doit être surchargé dans bootstrap.dart',
  ),
);

final Provider<AppSettingsDao> appSettingsDaoProvider =
    Provider<AppSettingsDao>((ref) {
      return AppSettingsDao(ref.watch(appDatabaseProvider));
    });

final Provider<UsersDao> usersDaoProvider = Provider<UsersDao>((ref) {
  return UsersDao(ref.watch(appDatabaseProvider));
});

/// Symbole monetaire courant, surcharge au demarrage depuis les parametres du
/// commerce (`MAD` -> `DH` par defaut). Evite de dupliquer la devise en dur
/// dans chaque ecran.
final Provider<String> currencySymbolProvider = Provider<String>((ref) => 'DH');

final Provider<LicensesDao> licensesDaoProvider = Provider<LicensesDao>((ref) {
  return LicensesDao(ref.watch(appDatabaseProvider));
});

final Provider<AuditDao> auditDaoProvider = Provider<AuditDao>((ref) {
  return AuditDao(ref.watch(appDatabaseProvider));
});

// --- Services de securite / licence ---------------------------------------

final Provider<InstallationService> installationServiceProvider =
    Provider<InstallationService>((ref) {
      return InstallationService(ref.watch(appSettingsDaoProvider));
    });

final Provider<LicenseService> licenseServiceProvider =
    Provider<LicenseService>((ref) {
      return LicenseService(
        licensesDao: ref.watch(licensesDaoProvider),
        auditDao: ref.watch(auditDaoProvider),
        installation: ref.watch(installationServiceProvider),
      );
    });

final Provider<AuthService> authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    usersDao: ref.watch(usersDaoProvider),
    auditDao: ref.watch(auditDaoProvider),
    hasher: const PinHasher(),
  );
});

final Provider<UserAdministrationService> userAdministrationServiceProvider =
    Provider<UserAdministrationService>((ref) {
      return UserAdministrationService(
        usersDao: ref.watch(usersDaoProvider),
        auditDao: ref.watch(auditDaoProvider),
      );
    });

final Provider<BackupService> backupServiceProvider = Provider<BackupService>((
  ref,
) {
  return BackupService(
    database: ref.watch(appDatabaseProvider),
    auditDao: ref.watch(auditDaoProvider),
    databasePath: ref.watch(databaseFilePathProvider),
    installationId: ref.watch(appSessionProvider).installationId ?? 'unknown',
  );
});
