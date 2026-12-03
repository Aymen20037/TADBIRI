import '../../../core/values/money.dart';
import '../../../core/values/price_tier.dart';

/// Client du commerce.
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.priceTier,
    required this.creditLimitCentimes,
    required this.balanceCentimes,
    this.nameAr,
    this.phone,
    this.email,
    this.address,
    this.city,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final PriceTier priceTier;
  final int creditLimitCentimes;

  /// Solde restant du (ventes validees non soldees). Calcule, jamais stocke.
  final int balanceCentimes;

  Money get balance => Money(balanceCentimes);
  Money get creditLimit => Money(creditLimitCentimes);

  /// Limite de credit depassee (0 = pas de limite).
  bool get isOverLimit =>
      creditLimitCentimes > 0 && balanceCentimes > creditLimitCentimes;

  String displayName({required bool arabic}) {
    if (arabic && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    return name;
  }
}

/// Fournisseur.
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    required this.balanceCentimes,
    this.nameAr,
    this.companyName,
    this.phone,
    this.email,
    this.address,
    this.city,
    this.ice,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? companyName;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final String? ice;

  /// Solde fournisseur : dette positive, avance versee negative.
  final int balanceCentimes;

  Money get balance => Money(balanceCentimes);

  String displayName({required bool arabic}) {
    if (arabic && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    return name;
  }
}
