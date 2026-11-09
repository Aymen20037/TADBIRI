/// Chemins de navigation centralises.
///
/// Aucun chemin "en dur" ailleurs dans le code : une faute de frappe dans une
/// chaine de navigation est invisible a la compilation, une constante non.
abstract final class Routes {
  // Parcours de demarrage (hors coquille de navigation).
  static const String onboarding = '/onboarding';
  static const String activation = '/activation';
  static const String lock = '/lock';

  // Onglets principaux.
  static const String dashboard = '/dashboard';
  static const String sales = '/sales';
  static const String products = '/products';
  static const String inventory = '/inventory';
  static const String inventorySession = '/inventory/session';
  static const String more = '/more';

  // Parametres.
  static const String settings = '/settings';
  static const String languageSettings = '/settings/language';
  static const String shopSettings = '/settings/shop';
  static const String securitySettings = '/settings/security';
  static const String licenseSettings = '/settings/license';
  static const String aboutSettings = '/settings/about';
}
