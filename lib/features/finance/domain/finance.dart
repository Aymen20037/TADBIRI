final class CashSessionSummary {
  const CashSessionSummary({
    required this.id,
    required this.number,
    required this.openedAt,
    required this.openingCentimes,
    required this.movementCentimes,
    required this.status,
    this.closedAt,
    this.countedClosingCentimes,
    this.expectedClosingCentimes,
    this.differenceCentimes,
    this.note,
  });

  final String id;
  final String number;
  final DateTime openedAt;
  final DateTime? closedAt;
  final int openingCentimes;
  final int movementCentimes;
  final int? countedClosingCentimes;
  final int? expectedClosingCentimes;
  final int? differenceCentimes;
  final String status;
  final String? note;

  int get expectedNowCentimes => openingCentimes + movementCentimes;
  bool get isOpen => status == 'open';
}

final class ExpenseSummary {
  const ExpenseSummary({
    required this.id,
    required this.number,
    required this.categoryId,
    required this.categoryName,
    required this.amountCentimes,
    required this.expenseDate,
    required this.methodName,
    this.description,
  });

  final String id;
  final String number;
  final String categoryId;
  final String categoryName;
  final int amountCentimes;
  final int expenseDate;
  final String? methodName;
  final String? description;
}

final class ExpenseCategoryOption {
  const ExpenseCategoryOption(this.id, this.name);
  final String id;
  final String name;
}

final class FinanceOverview {
  const FinanceOverview({
    required this.salesCentimes,
    required this.purchasesCentimes,
    required this.expensesCentimes,
    required this.grossProfitCentimes,
    required this.receivablesCentimes,
    required this.payablesCentimes,
  });

  final int salesCentimes;
  final int purchasesCentimes;
  final int expensesCentimes;
  final int grossProfitCentimes;
  final int receivablesCentimes;
  final int payablesCentimes;
}

final class ProductPerformance {
  const ProductPerformance({
    required this.productId,
    required this.productName,
    required this.quantityMilli,
    required this.revenueCentimes,
    required this.marginCentimes,
  });
  final String productId;
  final String productName;
  final int quantityMilli;
  final int revenueCentimes;
  final int marginCentimes;
}
