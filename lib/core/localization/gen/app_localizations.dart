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

  /// No description provided for @productNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau produit'**
  String get productNew;

  /// No description provided for @productEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le produit'**
  String get productEdit;

  /// No description provided for @productName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du produit'**
  String get productName;

  /// No description provided for @productNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en arabe (facultatif)'**
  String get productNameAr;

  /// No description provided for @productCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get productCategory;

  /// No description provided for @productUnit.
  ///
  /// In fr, this message translates to:
  /// **'Unité de vente'**
  String get productUnit;

  /// No description provided for @productBarcode.
  ///
  /// In fr, this message translates to:
  /// **'Code-barres'**
  String get productBarcode;

  /// No description provided for @productScan.
  ///
  /// In fr, this message translates to:
  /// **'Scanner'**
  String get productScan;

  /// No description provided for @productCarton.
  ///
  /// In fr, this message translates to:
  /// **'Carton'**
  String get productCarton;

  /// No description provided for @productUnitsPerCarton.
  ///
  /// In fr, this message translates to:
  /// **'Unités par carton'**
  String get productUnitsPerCarton;

  /// No description provided for @productCartonBarcode.
  ///
  /// In fr, this message translates to:
  /// **'Code-barres du carton'**
  String get productCartonBarcode;

  /// No description provided for @productPrices.
  ///
  /// In fr, this message translates to:
  /// **'Tarifs'**
  String get productPrices;

  /// No description provided for @productPriceRetail.
  ///
  /// In fr, this message translates to:
  /// **'Prix de détail'**
  String get productPriceRetail;

  /// No description provided for @productPriceSemi.
  ///
  /// In fr, this message translates to:
  /// **'Prix demi-gros'**
  String get productPriceSemi;

  /// No description provided for @productPriceWholesale.
  ///
  /// In fr, this message translates to:
  /// **'Prix de gros'**
  String get productPriceWholesale;

  /// No description provided for @productPriceCarton.
  ///
  /// In fr, this message translates to:
  /// **'Prix du carton'**
  String get productPriceCarton;

  /// No description provided for @productCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût moyen (CUMP)'**
  String get productCost;

  /// No description provided for @productMinStock.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d\'alerte'**
  String get productMinStock;

  /// No description provided for @productTrackStock.
  ///
  /// In fr, this message translates to:
  /// **'Suivre le stock'**
  String get productTrackStock;

  /// No description provided for @productImage.
  ///
  /// In fr, this message translates to:
  /// **'Photo'**
  String get productImage;

  /// No description provided for @productAddImage.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get productAddImage;

  /// No description provided for @productRemoveImage.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo'**
  String get productRemoveImage;

  /// No description provided for @productOpeningStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock initial'**
  String get productOpeningStock;

  /// No description provided for @productOpeningCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût d\'achat initial'**
  String get productOpeningCost;

  /// No description provided for @productSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le produit'**
  String get productSave;

  /// No description provided for @productCreated.
  ///
  /// In fr, this message translates to:
  /// **'Produit enregistré'**
  String get productCreated;

  /// No description provided for @productUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Produit mis à jour'**
  String get productUpdated;

  /// No description provided for @productArchived.
  ///
  /// In fr, this message translates to:
  /// **'Produit archivé'**
  String get productArchived;

  /// No description provided for @productArchive.
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get productArchive;

  /// No description provided for @productArchiveConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Archiver ce produit ? Il disparaîtra des listes, mais son historique de stock et ses ventes seront conservés.'**
  String get productArchiveConfirm;

  /// No description provided for @productSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom, code-barres ou référence'**
  String get productSearchHint;

  /// No description provided for @productFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get productFilterAll;

  /// No description provided for @productFilterLow.
  ///
  /// In fr, this message translates to:
  /// **'Stock faible'**
  String get productFilterLow;

  /// No description provided for @productFilterOut.
  ///
  /// In fr, this message translates to:
  /// **'Rupture'**
  String get productFilterOut;

  /// No description provided for @productStandardVariant.
  ///
  /// In fr, this message translates to:
  /// **'Standard'**
  String get productStandardVariant;

  /// No description provided for @productVariants.
  ///
  /// In fr, this message translates to:
  /// **'Variantes'**
  String get productVariants;

  /// No description provided for @productVariantAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une variante'**
  String get productVariantAdd;

  /// No description provided for @productVariantSize.
  ///
  /// In fr, this message translates to:
  /// **'Taille'**
  String get productVariantSize;

  /// No description provided for @productVariantColor.
  ///
  /// In fr, this message translates to:
  /// **'Couleur'**
  String get productVariantColor;

  /// No description provided for @productVariantLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé'**
  String get productVariantLabel;

  /// No description provided for @productVariantBarcode.
  ///
  /// In fr, this message translates to:
  /// **'Code-barres'**
  String get productVariantBarcode;

  /// No description provided for @productVariantStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get productVariantStock;

  /// No description provided for @productDetailStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get productDetailStock;

  /// No description provided for @productDetailHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des mouvements'**
  String get productDetailHistory;

  /// No description provided for @productDetailPrices.
  ///
  /// In fr, this message translates to:
  /// **'Tarifs'**
  String get productDetailPrices;

  /// No description provided for @productDetailInfo.
  ///
  /// In fr, this message translates to:
  /// **'Informations'**
  String get productDetailInfo;

  /// No description provided for @productDetailAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster le stock'**
  String get productDetailAdjust;

  /// No description provided for @productNoHistory.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement enregistré'**
  String get productNoHistory;

  /// No description provided for @productNoResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit ne correspond à la recherche'**
  String get productNoResults;

  /// No description provided for @productStockOf.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get productStockOf;

  /// No description provided for @productAddFirst.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un produit'**
  String get productAddFirst;

  /// No description provided for @stockAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de stock'**
  String get stockAlerts;

  /// No description provided for @stockNoAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Aucune alerte : tous les produits sont au-dessus de leur seuil.'**
  String get stockNoAlerts;

  /// No description provided for @stockRecent.
  ///
  /// In fr, this message translates to:
  /// **'Derniers mouvements'**
  String get stockRecent;

  /// No description provided for @stockEntry.
  ///
  /// In fr, this message translates to:
  /// **'Entrée de stock'**
  String get stockEntry;

  /// No description provided for @stockExit.
  ///
  /// In fr, this message translates to:
  /// **'Sortie de stock'**
  String get stockExit;

  /// No description provided for @stockAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster'**
  String get stockAdjust;

  /// No description provided for @stockQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get stockQuantity;

  /// No description provided for @stockReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif'**
  String get stockReason;

  /// No description provided for @stockNote.
  ///
  /// In fr, this message translates to:
  /// **'Note (facultatif)'**
  String get stockNote;

  /// No description provided for @stockSaveMovement.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get stockSaveMovement;

  /// No description provided for @stockMovementSaved.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement enregistré'**
  String get stockMovementSaved;

  /// No description provided for @stockInsufficient.
  ///
  /// In fr, this message translates to:
  /// **'Stock insuffisant'**
  String get stockInsufficient;

  /// No description provided for @stockNoMovements.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement de stock'**
  String get stockNoMovements;

  /// No description provided for @stockInventory.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire'**
  String get stockInventory;

  /// No description provided for @stockImport.
  ///
  /// In fr, this message translates to:
  /// **'Importer des produits'**
  String get stockImport;

  /// No description provided for @stockAdjustTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement de stock'**
  String get stockAdjustTitle;

  /// No description provided for @stockCurrent.
  ///
  /// In fr, this message translates to:
  /// **'Stock actuel'**
  String get stockCurrent;

  /// No description provided for @stockNewValue.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau stock'**
  String get stockNewValue;

  /// No description provided for @stockTypeOpening.
  ///
  /// In fr, this message translates to:
  /// **'Stock initial'**
  String get stockTypeOpening;

  /// No description provided for @stockTypePurchaseIn.
  ///
  /// In fr, this message translates to:
  /// **'Entrée (achat)'**
  String get stockTypePurchaseIn;

  /// No description provided for @stockTypeSaleOut.
  ///
  /// In fr, this message translates to:
  /// **'Sortie (vente)'**
  String get stockTypeSaleOut;

  /// No description provided for @stockTypeAdjustmentIn.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement (+)'**
  String get stockTypeAdjustmentIn;

  /// No description provided for @stockTypeAdjustmentOut.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement (−)'**
  String get stockTypeAdjustmentOut;

  /// No description provided for @stockTypeDamageOut.
  ///
  /// In fr, this message translates to:
  /// **'Perte / casse'**
  String get stockTypeDamageOut;

  /// No description provided for @stockTypeInventoryGain.
  ///
  /// In fr, this message translates to:
  /// **'Gain d\'inventaire'**
  String get stockTypeInventoryGain;

  /// No description provided for @stockTypeInventoryLoss.
  ///
  /// In fr, this message translates to:
  /// **'Perte d\'inventaire'**
  String get stockTypeInventoryLoss;

  /// No description provided for @inventoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire'**
  String get inventoryTitle;

  /// No description provided for @inventoryStart.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer un inventaire'**
  String get inventoryStart;

  /// No description provided for @inventoryInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire en cours'**
  String get inventoryInProgress;

  /// No description provided for @inventoryCounted.
  ///
  /// In fr, this message translates to:
  /// **'Compté'**
  String get inventoryCounted;

  /// No description provided for @inventoryTheoretical.
  ///
  /// In fr, this message translates to:
  /// **'Théorique'**
  String get inventoryTheoretical;

  /// No description provided for @inventoryDifference.
  ///
  /// In fr, this message translates to:
  /// **'Écart'**
  String get inventoryDifference;

  /// No description provided for @inventoryClose.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer l\'inventaire'**
  String get inventoryClose;

  /// No description provided for @inventoryCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler l\'inventaire'**
  String get inventoryCancel;

  /// No description provided for @inventoryClosed.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire clôturé'**
  String get inventoryClosed;

  /// No description provided for @inventoryEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit à inventorier'**
  String get inventoryEmpty;

  /// No description provided for @inventoryConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Les écarts seront enregistrés comme mouvements de stock. Continuer ?'**
  String get inventoryConfirm;

  /// No description provided for @inventoryStartConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Un inventaire fige le stock théorique actuel. Démarrer ?'**
  String get inventoryStartConfirm;

  /// No description provided for @inventoryProgress.
  ///
  /// In fr, this message translates to:
  /// **'{counted} / {total} comptés'**
  String inventoryProgress(int counted, int total);

  /// No description provided for @categoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get categoriesTitle;

  /// No description provided for @categoryNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get categoryNew;

  /// No description provided for @categoryName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la catégorie'**
  String get categoryName;

  /// No description provided for @categoryNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en arabe (facultatif)'**
  String get categoryNameAr;

  /// No description provided for @categoryArchived.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie archivée'**
  String get categoryArchived;

  /// No description provided for @categoryArchive.
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get categoryArchive;

  /// No description provided for @categoryCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} produit(s)'**
  String categoryCount(int count);

  /// No description provided for @importTitle.
  ///
  /// In fr, this message translates to:
  /// **'Importer des produits'**
  String get importTitle;

  /// No description provided for @importPickFile.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un fichier CSV'**
  String get importPickFile;

  /// No description provided for @importColumns.
  ///
  /// In fr, this message translates to:
  /// **'Colonnes attendues : nom, unite, prix_detail, prix_gros, code_barres, stock, seuil. La première ligne peut contenir les en-têtes.'**
  String get importColumns;

  /// No description provided for @importPreview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get importPreview;

  /// No description provided for @importApply.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get importApply;

  /// No description provided for @importDone.
  ///
  /// In fr, this message translates to:
  /// **'{imported} produit(s) importé(s), {skipped} ligne(s) ignorée(s)'**
  String importDone(int imported, int skipped);

  /// No description provided for @importEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune ligne exploitable dans ce fichier'**
  String get importEmpty;

  /// No description provided for @importInvalidQuantity.
  ///
  /// In fr, this message translates to:
  /// **'quantité invalide'**
  String get importInvalidQuantity;

  /// No description provided for @importInvalidPrice.
  ///
  /// In fr, this message translates to:
  /// **'prix invalide'**
  String get importInvalidPrice;

  /// No description provided for @scanTitle.
  ///
  /// In fr, this message translates to:
  /// **'Scanner un code-barres'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In fr, this message translates to:
  /// **'Placez le code-barres dans le cadre'**
  String get scanHint;

  /// No description provided for @scanPermission.
  ///
  /// In fr, this message translates to:
  /// **'Accès à la caméra impossible. Saisissez le code manuellement.'**
  String get scanPermission;

  /// No description provided for @scanSearching.
  ///
  /// In fr, this message translates to:
  /// **'Recherche…'**
  String get scanSearching;

  /// No description provided for @scanNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit avec ce code-barres'**
  String get scanNotFound;

  /// No description provided for @search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get search;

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
