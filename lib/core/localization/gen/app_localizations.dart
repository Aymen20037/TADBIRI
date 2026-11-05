import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'TADBIRI'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In fr, this message translates to:
  /// **'Gestion commerciale'**
  String get appTagline;

  /// No description provided for @navDashboard.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navDashboard;

  /// No description provided for @navSales.
  ///
  /// In fr, this message translates to:
  /// **'Ventes'**
  String get navSales;

  /// No description provided for @navProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get navProducts;

  /// No description provided for @navInventory.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get navInventory;

  /// No description provided for @navMore.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get navMore;

  /// No description provided for @moreTitle.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get moreTitle;

  /// No description provided for @morePurchases.
  ///
  /// In fr, this message translates to:
  /// **'Achats'**
  String get morePurchases;

  /// No description provided for @moreCustomers.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get moreCustomers;

  /// No description provided for @moreSuppliers.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseurs'**
  String get moreSuppliers;

  /// No description provided for @moreExpenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get moreExpenses;

  /// No description provided for @moreCash.
  ///
  /// In fr, this message translates to:
  /// **'Caisse'**
  String get moreCash;

  /// No description provided for @moreInvoices.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get moreInvoices;

  /// No description provided for @moreReports.
  ///
  /// In fr, this message translates to:
  /// **'Rapports'**
  String get moreReports;

  /// No description provided for @moreSettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get moreSettings;

  /// No description provided for @moreBackup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde'**
  String get moreBackup;

  /// No description provided for @moreUsers.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get moreUsers;

  /// No description provided for @phaseChip.
  ///
  /// In fr, this message translates to:
  /// **'Phase {phase}'**
  String phaseChip(int phase);

  /// No description provided for @modulePlanned.
  ///
  /// In fr, this message translates to:
  /// **'Module prévu en phase {phase}'**
  String modulePlanned(int phase);

  /// No description provided for @emptyDashboardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente enregistrée'**
  String get emptyDashboardTitle;

  /// No description provided for @emptyDashboardBody.
  ///
  /// In fr, this message translates to:
  /// **'Le tableau de bord affichera votre chiffre d\'affaires, vos bénéfices et vos créances dès la première vente validée. Aucun chiffre n\'est inventé.'**
  String get emptyDashboardBody;

  /// No description provided for @emptySalesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente'**
  String get emptySalesTitle;

  /// No description provided for @emptySalesBody.
  ///
  /// In fr, this message translates to:
  /// **'Le point de vente sera disponible à la phase 4. Les ventes enregistrées apparaîtront ici.'**
  String get emptySalesBody;

  /// No description provided for @emptyProductsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit'**
  String get emptyProductsTitle;

  /// No description provided for @emptyProductsBody.
  ///
  /// In fr, this message translates to:
  /// **'Le catalogue (produits, variantes, prix multiples, codes-barres) sera disponible à la phase 3.'**
  String get emptyProductsBody;

  /// No description provided for @emptyInventoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement de stock'**
  String get emptyInventoryTitle;

  /// No description provided for @emptyInventoryBody.
  ///
  /// In fr, this message translates to:
  /// **'Les entrées, sorties et ajustements de stock seront disponibles à la phase 3, avec un historique complet.'**
  String get emptyInventoryBody;

  /// No description provided for @emptyMoreBody.
  ///
  /// In fr, this message translates to:
  /// **'Les modules ci-dessous seront activés au fur et à mesure. Aucun bouton inactif n\'est présenté comme fonctionnel.'**
  String get emptyMoreBody;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @languageFrench.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageArabic.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @settings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settings;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Langue de l\'interface et sens d\'affichage'**
  String get settingsLanguageSubtitle;

  /// No description provided for @version.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get loading;

  /// No description provided for @errorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue'**
  String get errorTitle;

  /// No description provided for @startupErrorBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'application n\'a pas pu démarrer correctement.'**
  String get startupErrorBody;

  /// No description provided for @databaseErrorBody.
  ///
  /// In fr, this message translates to:
  /// **'La base de données locale n\'a pas pu être ouverte.'**
  String get databaseErrorBody;

  /// No description provided for @lockedFeature.
  ///
  /// In fr, this message translates to:
  /// **'Non disponible'**
  String get lockedFeature;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
