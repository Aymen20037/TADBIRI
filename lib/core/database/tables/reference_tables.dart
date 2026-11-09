import 'package:drift/drift.dart';

/// Tables de reference : petites, stables, saisies une fois puis reutilisees
/// partout (unites, categories, taux de TVA, modes de paiement).

@DataClassName('UnitRow')
class Units extends Table {
  TextColumn get id => text()();
  TextColumn get code => text().unique()();
  TextColumn get nameFr => text()();
  TextColumn get nameAr => text().nullable()();
  TextColumn get symbol => text()();
  BoolColumn get allowsDecimals =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get parentId => text().nullable().references(Categories, #id)();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class TaxRates extends Table {
  TextColumn get id => text()();
  TextColumn get label => text()();
  IntColumn get rateBp => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PaymentMethods extends Table {
  TextColumn get id => text()();
  TextColumn get code => text().unique()();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();

  /// Un mode "caisse" impacte le solde theorique du tiroir-caisse.
  BoolColumn get isCashDrawer => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ExpenseCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Sequences de numerotation documentaire (`V-2026-000123`).
///
/// L'incrementation se fait dans la transaction du document : deux ventes
/// simultanees ne peuvent pas obtenir le meme numero.
class NumberingSequences extends Table {
  TextColumn get id => text()();
  TextColumn get docType => text()();
  IntColumn get year => integer()();
  TextColumn get prefix => text()();
  IntColumn get lastValue => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {docType, year, prefix},
  ];
}

/// Reglages de l'installation (une seule ligne, `id = 1`).
class ShopSettings extends Table {
  IntColumn get id => integer()();
  TextColumn get shopName => text().withDefault(const Constant(''))();
  TextColumn get shopNameAr => text().nullable()();
  TextColumn get logoPath => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();

  // Identifiants fiscaux marocains (facultatifs, imprimes sur les documents).
  TextColumn get ice => text().nullable()();
  TextColumn get rc => text().nullable()();
  TextColumn get ifNumber => text().nullable()();
  TextColumn get patente => text().nullable()();

  TextColumn get currencyCode => text().withDefault(const Constant('MAD'))();
  TextColumn get currencySymbol => text().withDefault(const Constant('DH'))();
  TextColumn get locale => text().withDefault(const Constant('fr'))();

  BoolColumn get taxEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get defaultTaxRateId => text().nullable()();
  BoolColumn get pricesIncludeTax =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get blockSaleWhenNoStock =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get allowNegativeStock =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get stockAlertsEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get defaultLowStockThresholdMilli =>
      integer().withDefault(const Constant(5000))();

  IntColumn get numberDecimalDigits =>
      integer().withDefault(const Constant(2))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Petits reglages techniques cle/valeur (derniere sauvegarde, langue, flags).
class AppKv extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
