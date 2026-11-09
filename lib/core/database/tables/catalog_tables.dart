import 'package:drift/drift.dart';

import 'reference_tables.dart';

/// Catalogue produits.
///
/// Tous les montants sont en **centimes** et toutes les quantites en
/// **milli-unites** : aucun `REAL` en base (voir docs/02-modele-de-donnees.md).
///
/// La classe de ligne generee est `ProductRow` (et non `Product`) pour ne pas
/// entrer en collision avec l'entite metier `Product` du domaine.
@DataClassName('ProductRow')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get sku => text().nullable()();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get unitId => text().references(Units, #id)();

  TextColumn get barcode => text().nullable()();
  TextColumn get barcodeCarton => text().nullable()();
  IntColumn get unitsPerCarton => integer().nullable()();

  // Quatre niveaux de prix : chaque commerce n'en utilise qu'une partie.
  IntColumn get priceRetailCentimes =>
      integer().withDefault(const Constant(0))();
  IntColumn get priceSemiWholesaleCentimes => integer().nullable()();
  IntColumn get priceWholesaleCentimes => integer().nullable()();
  IntColumn get priceCartonCentimes => integer().nullable()();

  /// Cout unitaire moyen pondere (CUMP), recalcule a chaque reception d'achat.
  IntColumn get costAvgCentimes => integer().withDefault(const Constant(0))();

  TextColumn get taxRateId => text().nullable().references(TaxRates, #id)();
  BoolColumn get priceIncludesTax =>
      boolean().withDefault(const Constant(true))();

  IntColumn get minStockMilli => integer().withDefault(const Constant(0))();
  BoolColumn get trackStock => boolean().withDefault(const Constant(true))();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Variante d'un produit (taille, couleur, format, reference).
///
/// Le stock est suivi **au niveau de la variante**. Chaque produit possede au
/// minimum une variante `isDefault = true`, creee automatiquement : le code de
/// gestion de stock n'a donc jamais besoin d'un cas particulier « produit sans
/// variante », source classique de bugs.
@DataClassName('ProductVariantRow')
class ProductVariants extends Table {
  TextColumn get id => text()();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text().nullable()();
  TextColumn get sku => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get size => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get reference => text().nullable()();

  /// Cache denormalise du stock, mis a jour dans la meme transaction que le
  /// mouvement de stock. La verite reste `stock_movements` (phase 3).
  IntColumn get stockMilli => integer().withDefault(const Constant(0))();

  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
