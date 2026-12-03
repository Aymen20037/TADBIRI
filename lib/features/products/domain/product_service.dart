import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/values/quantity.dart';
import '../data/products_dao.dart';
import '../domain/product.dart';
import '../../inventory/domain/stock_movement.dart';
import '../../inventory/domain/stock_service.dart';

/// Regles metier du catalogue : validation, unicite des codes-barres, creation
/// du produit avec sa variante par defaut et, si demande, son stock initial.
class ProductService {
  ProductService({
    required AppDatabase database,
    required ProductsDao productsDao,
    required StockService stockService,
    required AuditDao auditDao,
    String? userId,
  }) : _database = database,
       _productsDao = productsDao,
       _stockService = stockService,
       _auditDao = auditDao,
       _userId = userId;

  final AppDatabase _database;
  final ProductsDao _productsDao;
  final StockService _stockService;
  final AuditDao _auditDao;
  final String? _userId;

  Future<List<Product>> search({
    String? query,
    String? categoryId,
    ProductStockFilter filter = ProductStockFilter.all,
  }) {
    return _productsDao.search(
      query: query,
      categoryId: categoryId,
      filter: filter,
    );
  }

  Future<Product?> findById(String id) => _productsDao.findById(id);

  Future<Product?> findByBarcode(String barcode) =>
      _productsDao.findByBarcode(barcode);

  Future<String> create({
    required String name,
    required String unitId,
    required int priceRetailCentimes,
    String? nameAr,
    String? description,
    String? categoryId,
    String? barcode,
    String? barcodeCarton,
    int? unitsPerCarton,
    int? priceSemiWholesaleCentimes,
    int? priceWholesaleCentimes,
    int? priceCartonCentimes,
    int minStockMilli = 0,
    bool trackStock = true,
    String? imagePath,
    Quantity? openingStock,
    int? openingUnitCostCentimes,
  }) async {
    await _validate(
      name: name,
      priceRetailCentimes: priceRetailCentimes,
      priceSemiWholesaleCentimes: priceSemiWholesaleCentimes,
      priceWholesaleCentimes: priceWholesaleCentimes,
      priceCartonCentimes: priceCartonCentimes,
      unitsPerCarton: unitsPerCarton,
    );

    final conflict = await _productsDao.barcodeConflict(barcode ?? '');
    if (conflict != null) {
      throw ConflictFailure(
        ConflictReason.duplicateBarcode,
        'Code-barres deja utilise par "$conflict"',
      );
    }

    return _database.transaction(() async {
      final productId = await _productsDao.createProduct(
        name: name,
        nameAr: nameAr,
        description: description,
        categoryId: categoryId,
        unitId: unitId,
        barcode: barcode,
        barcodeCarton: barcodeCarton,
        unitsPerCarton: unitsPerCarton,
        priceRetailCentimes: priceRetailCentimes,
        priceSemiWholesaleCentimes: priceSemiWholesaleCentimes,
        priceWholesaleCentimes: priceWholesaleCentimes,
        priceCartonCentimes: priceCartonCentimes,
        minStockMilli: minStockMilli,
        trackStock: trackStock,
        imagePath: imagePath,
      );

      if (trackStock && openingStock != null && openingStock.milli > 0) {
        final product = await _productsDao.findById(productId);
        final variant = product?.defaultVariant;
        if (variant != null) {
          await _stockService.applyMovement(
            variantId: variant.id,
            type: StockMovementType.opening,
            quantity: openingStock,
            reason: 'Stock initial',
            unitCostCentimes: openingUnitCostCentimes,
          );
        }
      }

      // Le cout d'achat initial devient le CUMP de depart. Sans cela, le stock
      // serait valorise a zero et la marge apparaitrait a 100 %.
      if (openingUnitCostCentimes != null && openingUnitCostCentimes >= 0) {
        await _productsDao.updateCost(productId, openingUnitCostCentimes);
      }

      await _auditDao.record(
        action: 'product.created',
        userId: _userId,
        entityType: 'product',
        entityId: productId,
        afterJson: '{"name":"$name"}',
      );
      return productId;
    });
  }

