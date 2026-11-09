/// Vue d'une ligne d'inventaire telle que l'utilisateur la saisit.
class InventoryEntryView {
  const InventoryEntryView({
    required this.entryId,
    required this.variantId,
    required this.productName,
    required this.systemQtyMilli,
    this.variantLabel,
    this.unitSymbol,
    this.countedQtyMilli,
  });

  final String entryId;
  final String variantId;
  final String productName;
  final String? variantLabel;
  final String? unitSymbol;
  final int systemQtyMilli;
  final int? countedQtyMilli;

  bool get isCounted => countedQtyMilli != null;

  /// Ecart entre le compte et le theorique (positif = gain).
  int? get differenceMilli =>
      countedQtyMilli == null ? null : countedQtyMilli! - systemQtyMilli;
}

/// Session d'inventaire en cours.
class InventorySessionView {
  const InventorySessionView({
    required this.id,
    required this.number,
    required this.startedAt,
    required this.status,
    this.closedAt,
    this.entries = const [],
  });

  final String id;
  final String number;
  final DateTime startedAt;
  final DateTime? closedAt;
  final String status;
  final List<InventoryEntryView> entries;

  bool get isOpen => status == 'open';
  int get countedCount => entries.where((entry) => entry.isCounted).length;
}
