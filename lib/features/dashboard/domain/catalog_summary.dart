/// Indicateurs du tableau de bord qui peuvent etre calcules des maintenant
/// (catalogue et stock). Les indicateurs de ventes arrivent en phase 4 : ils ne
/// sont pas affiches tant que la table `sales` n'existe pas, pour ne jamais
/// montrer un « 0 » trompeur.
final class CatalogSummary {
  const CatalogSummary({
    required this.productCount,
    required this.stockValueCentimes,
    required this.outOfStockCount,
    required this.lowStockCount,
    required this.turnoverCentimes,
    required this.collectedCentimes,
    required this.receivablesCentimes,
    required this.grossMarginCentimes,
    required this.supplierDebtCentimes,
  });

  const CatalogSummary.empty()
    : productCount = 0,
      stockValueCentimes = 0,
      outOfStockCount = 0,
      lowStockCount = 0,
      turnoverCentimes = 0,
      collectedCentimes = 0,
      receivablesCentimes = 0,
      grossMarginCentimes = 0,
      supplierDebtCentimes = 0;

  final int productCount;
  final int stockValueCentimes;
  final int outOfStockCount;
  final int lowStockCount;
  final int turnoverCentimes;
  final int collectedCentimes;
  final int receivablesCentimes;
  final int grossMarginCentimes;
  final int supplierDebtCentimes;

  bool get isEmpty => productCount == 0;
}
