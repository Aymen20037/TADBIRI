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
  static const String pos = '/sales/new';
  static const String products = '/products';
  static const String inventory = '/inventory';
  static const String inventorySession = '/inventory/session';
  static const String more = '/more';
  static const String purchases = '/purchases';
  static const String customers = '/customers';
  static const String suppliers = '/suppliers';
  static const String cash = '/cash';
  static const String expenses = '/expenses';
  static const String reports = '/reports';
  static const String documents = '/documents';
  static const String users = '/security/users';
  static const String audit = '/security/audit';
  static const String backup = '/security/backup';

  // Parametres.
  static const String settings = '/settings';
  static const String languageSettings = '/settings/language';
  static const String shopSettings = '/settings/shop';
  static const String securitySettings = '/settings/security';
  static const String licenseSettings = '/settings/license';
  static const String aboutSettings = '/settings/about';
}
