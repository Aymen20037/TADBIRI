import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database_providers.dart';

/// Cle de persistance de la langue (table `app_kv`).
const String appLocaleKey = 'app.locale';

/// Langue chargee depuis la base **avant** `runApp` (surchargee au demarrage).
final Provider<Locale> initialLocaleProvider = Provider<Locale>(
  (ref) => const Locale('fr'),
);

/// Langue courante de l'interface.
///
/// Changer de langue ne touche pas aux donnees : seuls les libelles changent.
/// La base stocke des entiers et des dates UTC, jamais du texte traduit.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => ref.watch(initialLocaleProvider);

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode == state.languageCode) {
      return;
    }
    state = locale;
    await ref
        .read(appSettingsDaoProvider)
        .write(appLocaleKey, locale.languageCode);
  }
}

final NotifierProvider<LocaleController, Locale> localeControllerProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);
