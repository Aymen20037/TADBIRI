import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../inventory/data/inventory_dao.dart';
import '../../inventory/data/stock_dao.dart';
import '../../inventory/domain/inventory.dart';
import '../../inventory/domain/inventory_service.dart';
import '../../inventory/domain/stock_movement.dart';
import '../../inventory/domain/stock_service.dart';
import '../data/products_dao.dart';
import '../domain/product.dart';
import '../domain/product_service.dart';

// --- Infrastructure -------------------------------------------------------

final Provider<ProductsDao> productsDaoProvider = Provider<ProductsDao>(
  (ref) => ProductsDao(ref.watch(appDatabaseProvider)),
);

final Provider<StockDao> stockDaoProvider = Provider<StockDao>(
  (ref) => StockDao(ref.watch(appDatabaseProvider)),
);

final Provider<InventoryDao> inventoryDaoProvider = Provider<InventoryDao>(
  (ref) => InventoryDao(ref.watch(appDatabaseProvider)),
);

final Provider<StockService> stockServiceProvider = Provider<StockService>(
  (ref) => StockService(
    database: ref.watch(appDatabaseProvider),
    stockDao: ref.watch(stockDaoProvider),
    auditDao: ref.watch(auditDaoProvider),
  ),
);

final Provider<ProductService> productServiceProvider =
    Provider<ProductService>(
      (ref) => ProductService(
        database: ref.watch(appDatabaseProvider),
        productsDao: ref.watch(productsDaoProvider),
        stockService: ref.watch(stockServiceProvider),
        auditDao: ref.watch(auditDaoProvider),
      ),
    );

final Provider<InventoryService> inventoryServiceProvider =
    Provider<InventoryService>(
      (ref) => InventoryService(
        database: ref.watch(appDatabaseProvider),
        inventoryDao: ref.watch(inventoryDaoProvider),
        stockService: ref.watch(stockServiceProvider),
        auditDao: ref.watch(auditDaoProvider),
      ),
    );

// --- Listes ---------------------------------------------------------------

final FutureProvider<List<Category>> categoriesProvider =
    FutureProvider<List<Category>>(
      (ref) => ref.watch(productsDaoProvider).listCategories(),
    );

final FutureProvider<List<Unit>> unitsProvider = FutureProvider<List<Unit>>(
  (ref) => ref.watch(productsDaoProvider).listUnits(),
);

/// Etat de la recherche produits (texte + filtre + categorie).
class ProductQuery {
  const ProductQuery({
    this.text = '',
    this.filter = ProductStockFilter.all,
    this.categoryId,
  });

  final String text;
  final ProductStockFilter filter;
  final String? categoryId;

  ProductQuery copyWith({
    String? text,
    ProductStockFilter? filter,
    String? categoryId,
    bool clearCategory = false,
  }) {
    return ProductQuery(
      text: text ?? this.text,
      filter: filter ?? this.filter,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }
}

final NotifierProvider<ProductQueryController, ProductQuery>
productQueryProvider = NotifierProvider<ProductQueryController, ProductQuery>(
  ProductQueryController.new,
);

class ProductQueryController extends Notifier<ProductQuery> {
  @override
  ProductQuery build() => const ProductQuery();

  void setText(String text) => state = state.copyWith(text: text);

  void setFilter(ProductStockFilter filter) =>
      state = state.copyWith(filter: filter);

  void setCategory(String? categoryId) => state = categoryId == null
      ? state.copyWith(clearCategory: true)
      : state.copyWith(categoryId: categoryId);
}

/// Liste des produits correspondant a la recherche courante.
final FutureProvider<List<Product>> productsProvider =
    FutureProvider<List<Product>>((ref) {
      final query = ref.watch(productQueryProvider);
      return ref
          .watch(productServiceProvider)
          .search(
            query: query.text,
            categoryId: query.categoryId,
            filter: query.filter,
          );
    });

final productDetailProvider = FutureProvider.family<Product?, String>(
  (ref, id) => ref.watch(productServiceProvider).findById(id),
);

/// Produits en alerte : ruptures d'abord, puis stocks faibles.
final FutureProvider<List<Product>> stockAlertsProvider =
    FutureProvider<List<Product>>((ref) async {
      final service = ref.watch(productServiceProvider);
      final out = await service.search(filter: ProductStockFilter.outOfStock);
      final low = await service.search(filter: ProductStockFilter.lowStock);
      return [...out, ...low];
    });

/// Derniers mouvements (tous produits, ou un produit precis).
final stockHistoryProvider =
    FutureProvider.family<List<StockMovement>, String?>(
      (ref, productId) =>
          ref.watch(stockDaoProvider).history(productId: productId, limit: 60),
    );

final FutureProvider<InventorySessionView?> inventorySessionProvider =
    FutureProvider<InventorySessionView?>(
      (ref) => ref.watch(inventoryServiceProvider).currentSession(),
    );

/// Recharge toutes les vues dependant du stock apres une ecriture.
void invalidateStockViews(WidgetRef ref) {
  ref.invalidate(productsProvider);
  ref.invalidate(productDetailProvider);
  ref.invalidate(stockAlertsProvider);
  ref.invalidate(stockHistoryProvider);
  ref.invalidate(inventorySessionProvider);
}
