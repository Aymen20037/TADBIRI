import '../../../core/values/money.dart';

/// Statut d'un achat.
enum PurchaseStatus {
  ordered('ordered'),
  partiallyReceived('partially_received'),
  received('received'),
  cancelled('cancelled');

  const PurchaseStatus(this.dbValue);

  final String dbValue;

  static PurchaseStatus fromDb(String value) =>
      PurchaseStatus.values.firstWhere(
        (status) => status.dbValue == value,
        orElse: () => PurchaseStatus.ordered,
      );

  bool get isCancelled => this == PurchaseStatus.cancelled;
  bool get canReceive =>
      this == PurchaseStatus.ordered ||
      this == PurchaseStatus.partiallyReceived;
}

class PurchaseItem {
  const PurchaseItem({
    required this.id,
    required this.productId,
    required this.variantId,
    required this.productName,
    required this.qtyOrderedMilli,
    required this.qtyReceivedMilli,
    required this.unitCostCentimes,
    required this.lineTotalCentimes,
    this.unitSymbol,
  });

  final String id;
  final String productId;
  final String variantId;
  final String productName;
  final String? unitSymbol;
  final int qtyOrderedMilli;
  final int qtyReceivedMilli;
  final int unitCostCentimes;
  final int lineTotalCentimes;

  Money get unitCost => Money(unitCostCentimes);
  Money get lineTotal => Money(lineTotalCentimes);

  int get remainingMilli => qtyOrderedMilli - qtyReceivedMilli;
  bool get isFullyReceived => qtyReceivedMilli >= qtyOrderedMilli;
}

class Purchase {
  const Purchase({
    required this.id,
    required this.number,
    required this.status,
    required this.subtotalCentimes,
    required this.discountCentimes,
    required this.totalCentimes,
    required this.receivedTotalCentimes,
    required this.paidCentimes,
    required this.dueCentimes,
    required this.orderedAt,
    required this.items,
    this.supplierId,
    this.supplierName,
    this.receivedAt,
    this.note,
  });

  final String id;
  final String number;
  final PurchaseStatus status;
  final String? supplierId;
  final String? supplierName;
  final int subtotalCentimes;
  final int discountCentimes;
  final int totalCentimes;
  final int receivedTotalCentimes;
  final int paidCentimes;
  final int dueCentimes;
  final DateTime orderedAt;
  final DateTime? receivedAt;
  final String? note;
  final List<PurchaseItem> items;

  Money get total => Money(totalCentimes);
  Money get receivedTotal => Money(receivedTotalCentimes);
  Money get paid => Money(paidCentimes);
  Money get due => Money(dueCentimes);
  Money get discount => Money(discountCentimes);

  /// Impact signe sur le solde fournisseur : positif = dette, negatif = avance.
  int get supplierBalanceCentimes => receivedTotalCentimes - paidCentimes;

  bool get hasPendingLines => items.any((item) => !item.isFullyReceived);

  int get receivedUnitsMilli =>
      items.fold<int>(0, (sum, item) => sum + item.qtyReceivedMilli);
}
