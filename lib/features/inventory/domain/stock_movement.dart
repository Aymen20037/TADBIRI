/// Nature d'un mouvement de stock et son effet sur la quantite.
///
/// Le signe est porte par le type : on ne stocke jamais un type "in" avec une
/// quantite negative, ce qui rendrait les rapports ambigus.
enum StockMovementType {
  opening(1, 'opening'),
  purchaseIn(1, 'purchase_in'),
  purchaseReturnOut(-1, 'purchase_return_out'),
  saleOut(-1, 'sale_out'),
  saleReturnIn(1, 'sale_return_in'),
  adjustmentIn(1, 'adjustment_in'),
  adjustmentOut(-1, 'adjustment_out'),
  inventoryGain(1, 'inventory_gain'),
  inventoryLoss(-1, 'inventory_loss'),
  damageOut(-1, 'damage_out');

  const StockMovementType(this.sign, this.dbValue);

  /// +1 pour une entree, -1 pour une sortie.
  final int sign;

  /// Valeur stockee en base (stable, lisible dans SQLite).
  final String dbValue;

  bool get isEntry => sign > 0;

  /// Les ajustements et pertes exigent un motif explicite.
  bool get requiresReason =>
      this == adjustmentIn ||
      this == adjustmentOut ||
      this == damageOut ||
      this == inventoryLoss ||
      this == inventoryGain;

  static StockMovementType fromDb(String value) {
    return StockMovementType.values.firstWhere(
      (type) => type.dbValue == value,
      orElse: () => StockMovementType.adjustmentIn,
    );
  }
}

/// Ligne du grand livre de stock, telle qu'affichee dans l'historique.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.variantId,
    required this.type,
    required this.qtyDeltaMilli,
    required this.occurredAt,
    this.variantLabel,
    this.unitSymbol,
    this.reason,
    this.note,
    this.referenceType,
    this.referenceId,
    this.unitCostCentimes,
  });

  final String id;
  final String productId;
  final String productName;
  final String variantId;
  final String? variantLabel;
  final String? unitSymbol;
  final StockMovementType type;
  final int qtyDeltaMilli;
  final DateTime occurredAt;
  final String? reason;
  final String? note;
  final String? referenceType;
  final String? referenceId;

  /// Cout unitaire a l'entree (renseigne pour les receptions d'achat).
  final int? unitCostCentimes;

  bool get isEntry => qtyDeltaMilli > 0;
}

/// Contexte minimal d'une variante pour valider un mouvement de stock.
class VariantContext {
  const VariantContext({
    required this.variantId,
    required this.productId,
    required this.productName,
    required this.trackStock,
    required this.stockMilli,
    this.unitSymbol,
  });

  final String variantId;
  final String productId;
  final String productName;
  final bool trackStock;
  final int stockMilli;
  final String? unitSymbol;
}

/// Ecart entre le stock en cache et la somme des mouvements.
///
/// Un ecart non nul signale un bug ou une ecriture hors transaction : c'est le
/// controle de coherence utilise par les tests et l'ecran de diagnostic.
class StockReconciliation {
  const StockReconciliation({
    required this.variantId,
    required this.productName,
    required this.variantLabel,
    required this.cachedMilli,
    required this.ledgerMilli,
  });

  final String variantId;
  final String productName;
  final String? variantLabel;
  final int cachedMilli;
  final int ledgerMilli;

  int get differenceMilli => cachedMilli - ledgerMilli;
  bool get isConsistent => differenceMilli == 0;
}
