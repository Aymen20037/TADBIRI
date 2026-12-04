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
  /// **'Les ventes validées apparaîtront ici avec leur paiement et leur reste dû.'**
  String get emptySalesBody;

  /// No description provided for @saleCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get saleCancelled;

  /// No description provided for @saleCredit.
  ///
  /// In fr, this message translates to:
  /// **'À crédit'**
  String get saleCredit;

  /// No description provided for @salePaid.
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get salePaid;

  /// No description provided for @saleWalkInCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Client de passage'**
  String get saleWalkInCustomer;

  /// No description provided for @saleTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get saleTotal;

  /// No description provided for @saleDue.
  ///
  /// In fr, this message translates to:
  /// **'Reste dû'**
  String get saleDue;

  /// No description provided for @saleCollect.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser'**
  String get saleCollect;

  /// No description provided for @salePaymentSaved.
  ///
  /// In fr, this message translates to:
  /// **'Encaissement enregistré'**
  String get salePaymentSaved;

  /// No description provided for @saleInvalidPayment.
  ///
  /// In fr, this message translates to:
  /// **'Le montant encaissé est invalide.'**
  String get saleInvalidPayment;

  /// No description provided for @saleCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la vente'**
  String get saleCancel;

  /// No description provided for @saleCancelTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annulation de la vente'**
  String get saleCancelTitle;

  /// No description provided for @saleCancelReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif obligatoire'**
  String get saleCancelReason;

  /// No description provided for @saleCancelledSaved.
  ///
  /// In fr, this message translates to:
  /// **'Vente annulée, stock et paiements compensés'**
  String get saleCancelledSaved;

  /// No description provided for @posTitle.
  ///
  /// In fr, this message translates to:
  /// **'Point de vente'**
  String get posTitle;

  /// No description provided for @posNewSale.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle vente'**
  String get posNewSale;

  /// No description provided for @posCart.
  ///
  /// In fr, this message translates to:
  /// **'Panier'**
  String get posCart;

  /// No description provided for @posAddProduct.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get posAddProduct;

  /// No description provided for @posEmptyCart.
  ///
  /// In fr, this message translates to:
  /// **'Le panier est vide. Ajoutez un produit pour commencer.'**
  String get posEmptyCart;

  /// No description provided for @posCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get posCustomer;

  /// No description provided for @posPriceTier.
  ///
  /// In fr, this message translates to:
  /// **'Tarif'**
  String get posPriceTier;

  /// No description provided for @priceTierRetail.
  ///
  /// In fr, this message translates to:
  /// **'Détail'**
  String get priceTierRetail;

  /// No description provided for @priceTierSemiWholesale.
  ///
  /// In fr, this message translates to:
  /// **'Demi-gros'**
  String get priceTierSemiWholesale;

  /// No description provided for @priceTierWholesale.
  ///
  /// In fr, this message translates to:
  /// **'Gros'**
  String get priceTierWholesale;

  /// No description provided for @priceTierCarton.
  ///
  /// In fr, this message translates to:
  /// **'Carton'**
  String get priceTierCarton;

  /// No description provided for @posQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get posQuantity;

  /// No description provided for @posRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get posRemove;

  /// No description provided for @posDiscountPercent.
  ///
  /// In fr, this message translates to:
  /// **'Remise globale'**
  String get posDiscountPercent;

  /// No description provided for @posDiscount.
  ///
  /// In fr, this message translates to:
  /// **'Remise'**
  String get posDiscount;

  /// No description provided for @posPaymentMethod.
  ///
  /// In fr, this message translates to:
  /// **'Mode de paiement'**
  String get posPaymentMethod;

  /// No description provided for @posPaidAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant encaissé'**
  String get posPaidAmount;

  /// No description provided for @posCreditHint.
  ///
  /// In fr, this message translates to:
  /// **'Laissez vide pour une vente à crédit. Un client est alors obligatoire.'**
  String get posCreditHint;

  /// No description provided for @posPayFull.
  ///
  /// In fr, this message translates to:
  /// **'Régler le total'**
  String get posPayFull;

  /// No description provided for @posValidate.
  ///
  /// In fr, this message translates to:
  /// **'Valider la vente'**
  String get posValidate;

  /// No description provided for @posSelectProduct.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un produit'**
  String get posSelectProduct;

  /// No description provided for @posNoProducts.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit disponible'**
  String get posNoProducts;

  /// No description provided for @posNoPaymentMethods.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mode de paiement actif. Vérifiez les données de référence.'**
  String get posNoPaymentMethods;

  /// No description provided for @posWholeQuantityRequired.
  ///
  /// In fr, this message translates to:
  /// **'Cette unité n\'accepte que des quantités entières.'**
  String get posWholeQuantityRequired;

  /// No description provided for @posSaved.
  ///
  /// In fr, this message translates to:
  /// **'Vente {number} enregistrée'**
  String posSaved(String number);

  /// No description provided for @customerNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau client'**
  String get customerNew;

  /// No description provided for @customerEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le client'**
  String get customerEdit;

  /// No description provided for @customerEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client'**
  String get customerEmpty;

  /// No description provided for @customerEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un client pour suivre ses ventes à crédit et son solde.'**
  String get customerEmptyBody;

  /// No description provided for @customerNoPhone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun téléphone'**
  String get customerNoPhone;

  /// No description provided for @customerCreditLimit.
  ///
  /// In fr, this message translates to:
  /// **'Limite de crédit'**
  String get customerCreditLimit;

  /// No description provided for @supplierNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau fournisseur'**
  String get supplierNew;

  /// No description provided for @supplierEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le fournisseur'**
  String get supplierEdit;

  /// No description provided for @supplierEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fournisseur'**
  String get supplierEmpty;

  /// No description provided for @supplierEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez un fournisseur pour suivre les achats et les règlements.'**
  String get supplierEmptyBody;

  /// No description provided for @supplierCompany.
  ///
  /// In fr, this message translates to:
  /// **'Société'**
  String get supplierCompany;

  /// No description provided for @partyName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get partyName;

  /// No description provided for @partyPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get partyPhone;

  /// No description provided for @partyCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get partyCity;

  /// No description provided for @partyBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde'**
  String get partyBalance;

  /// No description provided for @partyHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des opérations'**
  String get partyHistory;

  /// No description provided for @partyNoHistory.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération enregistrée'**
  String get partyNoHistory;

  /// No description provided for @purchaseNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel achat'**
  String get purchaseNew;

  /// No description provided for @purchaseEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun achat'**
  String get purchaseEmpty;

  /// No description provided for @purchaseEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Les commandes et réceptions fournisseurs apparaîtront ici.'**
  String get purchaseEmptyBody;

  /// No description provided for @purchaseNoSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Sans fournisseur'**
  String get purchaseNoSupplier;

  /// No description provided for @purchaseAddProduct.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un produit'**
  String get purchaseAddProduct;

  /// No description provided for @purchaseUnitCost.
  ///
  /// In fr, this message translates to:
  /// **'Coût unitaire'**
  String get purchaseUnitCost;

  /// No description provided for @purchaseReceive.
  ///
  /// In fr, this message translates to:
  /// **'Réceptionner le solde'**
  String get purchaseReceive;

  /// No description provided for @purchaseReceived.
  ///
  /// In fr, this message translates to:
  /// **'Marchandises réceptionnées et stock mis à jour'**
  String get purchaseReceived;

  /// No description provided for @purchasePay.
  ///
  /// In fr, this message translates to:
  /// **'Régler'**
  String get purchasePay;

  /// No description provided for @purchaseOrdered.
  ///
  /// In fr, this message translates to:
  /// **'Commandé'**
  String get purchaseOrdered;

  /// No description provided for @purchasePartial.
  ///
  /// In fr, this message translates to:
  /// **'Partiellement reçu'**
  String get purchasePartial;

  /// No description provided for @purchaseReceivedStatus.
  ///
  /// In fr, this message translates to:
  /// **'Reçu'**
  String get purchaseReceivedStatus;

  /// No description provided for @purchaseCancelTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annuler l\'achat'**
  String get purchaseCancelTitle;

  /// No description provided for @purchaseCancelReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif obligatoire'**
  String get purchaseCancelReason;

  /// No description provided for @purchaseInvalidLine.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez le produit, la quantité et le coût.'**
  String get purchaseInvalidLine;

  /// No description provided for @purchaseInvalidPayment.
  ///
  /// In fr, this message translates to:
  /// **'Le montant du règlement est invalide.'**
  String get purchaseInvalidPayment;

  /// No description provided for @emptyProductsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit'**
  String get emptyProductsTitle;

  /// No description provided for @emptyProductsBody.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit enregistré pour le moment. Appuyez sur « Nouveau produit » pour ajouter votre premier produit.'**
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

  /// No description provided for @dashboardSales.
  ///
  /// In fr, this message translates to:
  /// **'Activité commerciale'**
  String get dashboardSales;

  /// No description provided for @dashboardTurnover.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d\'affaires'**
  String get dashboardTurnover;

  /// No description provided for @dashboardCollected.
  ///
  /// In fr, this message translates to:
  /// **'Encaissé net'**
  String get dashboardCollected;

  /// No description provided for @dashboardReceivables.
  ///
  /// In fr, this message translates to:
  /// **'Créances clients'**
  String get dashboardReceivables;

  /// No description provided for @dashboardGrossMargin.
  ///
  /// In fr, this message translates to:
  /// **'Marge brute'**
  String get dashboardGrossMargin;

  /// No description provided for @dashboardSupplierDebt.
  ///
  /// In fr, this message translates to:
  /// **'Dettes fournisseurs'**
  String get dashboardSupplierDebt;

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

  /// No description provided for @licenseUpdatesUntil.
  ///
  /// In fr, this message translates to:
  /// **'Mises à jour jusqu\'au'**
  String get licenseUpdatesUntil;

  /// No description provided for @licenseUpdatesExpired.
  ///
  /// In fr, this message translates to:
  /// **'Mises à jour terminées (l\'application reste utilisable)'**
  String get licenseUpdatesExpired;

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

  /// No description provided for @licenseImportFile.
  ///
  /// In fr, this message translates to:
  /// **'Importer un fichier .tdbl'**
  String get licenseImportFile;

  /// No description provided for @licenseFileEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier choisi est vide'**
  String get licenseFileEmpty;

  /// No description provided for @licenseFileUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas un fichier de licence .tdbl'**
  String get licenseFileUnsupported;

  /// No description provided for @licenseProductMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Cette licence est destinée à un autre produit'**
  String get licenseProductMismatch;

  /// No description provided for @licenseQrTitle.
  ///
  /// In fr, this message translates to:
  /// **'QR code de l\'installation'**
  String get licenseQrTitle;

  /// No description provided for @licenseQrHint.
  ///
  /// In fr, this message translates to:
  /// **'Présentez ce QR code à l\'émetteur de la licence : il contient votre identifiant d\'installation.'**
  String get licenseQrHint;

  /// No description provided for @licenseQrSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le QR code'**
  String get licenseQrSave;

  /// No description provided for @licenseQrSaved.
  ///
  /// In fr, this message translates to:
  /// **'QR code enregistré'**
  String get licenseQrSaved;

  /// No description provided for @licenseQrSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le QR code'**
  String get licenseQrSaveFailed;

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

  /// No description provided for @cashOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la caisse'**
  String get cashOpen;

  /// No description provided for @cashClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer la caisse'**
  String get cashClose;

  /// No description provided for @cashClosed.
  ///
  /// In fr, this message translates to:
  /// **'Caisse fermée'**
  String get cashClosed;

  /// No description provided for @cashNoSession.
  ///
  /// In fr, this message translates to:
  /// **'Aucune caisse ouverte'**
  String get cashNoSession;

  /// No description provided for @cashNoSessionBody.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez une session pour enregistrer les mouvements en espèces.'**
  String get cashNoSessionBody;

  /// No description provided for @cashOpeningFund.
  ///
  /// In fr, this message translates to:
  /// **'Fond de caisse'**
  String get cashOpeningFund;

  /// No description provided for @cashExpected.
  ///
  /// In fr, this message translates to:
  /// **'Solde théorique'**
  String get cashExpected;

  /// No description provided for @cashCounted.
  ///
  /// In fr, this message translates to:
  /// **'Montant compté'**
  String get cashCounted;

  /// No description provided for @cashDifference.
  ///
  /// In fr, this message translates to:
  /// **'Écart'**
  String get cashDifference;

  /// No description provided for @cashDeposit.
  ///
  /// In fr, this message translates to:
  /// **'Entrée manuelle'**
  String get cashDeposit;

  /// No description provided for @cashWithdrawal.
  ///
  /// In fr, this message translates to:
  /// **'Sortie manuelle'**
  String get cashWithdrawal;

  /// No description provided for @cashMovement.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement de caisse'**
  String get cashMovement;

  /// No description provided for @cashHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des sessions'**
  String get cashHistory;

  /// No description provided for @expenseNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle dépense'**
  String get expenseNew;

  /// No description provided for @expenseEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense'**
  String get expenseEmpty;

  /// No description provided for @expenseEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Les dépenses enregistrées apparaîtront ici.'**
  String get expenseEmptyBody;

  /// No description provided for @expenseCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get expenseCategory;

  /// No description provided for @expenseMethod.
  ///
  /// In fr, this message translates to:
  /// **'Mode de paiement'**
  String get expenseMethod;

  /// No description provided for @expenseDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get expenseDescription;

  /// No description provided for @financeAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get financeAmount;

  /// No description provided for @financeNote.
  ///
  /// In fr, this message translates to:
  /// **'Note (facultatif)'**
  String get financeNote;

  /// No description provided for @financeSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get financeSave;

  /// No description provided for @financeReports.
  ///
  /// In fr, this message translates to:
  /// **'Rapports financiers'**
  String get financeReports;

  /// No description provided for @financeSales.
  ///
  /// In fr, this message translates to:
  /// **'Ventes'**
  String get financeSales;

  /// No description provided for @financePurchases.
  ///
  /// In fr, this message translates to:
  /// **'Achats reçus'**
  String get financePurchases;

  /// No description provided for @financeExpenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get financeExpenses;

  /// No description provided for @financeGrossProfit.
  ///
  /// In fr, this message translates to:
  /// **'Marge brute'**
  String get financeGrossProfit;

  /// No description provided for @financeNetResult.
  ///
  /// In fr, this message translates to:
  /// **'Résultat après dépenses'**
  String get financeNetResult;

  /// No description provided for @financeReceivables.
  ///
  /// In fr, this message translates to:
  /// **'Créances clients'**
  String get financeReceivables;

  /// No description provided for @financePayables.
  ///
  /// In fr, this message translates to:
  /// **'Dettes fournisseurs'**
  String get financePayables;

  /// No description provided for @documentsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Documents commerciaux'**
  String get documentsTitle;

  /// No description provided for @documentsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun document'**
  String get documentsEmpty;

  /// No description provided for @documentsEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Créez une facture, un devis, un bon ou un reçu à partir des données réelles.'**
  String get documentsEmptyBody;

  /// No description provided for @documentNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau document'**
  String get documentNew;

  /// No description provided for @documentType.
  ///
  /// In fr, this message translates to:
  /// **'Type de document'**
  String get documentType;

  /// No description provided for @documentInvoice.
  ///
  /// In fr, this message translates to:
  /// **'Facture'**
  String get documentInvoice;

  /// No description provided for @documentQuote.
  ///
  /// In fr, this message translates to:
  /// **'Devis'**
  String get documentQuote;

  /// No description provided for @documentPurchaseOrder.
  ///
  /// In fr, this message translates to:
  /// **'Bon de commande'**
  String get documentPurchaseOrder;

  /// No description provided for @documentDeliveryNote.
  ///
  /// In fr, this message translates to:
  /// **'Bon de livraison'**
  String get documentDeliveryNote;

  /// No description provided for @documentReceipt.
  ///
  /// In fr, this message translates to:
  /// **'Reçu de paiement'**
  String get documentReceipt;

  /// No description provided for @documentNoParty.
  ///
  /// In fr, this message translates to:
  /// **'Tiers non renseigné'**
  String get documentNoParty;

  /// No description provided for @documentDescription.
  ///
  /// In fr, this message translates to:
  /// **'Désignation'**
  String get documentDescription;

  /// No description provided for @documentQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get documentQuantity;

  /// No description provided for @documentUnitPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix unitaire'**
  String get documentUnitPrice;

  /// No description provided for @documentPreview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu du document'**
  String get documentPreview;

  /// No description provided for @documentNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Document introuvable'**
  String get documentNotFound;

  /// No description provided for @reportTopProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits les plus vendus'**
  String get reportTopProducts;

  /// No description provided for @reportFlopProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits les moins vendus'**
  String get reportFlopProducts;

  /// No description provided for @reportQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité vendue'**
  String get reportQuantity;

  /// No description provided for @reportRevenue.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d’affaires'**
  String get reportRevenue;

  /// No description provided for @reportMargin.
  ///
  /// In fr, this message translates to:
  /// **'Marge'**
  String get reportMargin;

  /// No description provided for @reportFromDate.
  ///
  /// In fr, this message translates to:
  /// **'Du'**
  String get reportFromDate;

  /// No description provided for @reportToDate.
  ///
  /// In fr, this message translates to:
  /// **'Au'**
  String get reportToDate;

  /// No description provided for @reportAllCategories.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get reportAllCategories;

  /// No description provided for @reportExportXlsx.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en XLSX'**
  String get reportExportXlsx;

  /// No description provided for @reportExported.
  ///
  /// In fr, this message translates to:
  /// **'Fichier XLSX enregistré'**
  String get reportExported;

  /// No description provided for @securityUsers.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs et permissions'**
  String get securityUsers;

  /// No description provided for @securityUsersSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptes locaux, rôles et accès'**
  String get securityUsersSubtitle;

  /// No description provided for @securityUser.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur'**
  String get securityUser;

  /// No description provided for @securityUserNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel utilisateur'**
  String get securityUserNew;

  /// No description provided for @securityUserEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’utilisateur'**
  String get securityUserEdit;

  /// No description provided for @securityUserName.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get securityUserName;

  /// No description provided for @securityUsername.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant (facultatif)'**
  String get securityUsername;

  /// No description provided for @securityUserPin.
  ///
  /// In fr, this message translates to:
  /// **'PIN'**
  String get securityUserPin;

  /// No description provided for @securityUserNewPin.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau PIN (facultatif)'**
  String get securityUserNewPin;

  /// No description provided for @securityRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get securityRole;

  /// No description provided for @securityUserActive.
  ///
  /// In fr, this message translates to:
  /// **'Compte actif'**
  String get securityUserActive;

  /// No description provided for @securityUserInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez le nom et le PIN (4 à 6 chiffres).'**
  String get securityUserInvalid;

  /// No description provided for @securityUserSaved.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur enregistré'**
  String get securityUserSaved;

  /// No description provided for @securityRoleAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Administrateur'**
  String get securityRoleAdmin;

  /// No description provided for @securityRoleManager.
  ///
  /// In fr, this message translates to:
  /// **'Gérant'**
  String get securityRoleManager;

  /// No description provided for @securityRoleCashier.
  ///
  /// In fr, this message translates to:
  /// **'Caissier'**
  String get securityRoleCashier;

  /// No description provided for @securityRoleEmployee.
  ///
  /// In fr, this message translates to:
  /// **'Employé'**
  String get securityRoleEmployee;

  /// No description provided for @securityAudit.
  ///
  /// In fr, this message translates to:
  /// **'Journal d’audit'**
  String get securityAudit;

  /// No description provided for @securityAuditSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique des opérations sensibles'**
  String get securityAuditSubtitle;

  /// No description provided for @securityAuditSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une action, un utilisateur ou une entité'**
  String get securityAuditSearch;

  /// No description provided for @securitySystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get securitySystem;

  /// No description provided for @securityBefore.
  ///
  /// In fr, this message translates to:
  /// **'Avant'**
  String get securityBefore;

  /// No description provided for @securityAfter.
  ///
  /// In fr, this message translates to:
  /// **'Après'**
  String get securityAfter;

  /// No description provided for @backupTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde et restauration'**
  String get backupTitle;

  /// No description provided for @backupSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Archive vérifiée de toutes les données'**
  String get backupSubtitle;

  /// No description provided for @backupDescription.
  ///
  /// In fr, this message translates to:
  /// **'Créez une archive complète avec manifeste et checksum SHA-256. Une restauration vérifie l’intégrité et conserve automatiquement une copie de sécurité.'**
  String get backupDescription;

  /// No description provided for @backupCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer une sauvegarde'**
  String get backupCreate;

  /// No description provided for @backupCreated.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde enregistrée'**
  String get backupCreated;

  /// No description provided for @backupRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get backupRestore;

  /// No description provided for @backupConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer la sauvegarde du {date} ? Les données actuelles seront remplacées après création d’une copie de sécurité.'**
  String backupConfirm(String date);

  /// No description provided for @backupRestored.
  ///
  /// In fr, this message translates to:
  /// **'Restauration terminée'**
  String get backupRestored;

  /// No description provided for @backupRestartRequired.
  ///
  /// In fr, this message translates to:
  /// **'TADBIRI doit redémarrer pour ouvrir la base restaurée.'**
  String get backupRestartRequired;

  /// No description provided for @backupSafetyCopy.
  ///
  /// In fr, this message translates to:
  /// **'Copie de sécurité'**
  String get backupSafetyCopy;

  /// No description provided for @backupRestart.
  ///
  /// In fr, this message translates to:
  /// **'Fermer et redémarrer'**
  String get backupRestart;

  /// No description provided for @licenseInstallationId.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant d’installation'**
  String get licenseInstallationId;

  /// No description provided for @licenseCopyInstallationId.
  ///
  /// In fr, this message translates to:
  /// **'Copier l’identifiant'**
  String get licenseCopyInstallationId;

  /// No description provided for @licenseInstallationCopied.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant copié'**
  String get licenseInstallationCopied;

  /// No description provided for @licenseRecoveryHelp.
  ///
  /// In fr, this message translates to:
  /// **'Pour un changement d’appareil, communiquez ce nouvel identifiant à l’émetteur afin de recevoir un jeton signé de remplacement.'**
  String get licenseRecoveryHelp;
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
