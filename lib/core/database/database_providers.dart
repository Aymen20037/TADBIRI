import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/daos/app_settings_dao.dart';

/// Base de donnees ouverte au demarrage (voir `bootstrap.dart`).
///
/// Le provider ne cree **pas** de base lui-meme : il est surcharge par
/// l'instance ouverte et deja verifiee au demarrage. Cela evite une base
/// "par surprise" creee par un widget affiche trop tot.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError(
    'appDatabaseProvider doit etre surcharge dans bootstrap.dart',
  ),
);

final Provider<AppSettingsDao> appSettingsDaoProvider =
    Provider<AppSettingsDao>((ref) {
  return AppSettingsDao(ref.watch(appDatabaseProvider));
});
