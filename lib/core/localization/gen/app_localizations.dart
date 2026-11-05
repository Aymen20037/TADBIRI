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

  /// No description provided for @commonContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get commonContinue;

  /// No description provided for @commonBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get commonBack;

  /// No description provided for @commonCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get commonSave;

  /// No description provided for @commonNext.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get commonNext;

  /// No description provided for @commonFinish.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get commonFinish;

  /// No description provided for @commonRequired.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire'**
  String get commonRequired;

  /// No description provided for @commonOptional.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get commonOptional;

  /// No description provided for @commonRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get commonRetry;

  /// No description provided for @commonClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get commonClose;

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

  /// No description provided for @dashboardCatalog.
  ///
  /// In fr, this message translates to:
  /// **'Catalogue'**
  String get dashboardCatalog;

  /// No description provided for @dashboardProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get dashboardProducts;

  /// No description provided for @dashboardStockValue.
  ///
  /// In fr, this message translates to:
  /// **'Valeur du stock'**
  String get dashboardStockValue;

  /// No description provided for @dashboardOutOfStock.
  ///
  /// In fr, this message translates to:
  /// **'En rupture'**
  String get dashboardOutOfStock;

  /// No description provided for @dashboardLowStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock faible'**
  String get dashboardLowStock;

  /// No description provided for @dashboardSalesPending.
  ///
  /// In fr, this message translates to:
  /// **'Les indicateurs de ventes, bénéfices et créances s\'activeront en phase 4, quand les ventes existeront réellement.'**
  String get dashboardSalesPending;

  /// No description provided for @dashboardNoProducts.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit enregistré pour le moment.'**
  String get dashboardNoProducts;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue dans TADBIRI'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In fr, this message translates to:
  /// **'Configurons votre commerce en quelques étapes. Tout reste sur votre téléphone : aucune connexion n\'est nécessaire.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingStepLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get onboardingStepLanguage;

  /// No description provided for @onboardingStepShop.
  ///
  /// In fr, this message translates to:
  /// **'Commerce'**
  String get onboardingStepShop;

  /// No description provided for @onboardingStepPin.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité'**
  String get onboardingStepPin;

  /// No description provided for @onboardingStepLicense.
  ///
  /// In fr, this message translates to:
  /// **'Licence'**
  String get onboardingStepLicense;

  /// No description provided for @onboardingShopName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du commerce'**
  String get onboardingShopName;

  /// No description provided for @onboardingPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get onboardingPhone;

  /// No description provided for @onboardingCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get onboardingCity;

  /// No description provided for @onboardingAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get onboardingAddress;

  /// No description provided for @onboardingIce.
  ///
  /// In fr, this message translates to:
  /// **'ICE'**
  String get onboardingIce;

  /// No description provided for @onboardingRc.
  ///
  /// In fr, this message translates to:
  /// **'Registre de commerce'**
  String get onboardingRc;

  /// No description provided for @onboardingIf.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant fiscal'**
  String get onboardingIf;

  /// No description provided for @onboardingPatente.
  ///
  /// In fr, this message translates to:
  /// **'Patente'**
  String get onboardingPatente;

  /// No description provided for @onboardingFiscalHint.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif — ces informations apparaîtront sur vos documents commerciaux.'**
  String get onboardingFiscalHint;

  /// No description provided for @onboardingPinTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre code PIN'**
  String get onboardingPinTitle;

  /// No description provided for @onboardingPinBody.
  ///
  /// In fr, this message translates to:
  /// **'Ce code protège l\'accès à votre commerce. 4 à 6 chiffres.'**
  String get onboardingPinBody;

  /// No description provided for @onboardingPinConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez le code PIN'**
  String get onboardingPinConfirm;

  /// No description provided for @onboardingPinMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les deux codes ne correspondent pas'**
  String get onboardingPinMismatch;

  /// No description provided for @onboardingPinLength.
  ///
  /// In fr, this message translates to:
  /// **'Le code doit contenir de 4 à 6 chiffres'**
  String get onboardingPinLength;

  /// No description provided for @onboardingShopSaved.
  ///
  /// In fr, this message translates to:
  /// **'Commerce enregistré'**
  String get onboardingShopSaved;

  /// No description provided for @pinEnterTitle.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre code PIN'**
  String get pinEnterTitle;

  /// No description provided for @pinWrong.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect'**
  String get pinWrong;

  /// No description provided for @pinAttemptsLeft.
  ///
  /// In fr, this message translates to:
  /// **'{count} essai(s) restant(s)'**
  String pinAttemptsLeft(int count);

  /// No description provided for @pinLockedFor.
  ///
  /// In fr, this message translates to:
  /// **'Trop d\'essais. Réessayez dans {seconds} s.'**
  String pinLockedFor(int seconds);

  /// No description provided for @pinUnlock.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller'**
  String get pinUnlock;

  /// No description provided for @lockSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Application verrouillée'**
  String get lockSubtitle;

  /// No description provided for @licenseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Activation de la licence'**
  String get licenseTitle;

  /// No description provided for @licenseBody.
  ///
  /// In fr, this message translates to:
  /// **'Collez la clé reçue lors de l\'achat. La vérification se fait sur votre téléphone, sans connexion Internet.'**
  String get licenseBody;

  /// No description provided for @licenseField.
  ///
  /// In fr, this message translates to:
  /// **'Clé de licence'**
  String get licenseField;

  /// No description provided for @licenseActivate.
  ///
  /// In fr, this message translates to:
  /// **'Activer'**
  String get licenseActivate;

  /// No description provided for @licenseInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Cette clé n\'est pas valide'**
  String get licenseInvalid;

  /// No description provided for @licenseExpired.
  ///
  /// In fr, this message translates to:
  /// **'Cette licence a expiré'**
  String get licenseExpired;

  /// No description provided for @licenseDeviceMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Cette licence est liée à un autre appareil'**
  String get licenseDeviceMismatch;

  /// No description provided for @licenseBadSignature.
  ///
  /// In fr, this message translates to:
  /// **'Signature de licence invalide'**
  String get licenseBadSignature;

  /// No description provided for @licenseUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Version de licence non prise en charge'**
  String get licenseUnsupported;

  /// No description provided for @licenseActive.
  ///
  /// In fr, this message translates to:
  /// **'Licence active'**
  String get licenseActive;

  /// No description provided for @licenseEdition.
  ///
  /// In fr, this message translates to:
  /// **'Édition'**
  String get licenseEdition;

  /// No description provided for @licenseProductVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version achetée'**
  String get licenseProductVersion;

  /// No description provided for @licenseExpires.
  ///
  /// In fr, this message translates to:
  /// **'Expire le'**
  String get licenseExpires;

  /// No description provided for @licensePerpetual.
  ///
  /// In fr, this message translates to:
  /// **'Licence perpétuelle'**
  String get licensePerpetual;

  /// No description provided for @licenseActivatedAt.
  ///
  /// In fr, this message translates to:
  /// **'Activée le'**
  String get licenseActivatedAt;

  /// No description provided for @licenseInstallation.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant de l\'installation'**
  String get licenseInstallation;

  /// No description provided for @licenseChange.
  ///
  /// In fr, this message translates to:
  /// **'Activer une autre clé'**
  String get licenseChange;

  /// No description provided for @licenseNoKey.
  ///
  /// In fr, this message translates to:
  /// **'Je n\'ai pas encore de clé'**
  String get licenseNoKey;

  /// No description provided for @licenseNoKeyBody.
  ///
  /// In fr, this message translates to:
  /// **'Contactez l\'éditeur de TADBIRI pour obtenir une licence. L\'application ne peut pas être utilisée sans licence valide.'**
  String get licenseNoKeyBody;

  /// No description provided for @licenseRequired.
  ///
  /// In fr, this message translates to:
  /// **'Licence requise'**
  String get licenseRequired;

  /// No description provided for @licenseActivationSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Licence activée'**
  String get licenseActivationSuccess;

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

  /// No description provided for @settingsShop.
  ///
  /// In fr, this message translates to:
  /// **'Informations du commerce'**
  String get settingsShop;

  /// No description provided for @settingsShopSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Nom, adresse, coordonnées et informations fiscales'**
  String get settingsShopSubtitle;

  /// No description provided for @settingsSecurity.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité'**
  String get settingsSecurity;

  /// No description provided for @settingsSecuritySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Code PIN et verrouillage'**
  String get settingsSecuritySubtitle;

  /// No description provided for @settingsLicense.
  ///
  /// In fr, this message translates to:
  /// **'Licence'**
  String get settingsLicense;

  /// No description provided for @settingsLicenseSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'État de la licence et activation'**
  String get settingsLicenseSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Version et informations légales'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsLockNow.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller maintenant'**
  String get settingsLockNow;

  /// No description provided for @shopSaved.
  ///
  /// In fr, this message translates to:
  /// **'Informations enregistrées'**
  String get shopSaved;

  /// No description provided for @securityChangePin.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le code PIN'**
  String get securityChangePin;

  /// No description provided for @securityCurrentPin.
  ///
  /// In fr, this message translates to:
  /// **'Code PIN actuel'**
  String get securityCurrentPin;

  /// No description provided for @securityNewPin.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau code PIN'**
  String get securityNewPin;

  /// No description provided for @pinChanged.
  ///
  /// In fr, this message translates to:
  /// **'Code PIN modifié'**
  String get pinChanged;

  /// No description provided for @aboutOffline.
  ///
  /// In fr, this message translates to:
  /// **'Fonctionne entièrement hors ligne'**
  String get aboutOffline;

  /// No description provided for @aboutFonts.
  ///
  /// In fr, this message translates to:
  /// **'Polices : Inter et Noto Sans Arabic (licence OFL)'**
  String get aboutFonts;

  /// No description provided for @aboutLicence.
  ///
  /// In fr, this message translates to:
  /// **'Licence d\'utilisation'**
  String get aboutLicence;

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
