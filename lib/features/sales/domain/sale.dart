import '../../../core/values/money.dart';
import '../../../core/values/price_tier.dart';
import '../../../core/values/rounding.dart';

/// Ligne utilisee pour le calcul des totaux (panier ou enregistrement).
class SaleTotalsLine {
  const SaleTotalsLine({
    required this.qtyMilli,
    required this.unitPriceCentimes,
    required this.costUnitCentimes,
    this.discountCentimes = 0,
    this.taxRateBp = 0,
  });

  final int qtyMilli;
  final int unitPriceCentimes;
  final int costUnitCentimes;
  final int discountCentimes;
  final int taxRateBp;
}

/// Totaux d'une vente, calcules **une seule fois** et reutilises par le panier
/// et par le service d'enregistrement : les deux ne peuvent pas divergender.
class SaleTotals {
  const SaleTotals({
    required this.subtotalCentimes,
    required this.discountCentimes,
    required this.taxCentimes,
    required this.totalCentimes,
    required this.costTotalCentimes,
    required this.lineTotals,
    required this.lineDiscounts,
  });

  final int subtotalCentimes;
  final int discountCentimes;
  final int taxCentimes;
  final int totalCentimes;
  final int costTotalCentimes;
  final List<int> lineTotals;
  final List<int> lineDiscounts;

  factory SaleTotals.compute({
    required List<SaleTotalsLine> lines,
    String? discountType,
    int? discountValue,
  }) {
    final lineTotals = <int>[];
    final lineDiscounts = <int>[];
    var subtotal = 0;
    var costTotal = 0;

    for (final line in lines) {
      final gross = divideRoundInt(
        line.qtyMilli * line.unitPriceCentimes,
        1000,
      );
      final discount = line.discountCentimes.clamp(0, gross);
      final lineTotal = gross - discount;
      lineTotals.add(lineTotal);
      lineDiscounts.add(discount);
      subtotal += lineTotal;
      costTotal += divideRoundInt(line.qtyMilli * line.costUnitCentimes, 1000);
    }

    final discount = _discountFor(discountType, discountValue, subtotal);
    final total = subtotal - discount;

    var taxBeforeDiscount = 0;
    for (var i = 0; i < lines.length; i++) {
      final rate = lines[i].taxRateBp;
      if (rate <= 0) {
        continue;
      }
      final lineTotal = lineTotals[i];
      final net = divideRoundInt(lineTotal * 10000, 10000 + rate);
      taxBeforeDiscount += lineTotal - net;
    }
    final tax = subtotal == 0
        ? 0
        : divideRoundInt(taxBeforeDiscount * total, subtotal);

    return SaleTotals(
      subtotalCentimes: subtotal,
      discountCentimes: discount,
      taxCentimes: tax,
      totalCentimes: total,
      costTotalCentimes: costTotal,
      lineTotals: lineTotals,
      lineDiscounts: lineDiscounts,
    );
  }

  static int _discountFor(String? type, int? value, int subtotal) {
    if (type == null || value == null || value <= 0 || subtotal <= 0) {
      return 0;
    }
    final amount = switch (type) {
      'percent' => divideRoundInt(subtotal * value, 10000),
      'amount' => value,
      _ => 0,
    };
    return amount.clamp(0, subtotal);
  }
}

/// Statut d'une vente. Le brouillon n'existe pas en base : un panier vit en
/// memoire jusqu'a validation, ce qui evite des ventes fantomes.
enum SaleStatus {
  validated('validated'),
  cancelled('cancelled');

  const SaleStatus(this.dbValue);

  final String dbValue;

  static SaleStatus fromDb(String value) => SaleStatus.values.firstWhere(
    (status) => status.dbValue == value,
    orElse: () => SaleStatus.validated,
  );
}

/// Ligne d'une vente, avec ses valeurs figees au moment de la validation.
class SaleItem {
  const SaleItem({
    required this.id,
    required this.productId,
    required this.variantId,
    required this.productName,
    required this.qtyMilli,
    required this.unitPriceCentimes,
    required this.lineTotalCentimes,
    required this.discountCentimes,
    required this.costUnitCentimes,
    this.unitSymbol,
  });

  final String id;
  final String productId;
  final String variantId;
  final String productName;
  final String? unitSymbol;
  final int qtyMilli;
  final int unitPriceCentimes;
  final int discountCentimes;
  final int lineTotalCentimes;
  final int costUnitCentimes;

  Money get unitPrice => Money(unitPriceCentimes);
  Money get lineTotal => Money(lineTotalCentimes);
  Money get lineCost => Money(costUnitCentimes);
}

/// Vente validee (ou annulee).
class Sale {
  const Sale({
    required this.id,
    required this.number,
    required this.status,
    required this.priceTier,
    required this.subtotalCentimes,
    required this.discountCentimes,
    required this.taxCentimes,
    required this.totalCentimes,
    required this.costTotalCentimes,
    required this.paidCentimes,
    required this.dueCentimes,
    required this.soldAt,
    required this.items,
    this.customerId,
    this.customerName,
    this.note,
    this.cancelReason,
    this.cancelledAt,
  });

  final String id;
  final String number;
  final SaleStatus status;
  final PriceTier priceTier;
  final String? customerId;
  final String? customerName;
  final int subtotalCentimes;
  final int discountCentimes;
  final int taxCentimes;
  final int totalCentimes;
  final int costTotalCentimes;
  final int paidCentimes;
  final int dueCentimes;
  final DateTime soldAt;
  final String? note;
  final List<SaleItem> items;
  final String? cancelReason;
  final DateTime? cancelledAt;

  Money get total => Money(totalCentimes);
  Money get paid => Money(paidCentimes);
  Money get due => Money(dueCentimes);
  Money get discount => Money(discountCentimes);
  Money get tax => Money(taxCentimes);

  /// Benefice brut estime : total HT theorique moins cout des marchandises.
  /// (La TVA collectee n'est pas un revenu.)
  Money get grossProfit =>
      Money(totalCentimes - taxCentimes - costTotalCentimes);

  bool get isCredit => dueCentimes > 0;
  bool get isCancelled => status == SaleStatus.cancelled;
  int get itemCount => items.length;
  int get unitsMilli => items.fold<int>(0, (sum, item) => sum + item.qtyMilli);
}
