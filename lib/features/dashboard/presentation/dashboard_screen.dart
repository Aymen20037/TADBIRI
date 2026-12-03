import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../domain/catalog_summary.dart';
import 'dashboard_providers.dart';

/// Tableau de bord.
///
/// Seuls les indicateurs reellement calculables sont affiches. Les ventes, les
/// benefices et les creances apparaissent en phase 4 : les afficher des
/// maintenant (a zero) laisserait croire que l'application suit des ventes
/// qu'elle ne sait pas encore enregistrer.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(catalogSummaryProvider);
    final currency = ref.watch(currencySymbolProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDashboard)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(catalogSummaryProvider);
          await ref.read(catalogSummaryProvider.future);
        },
        child: summary.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              EmptyState(
                icon: Icons.error_outline,
                title: l10n.errorTitle,
                body: l10n.databaseErrorBody,
              ),
            ],
          ),
          data: (data) => _DashboardBody(data: data, currency: currency),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data, required this.currency});

  final CatalogSummary data;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final stockValue = Money(data.stockValueCentimes).format(symbol: currency);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text(l10n.dashboardCatalog, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.dashboardProducts,
                value: '${data.productCount}',
                icon: Icons.inventory_2_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: l10n.dashboardStockValue,
                value: stockValue,
                icon: Icons.account_balance_outlined,
                accent: AppColors.success,
              ),
            ),
          ],
        ),
        if (data.isEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Text(
              l10n.dashboardNoProducts,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.navInventory, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.dashboardOutOfStock,
                value: '${data.outOfStockCount}',
                icon: Icons.remove_shopping_cart_outlined,
                accent: AppColors.error,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: l10n.dashboardLowStock,
                value: '${data.lowStockCount}',
                icon: Icons.warning_amber_outlined,
                accent: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.dashboardSales, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.dashboardTurnover,
                value: Money(data.turnoverCentimes).format(symbol: currency),
                icon: Icons.point_of_sale_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: l10n.dashboardCollected,
                value: Money(data.collectedCentimes).format(symbol: currency),
                icon: Icons.payments_outlined,
                accent: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.dashboardReceivables,
                value: Money(data.receivablesCentimes).format(symbol: currency),
                icon: Icons.schedule_outlined,
                accent: AppColors.warning,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                label: l10n.dashboardGrossMargin,
                value: Money(data.grossMarginCentimes).format(symbol: currency),
                icon: Icons.trending_up_outlined,
                accent: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.dashboardSupplierDebt),
              Text(
                Money(data.supplierDebtCentimes).format(symbol: currency),
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
