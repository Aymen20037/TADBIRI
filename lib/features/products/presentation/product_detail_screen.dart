import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../inventory/domain/stock_movement.dart';
import '../data/product_image_service.dart';
import '../domain/product.dart';
import 'product_form_screen.dart';
import 'products_providers.dart';
import 'stock_movement_sheet.dart';
import 'widgets/stock_badge.dart';

/// Fiche produit : tarifs, stock par variante, actions et historique.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final productAsync = ref.watch(productDetailProvider(productId));
    final historyAsync = ref.watch(stockHistoryProvider(productId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.productDetailInfo),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.productEdit,
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProductFormScreen(productId: productId),
                ),
              );
              ref.invalidate(productDetailProvider(productId));
              ref.invalidate(productsProvider);
            },
          ),
        ],
      ),
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.errorTitle,
          body: l10n.databaseErrorBody,
        ),
        data: (product) {
          if (product == null) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              title: l10n.emptyProductsTitle,
              body: l10n.productNoResults,
            );
          }
          return _Body(
            product: product,
            history: historyAsync.asData?.value ?? const [],
          );
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.product, required this.history});

  final Product product;
  final List<StockMovement> history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode == 'ar';
    final images = ProductImageService();
    final currency = ref.watch(currencySymbolProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder<File?>(
                future: images.resolve(product.imagePath),
                builder: (context, snapshot) {
                  final file = snapshot.data;
                  return Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0x141769E8),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: file == null
                        ? const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primary,
                          )
                        : Image.file(file, fit: BoxFit.cover),
                  );
                },
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.displayName(arabic: locale),
                      style: theme.textTheme.titleLarge,
                    ),
                    if (product.nameAr != null && !locale)
                      Text(product.nameAr!, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      [
                        if (product.categoryName != null) product.categoryName!,
                        product.unitSymbol,
                      ].join(' · '),
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.productPrices, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              _PriceRow(
                label: l10n.productPriceRetail,
                value: Money(product.priceRetailCentimes)
                    .format(symbol: currency),
              ),
              if (product.priceSemiWholesaleCentimes != null)
                _PriceRow(
                  label: l10n.productPriceSemi,
                  value: Money(product.priceSemiWholesaleCentimes!)
                      .format(symbol: currency),
                ),
              if (product.priceWholesaleCentimes != null)
                _PriceRow(
                  label: l10n.productPriceWholesale,
                  value: Money(product.priceWholesaleCentimes!)
                      .format(symbol: currency),
                ),
              if (product.priceCartonCentimes != null)
                _PriceRow(
                  label: l10n.productPriceCarton,
                  value: Money(product.priceCartonCentimes!)
                      .format(symbol: currency),
                ),
              const Divider(height: AppSpacing.lg),
              _PriceRow(
                label: l10n.productCost,
                value: Money(product.costAvgCentimes).format(symbol: currency),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.productDetailStock,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (product.trackStock)
                    StockBadge(
                      quantity: product.totalStock.format(),
                      unit: product.unitSymbol,
                      isLow: product.isLowStock,
                      isOut: product.isOutOfStock,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final variant in product.variants)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    variant.displayLabel(l10n.productStandardVariant),
                  ),
                  subtitle: product.minStockMilli > 0
                      ? Text(
                          '${l10n.productMinStock} : ${product.minStock.format()} ${product.unitSymbol}',
                        )
                      : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${variant.stock.format()} ${product.unitSymbol}'),
                      PopupMenuButton<String>(
                        onSelected: (value) async {
                          final type = switch (value) {
                            'in' => StockMovementType.purchaseIn,
                            'out' => StockMovementType.saleOut,
                            'adjust' => StockMovementType.adjustmentIn,
                            _ => StockMovementType.purchaseIn,
                          };
                          await showStockMovementSheet(
                            context,
                            ref: ref,
                            product: product,
                            variant: variant,
                            initialType: type,
                          );
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'in',
                            child: Text(l10n.stockEntry),
                          ),
                          PopupMenuItem(
                            value: 'out',
                            child: Text(l10n.stockExit),
                          ),
                          PopupMenuItem(
                            value: 'adjust',
                            child: Text(l10n.stockAdjust),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.productDetailHistory,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              if (history.isEmpty)
                Text(l10n.productNoHistory, style: theme.textTheme.bodyMedium)
              else
                for (final movement in history.take(20))
                  _MovementRow(movement: movement),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () =>
              showStockMovementSheet(context, ref: ref, product: product),
          icon: const Icon(Icons.swap_vert),
          label: Text(l10n.productDetailAdjust),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement});

  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateFormat('dd/MM/yyyy HH:mm').format(movement.occurredAt);
    final positive = movement.isEntry;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Icon(
            positive ? Icons.arrow_downward : Icons.arrow_upward,
            size: 16,
            color: positive ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movement.reason ?? movement.type.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(date, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
          Text(
            '${positive ? '+' : ''}${(movement.qtyDeltaMilli / 1000).toStringAsFixed(3)}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: positive ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
