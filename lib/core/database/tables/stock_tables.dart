import 'package:drift/drift.dart';

import 'catalog_tables.dart';

/// Grand livre du stock : **ajout seul**, jamais de mise a jour ni de suppression.
///
/// La verite du stock est la somme des `qty_delta_milli` d'une variante. Le champ
/// `stock_milli` de `product_variants` n'est qu'un cache, recalcule dans la meme
/// transaction ; une requete de reconciliation permet de le verifier.
@DataClassName('StockMovementRow')
class StockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get variantId => text().references(ProductVariants, #id)();

  /// `purchase_in`, `purchase_return_out`, `sale_out`, `sale_return_in`,
  /// `adjustment_in`, `adjustment_out`, `inventory_gain`, `inventory_loss`,
  /// `damage_out`, `opening`.
  TextColumn get type => text()();

  /// Quantite signee en milli-unites (+ entree, − sortie). Jamais zero.
  IntColumn get qtyDeltaMilli => integer()();

  /// Cout unitaire a l'entree (utilise par le CUMP en phase 4).
  IntColumn get unitCostCentimes => integer().nullable()();

  /// Document d'origine (`sale`, `purchase`, `inventory`, `manual`).
  TextColumn get referenceType => text().nullable()();
  TextColumn get referenceId => text().nullable()();

  /// Motif obligatoire pour les ajustements et pertes.
  TextColumn get reason => text().nullable()();
  TextColumn get note => text().nullable()();

  IntColumn get occurredAt => integer()();
  IntColumn get businessDate => integer()();
  TextColumn get userId => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Session d'inventaire : photographie du stock theorique puis saisie du compte.
@DataClassName('InventorySessionRow')
class InventorySessions extends Table {
  TextColumn get id => text()();
  TextColumn get number => text()();

  /// `open`, `closed`, `cancelled`.
  TextColumn get status => text().withDefault(const Constant('open'))();
  IntColumn get startedAt => integer()();
  IntColumn get closedAt => integer().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Ligne d'inventaire : quantite theorique figee au demarrage + quantite comptee.
@DataClassName('InventoryEntryRow')
class InventoryEntries extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(InventorySessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get variantId => text().references(ProductVariants, #id)();
  IntColumn get systemQtyMilli => integer()();
  IntColumn get countedQtyMilli => integer().nullable()();

  /// Mouvement genere a la cloture (gain ou perte), NULL tant que non cloture.
  TextColumn get movementId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sessionId, variantId},
  ];
}
