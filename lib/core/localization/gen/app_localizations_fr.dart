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
  String get commonContinue => 'Continuer';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonNext => 'Suivant';

  @override
  String get commonFinish => 'Terminer';

  @override
  String get commonRequired => 'Ce champ est obligatoire';

  @override
  String get commonOptional => 'Facultatif';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonClose => 'Fermer';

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
      'Les ventes validées apparaîtront ici avec leur paiement et leur reste dû.';

  @override
  String get saleCancelled => 'Annulée';

  @override
  String get saleCredit => 'À crédit';

  @override
  String get salePaid => 'Payée';

  @override
  String get saleWalkInCustomer => 'Client de passage';

  @override
  String get saleTotal => 'Total';

  @override
  String get saleDue => 'Reste dû';

  @override
  String get saleCollect => 'Encaisser';

  @override
  String get salePaymentSaved => 'Encaissement enregistré';

  @override
  String get saleInvalidPayment => 'Le montant encaissé est invalide.';

  @override
  String get saleCancel => 'Annuler la vente';

  @override
  String get saleCancelTitle => 'Annulation de la vente';

  @override
  String get saleCancelReason => 'Motif obligatoire';

  @override
  String get saleCancelledSaved =>
      'Vente annulée, stock et paiements compensés';

  @override
  String get posTitle => 'Point de vente';

  @override
  String get posNewSale => 'Nouvelle vente';

  @override
  String get posCart => 'Panier';

  @override
  String get posAddProduct => 'Ajouter';

  @override
  String get posEmptyCart =>
      'Le panier est vide. Ajoutez un produit pour commencer.';

  @override
  String get posCustomer => 'Client';

  @override
  String get posPriceTier => 'Tarif';

  @override
  String get priceTierRetail => 'Détail';

  @override
  String get priceTierSemiWholesale => 'Demi-gros';

  @override
  String get priceTierWholesale => 'Gros';

  @override
  String get priceTierCarton => 'Carton';

  @override
  String get posQuantity => 'Quantité';

  @override
  String get posRemove => 'Retirer';

  @override
  String get posDiscountPercent => 'Remise globale';

  @override
  String get posDiscount => 'Remise';

  @override
  String get posPaymentMethod => 'Mode de paiement';

  @override
  String get posPaidAmount => 'Montant encaissé';

  @override
  String get posCreditHint =>
      'Laissez vide pour une vente à crédit. Un client est alors obligatoire.';

  @override
  String get posPayFull => 'Régler le total';

  @override
  String get posValidate => 'Valider la vente';

  @override
  String get posSelectProduct => 'Choisir un produit';

  @override
  String get posNoProducts => 'Aucun produit disponible';

  @override
  String get posNoPaymentMethods =>
      'Aucun mode de paiement actif. Vérifiez les données de référence.';

  @override
  String get posWholeQuantityRequired =>
      'Cette unité n\'accepte que des quantités entières.';

  @override
  String posSaved(String number) {
    return 'Vente $number enregistrée';
  }

  @override
  String get customerNew => 'Nouveau client';

  @override
  String get customerEdit => 'Modifier le client';

  @override
  String get customerEmpty => 'Aucun client';

  @override
  String get customerEmptyBody =>
      'Ajoutez un client pour suivre ses ventes à crédit et son solde.';

  @override
  String get customerNoPhone => 'Aucun téléphone';

  @override
  String get customerCreditLimit => 'Limite de crédit';

  @override
  String get supplierNew => 'Nouveau fournisseur';

  @override
  String get supplierEdit => 'Modifier le fournisseur';

  @override
  String get supplierEmpty => 'Aucun fournisseur';

  @override
  String get supplierEmptyBody =>
      'Ajoutez un fournisseur pour suivre les achats et les règlements.';

  @override
  String get supplierCompany => 'Société';

  @override
  String get partyName => 'Nom';

  @override
  String get partyPhone => 'Téléphone';

  @override
  String get partyCity => 'Ville';

  @override
  String get partyBalance => 'Solde';

  @override
  String get partyHistory => 'Historique des opérations';

  @override
  String get partyNoHistory => 'Aucune opération enregistrée';

  @override
  String get purchaseNew => 'Nouvel achat';

  @override
  String get purchaseEmpty => 'Aucun achat';

  @override
  String get purchaseEmptyBody =>
      'Les commandes et réceptions fournisseurs apparaîtront ici.';

  @override
  String get purchaseNoSupplier => 'Sans fournisseur';

  @override
  String get purchaseAddProduct => 'Ajouter un produit';

  @override
  String get purchaseUnitCost => 'Coût unitaire';

  @override
  String get purchaseReceive => 'Réceptionner le solde';

  @override
  String get purchaseReceived =>
      'Marchandises réceptionnées et stock mis à jour';

  @override
  String get purchasePay => 'Régler';

  @override
  String get purchaseOrdered => 'Commandé';

  @override
  String get purchasePartial => 'Partiellement reçu';

  @override
  String get purchaseReceivedStatus => 'Reçu';

  @override
  String get purchaseCancelTitle => 'Annuler l\'achat';

  @override
  String get purchaseCancelReason => 'Motif obligatoire';

  @override
  String get purchaseInvalidLine =>
      'Vérifiez le produit, la quantité et le coût.';

  @override
  String get purchaseInvalidPayment => 'Le montant du règlement est invalide.';

  @override
  String get emptyProductsTitle => 'Aucun produit';

  @override
  String get emptyProductsBody =>
      'Aucun produit enregistré pour le moment. Appuyez sur « Nouveau produit » pour ajouter votre premier produit.';

  @override
  String get emptyInventoryTitle => 'Aucun mouvement de stock';

  @override
  String get emptyInventoryBody =>
      'Les entrées, sorties et ajustements de stock seront disponibles à la phase 3, avec un historique complet.';

  @override
  String get emptyMoreBody =>
      'Les modules ci-dessous seront activés au fur et à mesure. Aucun bouton inactif n\'est présenté comme fonctionnel.';

  @override
  String get dashboardCatalog => 'Catalogue';

  @override
  String get dashboardProducts => 'Produits';

  @override
  String get dashboardStockValue => 'Valeur du stock';

  @override
  String get dashboardOutOfStock => 'En rupture';

  @override
  String get dashboardLowStock => 'Stock faible';

  @override
  String get dashboardSalesPending =>
      'Les indicateurs de ventes, bénéfices et créances s\'activeront en phase 4, quand les ventes existeront réellement.';

  @override
  String get dashboardSales => 'Activité commerciale';

  @override
  String get dashboardTurnover => 'Chiffre d\'affaires';

  @override
  String get dashboardCollected => 'Encaissé net';

  @override
  String get dashboardReceivables => 'Créances clients';

  @override
  String get dashboardGrossMargin => 'Marge brute';

  @override
  String get dashboardSupplierDebt => 'Dettes fournisseurs';

  @override
  String get dashboardNoProducts => 'Aucun produit enregistré pour le moment.';

  @override
  String get onboardingWelcomeTitle => 'Bienvenue dans TADBIRI';

  @override
  String get onboardingWelcomeBody =>
      'Configurons votre commerce en quelques étapes. Tout reste sur votre téléphone : aucune connexion n\'est nécessaire.';

  @override
  String get onboardingStepLanguage => 'Langue';

  @override
  String get onboardingStepShop => 'Commerce';

  @override
  String get onboardingStepPin => 'Sécurité';

  @override
  String get onboardingStepLicense => 'Licence';

  @override
  String get onboardingShopName => 'Nom du commerce';

  @override
  String get onboardingPhone => 'Téléphone';

  @override
  String get onboardingCity => 'Ville';

  @override
  String get onboardingAddress => 'Adresse';

  @override
  String get onboardingIce => 'ICE';

  @override
  String get onboardingRc => 'Registre de commerce';

  @override
  String get onboardingIf => 'Identifiant fiscal';

  @override
  String get onboardingPatente => 'Patente';

  @override
  String get onboardingFiscalHint =>
      'Facultatif — ces informations apparaîtront sur vos documents commerciaux.';

  @override
  String get onboardingPinTitle => 'Créez votre code PIN';

  @override
  String get onboardingPinBody =>
      'Ce code protège l\'accès à votre commerce. 4 à 6 chiffres.';

  @override
  String get onboardingPinConfirm => 'Confirmez le code PIN';

  @override
  String get onboardingPinMismatch => 'Les deux codes ne correspondent pas';

  @override
  String get onboardingPinLength => 'Le code doit contenir de 4 à 6 chiffres';

  @override
  String get onboardingShopSaved => 'Commerce enregistré';

  @override
  String get pinEnterTitle => 'Entrez votre code PIN';

  @override
  String get pinWrong => 'Code incorrect';

  @override
  String pinAttemptsLeft(int count) {
    return '$count essai(s) restant(s)';
  }

  @override
  String pinLockedFor(int seconds) {
    return 'Trop d\'essais. Réessayez dans $seconds s.';
  }

  @override
  String get pinUnlock => 'Déverrouiller';

  @override
  String get lockSubtitle => 'Application verrouillée';

  @override
  String get licenseTitle => 'Activation de la licence';

  @override
  String get licenseBody =>
      'Collez la clé reçue lors de l\'achat. La vérification se fait sur votre téléphone, sans connexion Internet.';

  @override
  String get licenseField => 'Clé de licence';

  @override
  String get licenseActivate => 'Activer';

  @override
  String get licenseInvalid => 'Cette clé n\'est pas valide';

  @override
  String get licenseExpired => 'Cette licence a expiré';

  @override
  String get licenseDeviceMismatch =>
      'Cette licence est liée à un autre appareil';

  @override
  String get licenseBadSignature => 'Signature de licence invalide';

  @override
  String get licenseUnsupported => 'Version de licence non prise en charge';

  @override
  String get licenseActive => 'Licence active';

  @override
  String get licenseEdition => 'Édition';

  @override
  String get licenseProductVersion => 'Version achetée';

  @override
  String get licenseExpires => 'Expire le';

  @override
  String get licensePerpetual => 'Licence perpétuelle';

  @override
  String get licenseUpdatesUntil => 'Mises à jour jusqu\'au';

  @override
  String get licenseUpdatesExpired =>
      'Mises à jour terminées (l\'application reste utilisable)';

  @override
  String get licenseActivatedAt => 'Activée le';

  @override
  String get licenseInstallation => 'Identifiant de l\'installation';

  @override
  String get licenseChange => 'Activer une autre clé';

  @override
  String get licenseNoKey => 'Je n\'ai pas encore de clé';

  @override
  String get licenseNoKeyBody =>
      'Contactez l\'éditeur de TADBIRI pour obtenir une licence. L\'application ne peut pas être utilisée sans licence valide.';

  @override
  String get licenseRequired => 'Licence requise';

  @override
  String get licenseActivationSuccess => 'Licence activée';

  @override
  String get licenseImportFile => 'Importer un fichier .tdbl';

  @override
  String get licenseFileEmpty => 'Le fichier choisi est vide';

  @override
  String get licenseFileUnsupported =>
      'Ce fichier n\'est pas un fichier de licence .tdbl';

  @override
  String get licenseProductMismatch =>
      'Cette licence est destinée à un autre produit';

  @override
  String get licenseQrTitle => 'QR code de l\'installation';

  @override
  String get licenseQrHint =>
      'Présentez ce QR code à l\'émetteur de la licence : il contient votre identifiant d\'installation.';

  @override
  String get licenseQrSave => 'Enregistrer le QR code';

  @override
  String get licenseQrSaved => 'QR code enregistré';

  @override
  String get licenseQrSaveFailed => 'Impossible d\'enregistrer le QR code';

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
  String get settingsShop => 'Informations du commerce';

  @override
  String get settingsShopSubtitle =>
      'Nom, adresse, coordonnées et informations fiscales';

  @override
  String get settingsSecurity => 'Sécurité';

  @override
  String get settingsSecuritySubtitle => 'Code PIN et verrouillage';

  @override
  String get settingsLicense => 'Licence';

  @override
  String get settingsLicenseSubtitle => 'État de la licence et activation';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsAboutSubtitle => 'Version et informations légales';

  @override
  String get settingsLockNow => 'Verrouiller maintenant';

  @override
  String get shopSaved => 'Informations enregistrées';

  @override
  String get securityChangePin => 'Modifier le code PIN';

  @override
  String get securityCurrentPin => 'Code PIN actuel';

  @override
  String get securityNewPin => 'Nouveau code PIN';

  @override
  String get pinChanged => 'Code PIN modifié';

  @override
  String get aboutOffline => 'Fonctionne entièrement hors ligne';

  @override
  String get aboutFonts => 'Polices : Inter et Noto Sans Arabic (licence OFL)';

  @override
  String get aboutLicence => 'Licence d\'utilisation';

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
  String get productNew => 'Nouveau produit';

  @override
  String get productEdit => 'Modifier le produit';

  @override
  String get productName => 'Nom du produit';

  @override
  String get productNameAr => 'Nom en arabe (facultatif)';

  @override
  String get productCategory => 'Catégorie';

  @override
  String get productUnit => 'Unité de vente';

  @override
  String get productBarcode => 'Code-barres';

  @override
  String get productScan => 'Scanner';

  @override
  String get productCarton => 'Carton';

  @override
  String get productUnitsPerCarton => 'Unités par carton';

  @override
  String get productCartonBarcode => 'Code-barres du carton';

  @override
  String get productPrices => 'Tarifs';

  @override
  String get productPriceRetail => 'Prix de détail';

  @override
  String get productPriceSemi => 'Prix demi-gros';

  @override
  String get productPriceWholesale => 'Prix de gros';

  @override
  String get productPriceCarton => 'Prix du carton';

  @override
  String get productCost => 'Coût moyen (CUMP)';

  @override
  String get productMinStock => 'Seuil d\'alerte';

  @override
  String get productTrackStock => 'Suivre le stock';

  @override
  String get productImage => 'Photo';

  @override
  String get productAddImage => 'Ajouter une photo';

  @override
  String get productRemoveImage => 'Retirer la photo';

  @override
  String get productOpeningStock => 'Stock initial';

  @override
  String get productOpeningCost => 'Coût d\'achat initial';

  @override
  String get productSave => 'Enregistrer le produit';

  @override
  String get productCreated => 'Produit enregistré';

  @override
  String get productUpdated => 'Produit mis à jour';

  @override
  String get productArchived => 'Produit archivé';

  @override
  String get productArchive => 'Archiver';

  @override
  String get productArchiveConfirm =>
      'Archiver ce produit ? Il disparaîtra des listes, mais son historique de stock et ses ventes seront conservés.';

  @override
  String get productSearchHint => 'Nom, code-barres ou référence';

  @override
  String get productFilterAll => 'Tous';

  @override
  String get productFilterLow => 'Stock faible';

  @override
  String get productFilterOut => 'Rupture';

  @override
  String get productStandardVariant => 'Standard';

  @override
  String get productVariants => 'Variantes';

  @override
  String get productVariantAdd => 'Ajouter une variante';

  @override
  String get productVariantSize => 'Taille';

  @override
  String get productVariantColor => 'Couleur';

  @override
  String get productVariantLabel => 'Libellé';

  @override
  String get productVariantBarcode => 'Code-barres';

  @override
  String get productVariantStock => 'Stock';

  @override
  String get productDetailStock => 'Stock';

  @override
  String get productDetailHistory => 'Historique des mouvements';

  @override
  String get productDetailPrices => 'Tarifs';

  @override
  String get productDetailInfo => 'Informations';

  @override
  String get productDetailAdjust => 'Ajuster le stock';

  @override
  String get productNoHistory => 'Aucun mouvement enregistré';

  @override
  String get productNoResults => 'Aucun produit ne correspond à la recherche';

  @override
  String get productStockOf => 'Stock';

  @override
  String get productAddFirst => 'Ajouter un produit';

  @override
  String get stockAlerts => 'Alertes de stock';

  @override
  String get stockNoAlerts =>
      'Aucune alerte : tous les produits sont au-dessus de leur seuil.';

  @override
  String get stockRecent => 'Derniers mouvements';

  @override
  String get stockEntry => 'Entrée de stock';

  @override
  String get stockExit => 'Sortie de stock';

  @override
  String get stockAdjust => 'Ajuster';

  @override
  String get stockQuantity => 'Quantité';

  @override
  String get stockReason => 'Motif';

  @override
  String get stockNote => 'Note (facultatif)';

  @override
  String get stockSaveMovement => 'Enregistrer';

  @override
  String get stockMovementSaved => 'Mouvement enregistré';

  @override
  String get stockInsufficient => 'Stock insuffisant';

  @override
  String get stockNoMovements => 'Aucun mouvement de stock';

  @override
  String get stockInventory => 'Inventaire';

  @override
  String get stockImport => 'Importer des produits';

  @override
  String get stockAdjustTitle => 'Mouvement de stock';

  @override
  String get stockCurrent => 'Stock actuel';

  @override
  String get stockNewValue => 'Nouveau stock';

  @override
  String get stockTypeOpening => 'Stock initial';

  @override
  String get stockTypePurchaseIn => 'Entrée (achat)';

  @override
  String get stockTypeSaleOut => 'Sortie (vente)';

  @override
  String get stockTypeAdjustmentIn => 'Ajustement (+)';

  @override
  String get stockTypeAdjustmentOut => 'Ajustement (−)';

  @override
  String get stockTypeDamageOut => 'Perte / casse';

  @override
  String get stockTypeInventoryGain => 'Gain d\'inventaire';

  @override
  String get stockTypeInventoryLoss => 'Perte d\'inventaire';

  @override
  String get inventoryTitle => 'Inventaire';

  @override
  String get inventoryStart => 'Démarrer un inventaire';

  @override
  String get inventoryInProgress => 'Inventaire en cours';

  @override
  String get inventoryCounted => 'Compté';

  @override
  String get inventoryTheoretical => 'Théorique';

  @override
  String get inventoryDifference => 'Écart';

  @override
  String get inventoryClose => 'Clôturer l\'inventaire';

  @override
  String get inventoryCancel => 'Annuler l\'inventaire';

  @override
  String get inventoryClosed => 'Inventaire clôturé';

  @override
  String get inventoryEmpty => 'Aucun produit à inventorier';

  @override
  String get inventoryConfirm =>
      'Les écarts seront enregistrés comme mouvements de stock. Continuer ?';

  @override
  String get inventoryStartConfirm =>
      'Un inventaire fige le stock théorique actuel. Démarrer ?';

  @override
  String inventoryProgress(int counted, int total) {
    return '$counted / $total comptés';
  }

  @override
  String get categoriesTitle => 'Catégories';

  @override
  String get categoryNew => 'Nouvelle catégorie';

  @override
  String get categoryName => 'Nom de la catégorie';

  @override
  String get categoryNameAr => 'Nom en arabe (facultatif)';

  @override
  String get categoryArchived => 'Catégorie archivée';

  @override
  String get categoryArchive => 'Archiver';

  @override
  String categoryCount(int count) {
    return '$count produit(s)';
  }

  @override
  String get importTitle => 'Importer des produits';

  @override
  String get importPickFile => 'Choisir un fichier CSV';

  @override
  String get importColumns =>
      'Colonnes attendues : nom, unite, prix_detail, prix_gros, code_barres, stock, seuil. La première ligne peut contenir les en-têtes.';

  @override
  String get importPreview => 'Aperçu';

  @override
  String get importApply => 'Importer';

  @override
  String importDone(int imported, int skipped) {
    return '$imported produit(s) importé(s), $skipped ligne(s) ignorée(s)';
  }

  @override
  String get importEmpty => 'Aucune ligne exploitable dans ce fichier';

  @override
  String get importInvalidQuantity => 'quantité invalide';

  @override
  String get importInvalidPrice => 'prix invalide';

  @override
  String get scanTitle => 'Scanner un code-barres';

  @override
  String get scanHint => 'Placez le code-barres dans le cadre';

  @override
  String get scanPermission =>
      'Accès à la caméra impossible. Saisissez le code manuellement.';

  @override
  String get scanSearching => 'Recherche…';

  @override
  String get scanNotFound => 'Aucun produit avec ce code-barres';

  @override
  String get search => 'Rechercher';

  @override
  String get lockedFeature => 'Non disponible';

  @override
  String get cashOpen => 'Ouvrir la caisse';

  @override
  String get cashClose => 'Fermer la caisse';

  @override
  String get cashClosed => 'Caisse fermée';

  @override
  String get cashNoSession => 'Aucune caisse ouverte';

  @override
  String get cashNoSessionBody =>
      'Ouvrez une session pour enregistrer les mouvements en espèces.';

  @override
  String get cashOpeningFund => 'Fond de caisse';

  @override
  String get cashExpected => 'Solde théorique';

  @override
  String get cashCounted => 'Montant compté';

  @override
  String get cashDifference => 'Écart';

  @override
  String get cashDeposit => 'Entrée manuelle';

  @override
  String get cashWithdrawal => 'Sortie manuelle';

  @override
  String get cashMovement => 'Mouvement de caisse';

  @override
  String get cashHistory => 'Historique des sessions';

  @override
  String get expenseNew => 'Nouvelle dépense';

  @override
  String get expenseEmpty => 'Aucune dépense';

  @override
  String get expenseEmptyBody => 'Les dépenses enregistrées apparaîtront ici.';

  @override
  String get expenseCategory => 'Catégorie';

  @override
  String get expenseMethod => 'Mode de paiement';

  @override
  String get expenseDescription => 'Description';

  @override
  String get financeAmount => 'Montant';

  @override
  String get financeNote => 'Note (facultatif)';

  @override
  String get financeSave => 'Enregistrer';

  @override
  String get financeReports => 'Rapports financiers';

  @override
  String get financeSales => 'Ventes';

  @override
  String get financePurchases => 'Achats reçus';

  @override
  String get financeExpenses => 'Dépenses';

  @override
  String get financeGrossProfit => 'Marge brute';

  @override
  String get financeNetResult => 'Résultat après dépenses';

  @override
  String get financeReceivables => 'Créances clients';

  @override
  String get financePayables => 'Dettes fournisseurs';

  @override
  String get documentsTitle => 'Documents commerciaux';

  @override
  String get documentsEmpty => 'Aucun document';

  @override
  String get documentsEmptyBody =>
      'Créez une facture, un devis, un bon ou un reçu à partir des données réelles.';

  @override
  String get documentNew => 'Nouveau document';

  @override
  String get documentType => 'Type de document';

  @override
  String get documentInvoice => 'Facture';

  @override
  String get documentQuote => 'Devis';

  @override
  String get documentPurchaseOrder => 'Bon de commande';

  @override
  String get documentDeliveryNote => 'Bon de livraison';

  @override
  String get documentReceipt => 'Reçu de paiement';

  @override
  String get documentNoParty => 'Tiers non renseigné';

  @override
  String get documentDescription => 'Désignation';

  @override
  String get documentQuantity => 'Quantité';

  @override
  String get documentUnitPrice => 'Prix unitaire';

  @override
  String get documentPreview => 'Aperçu du document';

  @override
  String get documentNotFound => 'Document introuvable';

  @override
  String get reportTopProducts => 'Produits les plus vendus';

  @override
  String get reportFlopProducts => 'Produits les moins vendus';

  @override
  String get reportQuantity => 'Quantité vendue';

  @override
  String get reportRevenue => 'Chiffre d’affaires';

  @override
  String get reportMargin => 'Marge';

  @override
  String get reportFromDate => 'Du';

  @override
  String get reportToDate => 'Au';

  @override
  String get reportAllCategories => 'Toutes les catégories';

  @override
  String get reportExportXlsx => 'Exporter en XLSX';

  @override
  String get reportExported => 'Fichier XLSX enregistré';

  @override
  String get securityUsers => 'Utilisateurs et permissions';

  @override
  String get securityUsersSubtitle => 'Comptes locaux, rôles et accès';

  @override
  String get securityUser => 'Utilisateur';

  @override
  String get securityUserNew => 'Nouvel utilisateur';

  @override
  String get securityUserEdit => 'Modifier l’utilisateur';

  @override
  String get securityUserName => 'Nom complet';

  @override
  String get securityUsername => 'Identifiant (facultatif)';

  @override
  String get securityUserPin => 'PIN';

  @override
  String get securityUserNewPin => 'Nouveau PIN (facultatif)';

  @override
  String get securityRole => 'Rôle';

  @override
  String get securityUserActive => 'Compte actif';

  @override
  String get securityUserInvalid =>
      'Vérifiez le nom et le PIN (4 à 6 chiffres).';

  @override
  String get securityUserSaved => 'Utilisateur enregistré';

  @override
  String get securityRoleAdmin => 'Administrateur';

  @override
  String get securityRoleManager => 'Gérant';

  @override
  String get securityRoleCashier => 'Caissier';

  @override
  String get securityRoleEmployee => 'Employé';

  @override
  String get securityAudit => 'Journal d’audit';

  @override
  String get securityAuditSubtitle => 'Historique des opérations sensibles';

  @override
  String get securityAuditSearch =>
      'Rechercher une action, un utilisateur ou une entité';

  @override
  String get securitySystem => 'Système';

  @override
  String get securityBefore => 'Avant';

  @override
  String get securityAfter => 'Après';

  @override
  String get backupTitle => 'Sauvegarde et restauration';

  @override
  String get backupSubtitle => 'Archive vérifiée de toutes les données';

  @override
  String get backupDescription =>
      'Créez une archive complète avec manifeste et checksum SHA-256. Une restauration vérifie l’intégrité et conserve automatiquement une copie de sécurité.';

  @override
  String get backupCreate => 'Créer une sauvegarde';

  @override
  String get backupCreated => 'Sauvegarde enregistrée';

  @override
  String get backupRestore => 'Restaurer';

  @override
  String backupConfirm(String date) {
    return 'Restaurer la sauvegarde du $date ? Les données actuelles seront remplacées après création d’une copie de sécurité.';
  }

  @override
  String get backupRestored => 'Restauration terminée';

  @override
  String get backupRestartRequired =>
      'TADBIRI doit redémarrer pour ouvrir la base restaurée.';

  @override
  String get backupSafetyCopy => 'Copie de sécurité';

  @override
  String get backupRestart => 'Fermer et redémarrer';

  @override
  String get licenseInstallationId => 'Identifiant d’installation';

  @override
  String get licenseCopyInstallationId => 'Copier l’identifiant';

  @override
  String get licenseInstallationCopied => 'Identifiant copié';

  @override
  String get licenseRecoveryHelp =>
      'Pour un changement d’appareil, communiquez ce nouvel identifiant à l’émetteur afin de recevoir un jeton signé de remplacement.';
}
