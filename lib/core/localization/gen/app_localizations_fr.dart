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
}
