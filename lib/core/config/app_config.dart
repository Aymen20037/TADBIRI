/// Identite de l'application, en un seul endroit.
///
/// La version doit rester alignee avec `version:` dans `pubspec.yaml`.
/// (Un controle automatique sera ajoute avec la CI en phase 6.)
abstract final class AppConfig {
  static const String productName = 'TADBIRI';
  static const String productNameArabic = 'تدبيري';
  static const String appVersion = '0.1.0';
  static const String androidApplicationId = 'ma.tadbiri.app';
  static const String iosBundleId = 'ma.tadbiri.app';

  /// Fonctionnalites verrouillees tant qu'aucune licence valide n'est active.
  static const bool requiresLicense = true;
}
