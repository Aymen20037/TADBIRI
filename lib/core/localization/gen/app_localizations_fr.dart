// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'TADBIRI';

  @override
  String get appTagline => 'Gestion commerciale';

  @override
  String get navDashboard => 'Accueil';

  @override
  String get navSales => 'Ventes';

  @override
  String get navProducts => 'Produits';

  @override
  String get navInventory => 'Stock';

  @override
  String get navMore => 'Plus';

  @override
  String get moreTitle => 'Plus';

  @override
  String get morePurchases => 'Achats';

  @override
  String get moreCustomers => 'Clients';

  @override
  String get moreSuppliers => 'Fournisseurs';

  @override
  String get moreExpenses => 'Dépenses';

  @override
  String get moreCash => 'Caisse';

  @override
  String get moreInvoices => 'Factures';

  @override
  String get moreReports => 'Rapports';

  @override
  String get moreSettings => 'Paramètres';

  @override
  String get moreBackup => 'Sauvegarde';

  @override
  String get moreUsers => 'Utilisateurs';

  @override
  String phaseChip(int phase) {
    return 'Phase $phase';
  }

  @override
  String modulePlanned(int phase) {
    return 'Module prévu en phase $phase';
  }

  @override
  String get emptyDashboardTitle => 'Aucune vente enregistrée';

  @override
  String get emptyDashboardBody =>
      'Le tableau de bord affichera votre chiffre d\'affaires, vos bénéfices et vos créances dès la première vente validée. Aucun chiffre n\'est inventé.';

  @override
  String get emptySalesTitle => 'Aucune vente';

  @override
  String get emptySalesBody =>
      'Le point de vente sera disponible à la phase 4. Les ventes enregistrées apparaîtront ici.';

  @override
  String get emptyProductsTitle => 'Aucun produit';

  @override
  String get emptyProductsBody =>
      'Le catalogue (produits, variantes, prix multiples, codes-barres) sera disponible à la phase 3.';

  @override
  String get emptyInventoryTitle => 'Aucun mouvement de stock';

  @override
  String get emptyInventoryBody =>
      'Les entrées, sorties et ajustements de stock seront disponibles à la phase 3, avec un historique complet.';

  @override
  String get emptyMoreBody =>
      'Les modules ci-dessous seront activés au fur et à mesure. Aucun bouton inactif n\'est présenté comme fonctionnel.';

  @override
  String get language => 'Langue';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get settings => 'Paramètres';

  @override
  String get settingsLanguageSubtitle =>
      'Langue de l\'interface et sens d\'affichage';

  @override
  String get version => 'Version';

  @override
  String get retry => 'Réessayer';

  @override
  String get loading => 'Chargement…';

  @override
  String get errorTitle => 'Une erreur est survenue';

  @override
  String get startupErrorBody =>
      'L\'application n\'a pas pu démarrer correctement.';

  @override
  String get databaseErrorBody =>
      'La base de données locale n\'a pas pu être ouverte.';

  @override
  String get lockedFeature => 'Non disponible';
}