  Future<void> update({
    required String id,
    required String name,
    required String unitId,
    required int priceRetailCentimes,
    String? nameAr,
    String? description,
    String? categoryId,
    String? barcode,
    String? barcodeCarton,
    int? unitsPerCarton,
    int? priceSemiWholesaleCentimes,
    int? priceWholesaleCentimes,
    int? priceCartonCentimes,
    int? minStockMilli,
    bool? trackStock,
    String? imagePath,
    bool clearImage = false,
  }) async {
    await _validate(
      name: name,
      priceRetailCentimes: priceRetailCentimes,
      priceSemiWholesaleCentimes: priceSemiWholesaleCentimes,
      priceWholesaleCentimes: priceWholesaleCentimes,
      priceCartonCentimes: priceCartonCentimes,
      unitsPerCarton: unitsPerCarton,
    );

    final conflict = await _productsDao.barcodeConflict(
      barcode ?? '',
      excludeProductId: id,
    );
    if (conflict != null) {
      throw ConflictFailure(
        ConflictReason.duplicateBarcode,
        'Code-barres deja utilise par "$conflict"',
      );
    }

    await _productsDao.updateProduct(
      id: id,
      name: name,
      nameAr: nameAr,
      description: description,
      categoryId: categoryId,
      unitId: unitId,
      barcode: barcode,
      barcodeCarton: barcodeCarton,
      unitsPerCarton: unitsPerCarton,
      priceRetailCentimes: priceRetailCentimes,
      priceSemiWholesaleCentimes: priceSemiWholesaleCentimes,
      priceWholesaleCentimes: priceWholesaleCentimes,
      priceCartonCentimes: priceCartonCentimes,
      minStockMilli: minStockMilli,
      trackStock: trackStock,
      imagePath: imagePath,
      clearImage: clearImage,
    );

    await _auditDao.record(
      action: 'product.updated',
      userId: _userId,
      entityType: 'product',
      entityId: id,
      afterJson: '{"name":"$name","price_retail":$priceRetailCentimes}',
    );
  }

  /// Archive un produit (suppression logique). Un produit utilise dans une vente
  /// ne doit jamais disparaitre de l'historique.
  Future<void> archive(String id) async {
    await _productsDao.archiveProduct(id);
    await _auditDao.record(
      action: 'product.archived',
      userId: _userId,
      entityType: 'product',
      entityId: id,
    );
  }

  /// Ajoute une variante (taille, couleur, format) avec, si besoin, son stock.
  Future<String> addVariant({
    required String productId,
    String? label,
    String? size,
    String? color,
    String? barcode,
    Quantity? openingStock,
  }) async {
    final conflict = await _productsDao.barcodeConflict(
      barcode ?? '',
      excludeProductId: productId,
    );
    if (conflict != null) {
      throw ConflictFailure(
        ConflictReason.duplicateBarcode,
        'Code-barres deja utilise par "$conflict"',
      );
    }

    return _database.transaction(() async {
      final variantId = await _productsDao.createVariant(
        productId: productId,
        label: label,
        size: size,
        color: color,
        barcode: barcode,
      );
      if (openingStock != null && openingStock.milli > 0) {
        await _stockService.applyMovement(
          variantId: variantId,
          type: StockMovementType.opening,
          quantity: openingStock,
          reason: 'Stock initial variante',
        );
      }
      await _auditDao.record(
        action: 'product.variant_added',
        userId: _userId,
        entityType: 'product',
        entityId: productId,
        afterJson: '{"variant":"$variantId"}',
      );
      return variantId;
    });
  }

  Future<void> _validate({
    required String name,
    required int priceRetailCentimes,
    int? priceSemiWholesaleCentimes,
    int? priceWholesaleCentimes,
    int? priceCartonCentimes,
    int? unitsPerCarton,
  }) async {
    if (name.trim().isEmpty) {
      throw ValidationFailure(
        ValidationField.name,
        'Le nom du produit est obligatoire',
      );
    }
    for (final price in [
      priceRetailCentimes,
      priceSemiWholesaleCentimes,
      priceWholesaleCentimes,
      priceCartonCentimes,
    ]) {
      if (price != null && price < 0) {
        throw ValidationFailure(
          ValidationField.price,
          'Un prix ne peut pas etre negatif',
        );
      }
    }
    if (unitsPerCarton != null && unitsPerCarton <= 0) {
      throw ValidationFailure(
        ValidationField.quantity,
        'Le nombre d unites par carton doit etre superieur a zero',
      );
    }
  }
}
