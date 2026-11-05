import 'package:uuid/uuid.dart';

import '../database/daos/app_settings_dao.dart';

/// Identifiant de l'installation, cree au premier lancement.
///
/// Il sert a lier une licence a cet appareil et a preparer une future
/// synchronisation. Ce n'est **pas** un identifiant materiel (IMEI, Android ID) :
/// aucune donnee personnelle n'est collectee.
class InstallationService {
  InstallationService(this._dao, {this.newId});

  final AppSettingsDao _dao;
  final String Function()? newId;

  static const String idKey = 'installation.id';
  static const String createdAtKey = 'installation.createdAt';

  /// Retourne l'identifiant existant ou en cree un nouveau (persiste).
  Future<String> resolve() async {
    final existing = await _dao.read(idKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final id = (newId ?? const Uuid().v7)();
    await _dao.write(idKey, id);
    await _dao.write(
      createdAtKey,
      DateTime.now().millisecondsSinceEpoch.toString(),
    );
    return id;
  }

  /// Identifiant existant, sans en creer (lecture seule).
  Future<String?> peek() => _dao.read(idKey);
}
