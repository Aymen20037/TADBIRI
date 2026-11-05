import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/reference_tables.dart';

part 'app_settings_dao.g.dart';

/// Acces aux reglages et aux paires cle/valeur.
///
/// Volontairement sans dependance Flutter : la conversion en `Locale` se fait
/// dans la couche presentation (`locale_controller.dart`).
@DriftAccessor(tables: [AppKv, ShopSettings])
class AppSettingsDao extends DatabaseAccessor<AppDatabase>
    with _$AppSettingsDaoMixin {
  AppSettingsDao(super.db);

  Future<String?> read(String key) async {
    final row = await (select(
      appKv,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Stream<String?> watch(String key) {
    return (select(appKv)..where((t) => t.key.equals(key)))
        .watchSingleOrNull()
        .map((row) => row?.value);
  }

  Future<void> write(String key, String value) async {
    await into(appKv).insertOnConflictUpdate(
      AppKvCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// Lit la ligne unique de configuration (la cree si elle n'existe pas).
  Future<ShopSetting> ensureShopSettings() async {
    final existing = await select(shopSettings).getSingleOrNull();
    if (existing != null) {
      return existing;
    }
    await into(shopSettings).insert(
      ShopSettingsCompanion.insert(
        id: const Value(1),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    return (select(shopSettings)).getSingle();
  }

  Future<void> updateShopSettings(ShopSettingsCompanion changes) async {
    await (update(shopSettings)..where((t) => t.id.equals(1))).write(changes);
  }
}
