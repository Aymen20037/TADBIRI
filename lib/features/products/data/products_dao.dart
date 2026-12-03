import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/catalog_tables.dart';
import '../../../core/database/tables/reference_tables.dart';
import '../domain/product.dart';

part 'products_dao.g.dart';

/// Acces au catalogue : produits, variantes, categories, unites.
///
/// Le DAO expose des intentions metier (creer un produit, archiver...) et
/// retourne des entites du domaine : aucun type Drift ne remonte vers l'UI.
@DriftAccessor(tables: [Products, ProductVariants, Categories, Units])
class ProductsDao extends DatabaseAccessor<AppDatabase>
    with _$ProductsDaoMixin {
  ProductsDao(super.db);

  static const Uuid _uuid = Uuid();

  // --- Lecture -------------------------------------------------------------

  Future<List<Product>> search({
    String? query,
    String? categoryId,
    ProductStockFilter filter = ProductStockFilter.all,
    bool includeArchived = false,
    int limit = 500,
  }) async {
    final statement = select(products);
    if (!includeArchived) {
      statement.where((t) => t.deletedAt.isNull());
    }
    if (categoryId != null) {
      statement.where((t) => t.categoryId.equals(categoryId));
    }
    final trimmed = query?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final term = '%$trimmed%';
      statement.where(
        (t) =>
            t.name.like(term) |
            t.nameAr.like(term) |
            t.sku.like(term) |
            t.barcode.like(term),
      );
    }
    statement
      ..orderBy([(t) => OrderingTerm.asc(t.name)])
      ..limit(limit);

    final rows = await statement.get();
    final mapped = await _mapProducts(rows);

    return switch (filter) {
      ProductStockFilter.all => mapped,
      ProductStockFilter.lowStock =>
        mapped.where((product) => product.isLowStock).toList(),
      ProductStockFilter.outOfStock =>
        mapped.where((product) => product.isOutOfStock).toList(),
    };
  }

  Future<Product?> findById(String id) async {
    final row = await (select(
      products,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    final mapped = await _mapProducts([row]);
    return mapped.isEmpty ? null : mapped.first;
  }

  Future<Product?> findByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final byProduct =
        await (select(products)
              ..where((t) => t.barcode.equals(trimmed))
              ..limit(1))
            .getSingleOrNull();
    if (byProduct != null) {
      return findById(byProduct.id);
    }
    final byVariant =
        await (select(productVariants)
              ..where((t) => t.barcode.equals(trimmed))
              ..limit(1))
            .getSingleOrNull();
    if (byVariant == null) {
      return null;
    }
    return findById(byVariant.productId);
  }

  Future<List<Category>> listCategories() async {
    final rows =
        await (select(categories)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    final counts = <String, int>{};
    final productRows = await (select(
      products,
    )..where((t) => t.deletedAt.isNull() & t.categoryId.isNotNull())).get();
    for (final product in productRows) {
      final id = product.categoryId!;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return rows
        .map(
          (row) => Category(
            id: row.id,
            name: row.name,
            nameAr: row.nameAr,
            productCount: counts[row.id] ?? 0,
          ),
        )
        .toList();
  }

  Future<List<Unit>> listUnits() async {
    final rows =
        await (select(units)
              ..where((t) => t.isActive.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
    return rows
        .map(
          (row) => Unit(
            id: row.id,
            code: row.code,
            nameFr: row.nameFr,
            nameAr: row.nameAr,
            symbol: row.symbol,
            allowsDecimals: row.allowsDecimals,
          ),
        )
        .toList();
  }

  /// Verifie qu'un code-barres n'est pas deja utilise (produit ou variante).
  ///
  /// Renvoie le nom du produit en conflit, ou null si le code est libre.
  Future<String?> barcodeConflict(
    String barcode, {
    String? excludeProductId,
  }) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final product =
        await (select(products)
              ..where((t) => t.barcode.equals(trimmed))
              ..limit(1))
            .getSingleOrNull();
    if (product != null && product.id != excludeProductId) {
      return product.name;
    }
    final variant =
        await (select(productVariants)
              ..where((t) => t.barcode.equals(trimmed))
              ..limit(1))
            .getSingleOrNull();
    if (variant != null && variant.productId != excludeProductId) {
      final owner = await (select(
        products,
      )..where((t) => t.id.equals(variant.productId))).getSingleOrNull();
      return owner?.name ?? variant.productId;
    }
    return null;
  }

  Future<bool> skuExists(String sku, {String? excludeProductId}) async {
    final trimmed = sku.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final row =
        await (select(products)
              ..where((t) => t.sku.equals(trimmed))
              ..limit(1))
            .getSingleOrNull();
    return row != null && row.id != excludeProductId;
  }

  // --- Ecriture ------------------------------------------------------------

  Future<String> createProduct({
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
    int costAvgCentimes = 0,
    int minStockMilli = 0,
    bool trackStock = true,
    String? imagePath,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final productId = _uuid.v7();
    final variantId = _uuid.v7();

    await transaction(() async {
      await into(products).insert(
        ProductsCompanion.insert(
          id: productId,
          name: name.trim(),
          unitId: unitId,
          priceRetailCentimes: Value(priceRetailCentimes),
          nameAr: Value(_emptyToNull(nameAr)),
          description: Value(_emptyToNull(description)),
          categoryId: Value(categoryId),
          barcode: Value(_emptyToNull(barcode)),
          barcodeCarton: Value(_emptyToNull(barcodeCarton)),
          unitsPerCarton: Value(unitsPerCarton),
          priceSemiWholesaleCentimes: Value(priceSemiWholesaleCentimes),
          priceWholesaleCentimes: Value(priceWholesaleCentimes),
          priceCartonCentimes: Value(priceCartonCentimes),
          costAvgCentimes: Value(costAvgCentimes),
          minStockMilli: Value(minStockMilli),
          trackStock: Value(trackStock),
          imagePath: Value(imagePath),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      // Chaque produit possede une variante par defaut : le stock a un seul
      // chemin de code, avec ou sans variantes visibles (ADR-09).
      await into(productVariants).insert(
        ProductVariantsCompanion.insert(
          id: variantId,
          productId: productId,
          isDefault: const Value(true),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });

    return productId;
  }

  Future<void> updateProduct({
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
    await (update(products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(
        name: Value(name.trim()),
        nameAr: Value(_emptyToNull(nameAr)),
        description: Value(_emptyToNull(description)),
        unitId: Value(unitId),
        categoryId: Value(categoryId),
        barcode: Value(_emptyToNull(barcode)),
        barcodeCarton: Value(_emptyToNull(barcodeCarton)),
        unitsPerCarton: Value(unitsPerCarton),
        priceRetailCentimes: Value(priceRetailCentimes),
        priceSemiWholesaleCentimes: Value(priceSemiWholesaleCentimes),
        priceWholesaleCentimes: Value(priceWholesaleCentimes),
        priceCartonCentimes: Value(priceCartonCentimes),
        minStockMilli: minStockMilli == null
            ? const Value.absent()
            : Value(minStockMilli),
        trackStock: trackStock == null
            ? const Value.absent()
            : Value(trackStock),
        imagePath: clearImage ? const Value(null) : Value(imagePath),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    if (imagePath != null) {
      await (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(imagePath: Value(imagePath)),
      );
    }
  }

  /// Met a jour le CUMP du produit (appele dans la transaction de reception).
  Future<void> updateCost(String productId, int costCentimes) {
    return (update(products)..where((t) => t.id.equals(productId))).write(
      ProductsCompanion(
        costAvgCentimes: Value(costCentimes),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// Archive (suppression logique) : un produit deja utilise dans des ventes ne
  /// doit jamais disparaitre de l'historique.
  Future<void> archiveProduct(String id) async {
    await (update(products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
        isActive: const Value(false),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// Ajoute une variante (taille, couleur, format) a un produit existant.
  Future<String> createVariant({
    required String productId,
    String? label,
    String? size,
    String? color,
    String? barcode,
    String? sku,
  }) async {
    final id = _uuid.v7();
    final now = DateTime.now().millisecondsSinceEpoch;
    final positionRow = await customSelect(
      'SELECT COALESCE(MAX(position), 0) AS p FROM product_variants '
      'WHERE product_id = ?',
      variables: [Variable<String>(productId)],
      readsFrom: {productVariants},
    ).getSingle();
    await into(productVariants).insert(
      ProductVariantsCompanion.insert(
        id: id,
        productId: productId,
        label: Value(_emptyToNull(label)),
        size: Value(_emptyToNull(size)),
        color: Value(_emptyToNull(color)),
        barcode: Value(_emptyToNull(barcode)),
        sku: Value(_emptyToNull(sku)),
        position: Value(positionRow.read<int>('p') + 1),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<String> createCategory({required String name, String? nameAr}) async {
    final id = _uuid.v7();
    await into(categories).insert(
      CategoriesCompanion.insert(
        id: id,
        name: name.trim(),
        nameAr: Value(_emptyToNull(nameAr)),
      ),
    );
    return id;
  }

  Future<void> renameCategory({
    required String id,
    required String name,
    String? nameAr,
  }) async {
    await (update(categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        nameAr: Value(_emptyToNull(nameAr)),
      ),
    );
  }

  Future<void> archiveCategory(String id) async {
    await (update(categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
        isActive: const Value(false),
      ),
    );
  }

  Future<String> createUnit({
    required String code,
    required String nameFr,
    required String symbol,
    String? nameAr,
    bool allowsDecimals = false,
  }) async {
    final id = _uuid.v7();
    final maxPosition = await customSelect(
      'SELECT COALESCE(MAX(position), 0) AS p FROM units',
      readsFrom: {units},
    ).getSingle();
    await into(units).insert(
      UnitsCompanion.insert(
        id: id,
        code: code.trim(),
        nameFr: nameFr.trim(),
        nameAr: Value(_emptyToNull(nameAr)),
        symbol: symbol.trim(),
        allowsDecimals: Value(allowsDecimals),
        position: Value(maxPosition.read<int>('p') + 1),
      ),
    );
    return id;
  }

  Future<int> productCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS c FROM products WHERE deleted_at IS NULL',
      readsFrom: {products},
    ).getSingle();
    return row.read<int>('c');
  }

  // --- Mapping -------------------------------------------------------------

  Future<List<Product>> _mapProducts(List<ProductRow> rows) async {
    if (rows.isEmpty) {
      return const [];
    }
    final ids = rows.map((row) => row.id).toList();
    final variantRows =
        await (select(productVariants)
              ..where((t) => t.productId.isIn(ids))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();

    final categoryRows = await select(categories).get();
    final categoryNames = {for (final row in categoryRows) row.id: row.name};

    final unitRows = await select(units).get();
    final unitSymbols = {for (final row in unitRows) row.id: row.symbol};
    final unitAllowsDecimals = {
      for (final row in unitRows) row.id: row.allowsDecimals,
    };

    final variantsByProduct = <String, List<ProductVariant>>{};
    for (final variant in variantRows) {
      variantsByProduct
          .putIfAbsent(variant.productId, () => [])
          .add(
            ProductVariant(
              id: variant.id,
              productId: variant.productId,
              label: variant.label,
              barcode: variant.barcode,
              size: variant.size,
              color: variant.color,
              sku: variant.sku,
              stockMilli: variant.stockMilli,
              isDefault: variant.isDefault,
            ),
          );
    }

    return rows
        .map(
          (row) => Product(
            id: row.id,
            name: row.name,
            nameAr: row.nameAr,
            description: row.description,
            categoryId: row.categoryId,
            categoryName: row.categoryId == null
                ? null
                : categoryNames[row.categoryId],
            unitId: row.unitId,
            unitSymbol: unitSymbols[row.unitId] ?? '',
            allowsDecimals: unitAllowsDecimals[row.unitId] ?? true,
            barcode: row.barcode,
            barcodeCarton: row.barcodeCarton,
            unitsPerCarton: row.unitsPerCarton,
            priceRetailCentimes: row.priceRetailCentimes,
            priceSemiWholesaleCentimes: row.priceSemiWholesaleCentimes,
            priceWholesaleCentimes: row.priceWholesaleCentimes,
            priceCartonCentimes: row.priceCartonCentimes,
            costAvgCentimes: row.costAvgCentimes,
            minStockMilli: row.minStockMilli,
            trackStock: row.trackStock,
            imagePath: row.imagePath,
            isActive: row.isActive,
            variants: variantsByProduct[row.id] ?? const [],
          ),
        )
        .toList();
  }

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
