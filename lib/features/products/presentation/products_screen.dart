import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../data/product_image_service.dart';
import '../domain/product.dart';
import 'barcode_scanner_screen.dart';
import 'categories_screen.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';
import 'products_providers.dart';
import 'widgets/stock_badge.dart';

/// Catalogue produits : recherche, filtres et acces a la fiche produit.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final TextEditingController _search = TextEditingController();
  final ProductImageService _images = ProductImageService();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openForm({String? productId}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(productId: productId),
      ),
    );
    if (saved == true) {
      ref.invalidate(productsProvider);
      ref.invalidate(categoriesProvider);
      ref.invalidate(stockAlertsProvider);
    }
  }

  Future<void> _scan() async {
    final l10n = context.l10n;
    final code = await BarcodeScannerScreen.open(context);
    if (code == null || !mounted) {
      return;
    }
    final product = await ref.read(productServiceProvider).findByBarcode(code);
    if (!mounted) {
      return;
    }
    if (product == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.scanNotFound)));
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(productId: product.id),
      ),
    );
    ref.invalidate(productsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products = ref.watch(productsProvider);
    final query = ref.watch(productQueryProvider);
    final controller = ref.read(productQueryProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navProducts),
        actions: [
          IconButton(
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: l10n.scanTitle,
          ),
          IconButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CategoriesScreen()),
              );
              ref.invalidate(categoriesProvider);
              ref.invalidate(productsProvider);
            },
            icon: const Icon(Icons.category_outlined),
            tooltip: l10n.categoriesTitle,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(l10n.productNew),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              0,
            ),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: controller.setText,
              decoration: InputDecoration(
                hintText: l10n.productSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          controller.setText('');
                        },
                      ),
              ),
            ),
          ),
          _FilterBar(
            selected: query.filter,
            categoryId: query.categoryId,
            onFilter: controller.setFilter,
            onCategory: controller.setCategory,
          ),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.errorTitle,
                body: l10n.databaseErrorBody,
              ),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: query.text.isEmpty
                        ? l10n.emptyProductsTitle
                        : l10n.productNoResults,
                    body: query.text.isEmpty
                        ? l10n.emptyProductsBody
                        : l10n.productSearchHint,
                    chipLabel: query.text.isEmpty ? l10n.phaseChip(3) : null,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    96,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) => _ProductTile(
                    product: list[index],
                    images: _images,
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailScreen(productId: list[index].id),
                        ),
                      );
                      ref.invalidate(productsProvider);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.selected,
    required this.categoryId,
    required this.onFilter,
    required this.onCategory,
  });

  final ProductStockFilter selected;
  final String? categoryId;
  final void Function(ProductStockFilter) onFilter;
  final void Function(String?) onCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        children: [
          ChoiceChip(
            label: Text(l10n.productFilterAll),
            selected: selected == ProductStockFilter.all,
            onSelected: (_) => onFilter(ProductStockFilter.all),
          ),
          const SizedBox(width: AppSpacing.xs),
          ChoiceChip(
            label: Text(l10n.productFilterLow),
            selected: selected == ProductStockFilter.lowStock,
            onSelected: (_) => onFilter(ProductStockFilter.lowStock),
          ),
          const SizedBox(width: AppSpacing.xs),
          ChoiceChip(
            label: Text(l10n.productFilterOut),
            selected: selected == ProductStockFilter.outOfStock,
            onSelected: (_) => onFilter(ProductStockFilter.outOfStock),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            DropdownButton<String?>(
              value: categoryId,
              hint: Text(l10n.productCategory),
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(child: Text(l10n.productFilterAll)),
                for (final category in categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(
                      category.displayName(
                        arabic:
                            Localizations.localeOf(context).languageCode ==
                            'ar',
                      ),
                    ),
                  ),
              ],
              onChanged: onCategory,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.images,
    required this.onTap,
  });

  final Product product;
  final ProductImageService images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: ListTile(
        leading: _ProductThumb(product: product, images: images),
        title: Text(
          product.displayName(arabic: locale),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          [
            if (product.categoryName != null) product.categoryName!,
            product.retailPrice.format(),
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium,
        ),
        trailing: product.trackStock
            ? StockBadge(
                quantity: product.totalStock.format(),
                unit: product.unitSymbol,
                isLow: product.isLowStock,
                isOut: product.isOutOfStock,
              )
            : const Icon(Icons.all_inclusive, color: AppColors.textSecondary),
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb({required this.product, required this.images});

  final Product product;
  final ProductImageService images;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0x141769E8),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
    );

    if (product.imagePath == null) {
      return fallback;
    }

    return FutureBuilder<File?>(
      future: images.resolve(product.imagePath),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) {
          return fallback;
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Image.file(file, width: 44, height: 44, fit: BoxFit.cover),
        );
      },
    );
  }
}
