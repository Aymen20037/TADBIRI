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
  });

  const CatalogSummary.empty()
    : productCount = 0,
      stockValueCentimes = 0,
      outOfStockCount = 0,
      lowStockCount = 0;

  final int productCount;
  final int stockValueCentimes;
  final int outOfStockCount;
  final int lowStockCount;

  bool get isEmpty => productCount == 0;
}
