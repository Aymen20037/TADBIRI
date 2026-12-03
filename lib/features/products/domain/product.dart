import '../../../core/values/money.dart';
import '../../../core/values/quantity.dart';

/// Produit du catalogue, tel que l'interface le manipule.
///
/// Entite volontairement independante de Drift : la presentation ne connait pas
/// la base de donnees. Les quantites restent en milli-unites et les montants en
/// centimes (aucun flottant).
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unitId,
    required this.unitSymbol,
    required this.priceRetailCentimes,
    required this.costAvgCentimes,
    required this.minStockMilli,
    required this.trackStock,
    required this.variants,
    this.nameAr,
    this.description,
    this.categoryId,
    this.categoryName,
    this.barcode,
    this.barcodeCarton,
    this.unitsPerCarton,
    this.priceSemiWholesaleCentimes,
    this.priceWholesaleCentimes,
    this.priceCartonCentimes,
    this.imagePath,
    this.isActive = true,
    this.allowsDecimals = true,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final String unitId;
  final String unitSymbol;
  final bool allowsDecimals;
  final String? barcode;
  final String? barcodeCarton;
  final int? unitsPerCarton;

  final int priceRetailCentimes;
  final int? priceSemiWholesaleCentimes;
  final int? priceWholesaleCentimes;
  final int? priceCartonCentimes;

  /// Cout unitaire moyen pondere, calcule a partir des receptions d'achat.
  final int costAvgCentimes;

  final int minStockMilli;
  final bool trackStock;
  final String? imagePath;
  final bool isActive;
  final List<ProductVariant> variants;

  Money get retailPrice => Money(priceRetailCentimes);
  Money get cost => Money(costAvgCentimes);
  Quantity get minStock => Quantity(minStockMilli);

  int get totalStockMilli =>
      variants.fold<int>(0, (sum, variant) => sum + variant.stockMilli);

  Quantity get totalStock => Quantity(totalStockMilli);

  /// Rupture : plus rien en stock.
  bool get isOutOfStock => trackStock && totalStockMilli <= 0;

  /// Stock faible : strictement positif mais sous le seuil d'alerte configure.
  bool get isLowStock =>
      trackStock &&
      totalStockMilli > 0 &&
      minStockMilli > 0 &&
      totalStockMilli <= minStockMilli;

  bool get hasVariants =>
      variants.length > 1 || (variants.isNotEmpty && !variants.first.isDefault);

  ProductVariant? get defaultVariant {
    if (variants.isEmpty) {
      return null;
    }
    for (final variant in variants) {
      if (variant.isDefault) {
        return variant;
      }
    }
    return variants.first;
  }

  /// Nom affiche selon la langue, avec repli sur l'autre langue.
  String displayName({required bool arabic}) {
    if (arabic) {
      return nameAr?.isNotEmpty == true ? nameAr! : name;
    }
    return name;
  }

  /// Valeur du stock de ce produit au CUMP.
  Money get stockValue =>
      Money((totalStockMilli * costAvgCentimes / 1000).round());
}

/// Variante d'un produit : c'est elle qui porte le stock.
class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.productId,
    required this.stockMilli,
    required this.isDefault,
    this.label,
    this.barcode,
    this.size,
    this.color,
    this.sku,
  });

  final String id;
  final String productId;
  final String? label;
  final String? barcode;
  final String? size;
  final String? color;
  final String? sku;
  final int stockMilli;
  final bool isDefault;

  Quantity get stock => Quantity(stockMilli);

  /// Libelle lisible : etiquette saisie, sinon combinaison taille/couleur,
  /// sinon "Standard".
  String displayLabel(String standardLabel) {
    if (label != null && label!.isNotEmpty) {
      return label!;
    }
    final parts = [size, color].whereType<String>().where((p) => p.isNotEmpty);
    if (parts.isNotEmpty) {
      return parts.join(' / ');
    }
    return standardLabel;
  }
}

/// Categorie du catalogue.
class Category {
  const Category({
    required this.id,
    required this.name,
    this.nameAr,
    this.productCount = 0,
  });

  final String id;
  final String? nameAr;
  final String name;
  final int productCount;

  String displayName({required bool arabic}) {
    if (arabic && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    return name;
  }
}

/// Unite de mesure (piece, kilogramme, carton...).
class Unit {
  const Unit({
    required this.id,
    required this.code,
    required this.nameFr,
    required this.symbol,
    required this.allowsDecimals,
    this.nameAr,
  });

  final String id;
  final String code;
  final String nameFr;
  final String? nameAr;
  final String symbol;
  final bool allowsDecimals;

  String displayName({required bool arabic}) {
    if (arabic && nameAr != null && nameAr!.isNotEmpty) {
      return nameAr!;
    }
    return nameFr;
  }
}

/// Filtre rapide de la liste produits.
enum ProductStockFilter { all, lowStock, outOfStock }
