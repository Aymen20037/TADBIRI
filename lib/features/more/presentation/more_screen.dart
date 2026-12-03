import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/direction.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/security/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../startup/application/app_session.dart';

/// Menu secondaire : tous les modules hors barre inferieure.
///
/// Les modules non developpes sont **desactives** et affichent leur phase. Un
/// bouton grise est honnete ; un bouton qui ne fait rien ne l'est pas.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final role = ref.watch(appSessionProvider).currentUserRole;

    final modules = <({String label, IconData icon, int phase, String? route})>[
      (
        label: l10n.morePurchases,
        icon: Icons.shopping_cart_outlined,
        phase: 4,
        route: Routes.purchases,
      ),
      (
        label: l10n.moreCustomers,
        icon: Icons.people_outline,
        phase: 4,
        route: Routes.customers,
      ),
      (
        label: l10n.moreSuppliers,
        icon: Icons.local_shipping_outlined,
        phase: 4,
        route: Routes.suppliers,
      ),
      (
        label: l10n.moreExpenses,
        icon: Icons.receipt_long_outlined,
        phase: 5,
        route: Routes.expenses,
      ),
      (
        label: l10n.moreCash,
        icon: Icons.account_balance_wallet_outlined,
        phase: 5,
        route: Routes.cash,
      ),
      (
        label: l10n.moreInvoices,
        icon: Icons.description_outlined,
        phase: 5,
        route: Routes.documents,
      ),
      (
        label: l10n.moreReports,
        icon: Icons.bar_chart_outlined,
        phase: 5,
        route: Routes.reports,
      ),
      (
        label: l10n.moreBackup,
        icon: Icons.backup_outlined,
        phase: 6,
        route: Routes.backup,
      ),
      (
        label: l10n.moreUsers,
        icon: Icons.admin_panel_settings_outlined,
        phase: 6,
        route: Routes.users,
      ),
      (
        label: l10n.securityAudit,
        icon: Icons.history_outlined,
        phase: 6,
        route: Routes.audit,
      ),
    ];

    final visibleModules = modules.where((module) {
      final permission = switch (module.route) {
        Routes.backup => AppPermission.backupRestore,
        Routes.users => AppPermission.manageUsers,
        Routes.audit => AppPermission.viewAudit,
        _ => null,
      };
      return permission == null || RolePermissions.allows(role, permission);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.emptyMoreBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < visibleModules.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    enabled: visibleModules[i].route != null,
                    leading: Icon(
                      visibleModules[i].icon,
                      color: AppColors.textSecondary,
                    ),
                    title: Text(visibleModules[i].label),
                    trailing: visibleModules[i].route == null
                        ? PhaseChip(
                            label: l10n.phaseChip(visibleModules[i].phase),
                          )
                        : Icon(context.chevronForward, size: 20),
                    onTap: visibleModules[i].route == null
                        ? null
                        : () => context.push(visibleModules[i].route!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.moreSettings),
              subtitle: Text(l10n.settingsShopSubtitle),
              trailing: Icon(context.chevronForward, size: 20),
              onTap: () => context.push(Routes.settings),
            ),
          ),
        ],
      ),
    );
  }
}
