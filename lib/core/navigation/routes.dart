/// Chemins de navigation centralises.
///
/// Aucun chemin "en dur" ailleurs dans le code : une faute de frappe dans une
/// chaine de navigation est invisible a la compilation, une constante non.
abstract final class Routes {
  static const String dashboard = '/dashboard';
  static const String sales = '/sales';
  static const String products = '/products';
  static const String inventory = '/inventory';
  static const String more = '/more';

  // Ecrans hors barre de navigation.
  static const String languageSettings = '/settings/language';
}
