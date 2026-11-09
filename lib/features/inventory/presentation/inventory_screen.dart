import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../inventory/domain/stock_movement.dart';
import '../../products/domain/product.dart';
import '../../products/presentation/csv_import_screen.dart';
import '../../products/presentation/product_detail_screen.dart';
import '../../products/presentation/products_providers.dart';
import '../../products/presentation/widgets/stock_badge.dart';

/// Onglet Stock : alertes, derniers mouvements, acces a l'inventaire.
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final alerts = ref.watch(stockAlertsProvider);
    final history = ref.watch(stockHistoryProvider(null));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navInventory),
        actions: [
          IconButton(
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: l10n.inventoryTitle,
            onPressed: () => context.push('/inventory/session'),
          ),
          IconButton(
            icon: const Icon(Icons.upload_file_outlined),
            tooltip: l10n.stockImport,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CsvImportScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(stockAlertsProvider);
          ref.invalidate(stockHistoryProvider);
          ref.invalidate(productsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
              l10n.stockAlerts,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            alerts.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Text(l10n.errorTitle),
              data: (products) => products.isEmpty
                  ? AppCard(
                      child: Text(
                        l10n.stockNoAlerts,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : Column(
                      children: [
                        for (final product in products)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: _AlertTile(product: product),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.stockRecent,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            history.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Text(l10n.errorTitle),
              data: (movements) => movements.isEmpty
                  ? AppCard(
                      child: Text(
                        l10n.stockNoMovements,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : AppCard(
                      child: Column(
                        children: [
                          for (final movement in movements.take(25))
                            _MovementTile(movement: movement),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends ConsumerWidget {
  const _AlertTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode == 'ar';
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(productId: product.id),
          ),
        );
        ref.invalidate(stockAlertsProvider);
        ref.invalidate(productsProvider);
      },
      child: ListTile(
        leading: Icon(
          product.isOutOfStock
              ? Icons.remove_shopping_cart_outlined
              : Icons.warning_amber_outlined,
          color: product.isOutOfStock ? AppColors.error : AppColors.warning,
        ),
        title: Text(product.displayName(arabic: locale)),
        subtitle: Text(product.categoryName ?? product.unitSymbol),
        trailing: StockBadge(
          quantity: product.totalStock.format(),
          unit: product.unitSymbol,
          isLow: product.isLowStock,
          isOut: product.isOutOfStock,
        ),
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});

  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final positive = movement.isEntry;
    final date = DateFormat('dd/MM HH:mm').format(movement.occurredAt);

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
                  movement.productName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${movement.reason ?? movement.type.name} · $date',
                  style: theme.textTheme.labelMedium,
                ),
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
