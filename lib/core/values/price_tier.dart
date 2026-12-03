/// Niveau de prix applique a une vente ou a un client.
///
/// Le prix effectif est porte par le produit ; ce niveau choisit simplement
/// laquelle des quatre colonnes de prix utiliser.
enum PriceTier {
  retail('retail'),
  semiWholesale('semi_wholesale'),
  wholesale('wholesale'),
  carton('carton');

  const PriceTier(this.dbValue);

  final String dbValue;

  static PriceTier fromDb(String? value) {
    return PriceTier.values.firstWhere(
      (tier) => tier.dbValue == value,
      orElse: () => PriceTier.retail,
    );
  }
}
