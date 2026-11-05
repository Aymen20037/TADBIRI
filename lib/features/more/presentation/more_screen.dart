import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/direction.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';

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
    final locale = ref.watch(localeControllerProvider);
    final languageLabel = locale.languageCode == 'ar'
        ? l10n.languageArabic
        : l10n.languageFrench;

    final modules = <({String label, IconData icon, int phase})>[
      (label: l10n.morePurchases, icon: Icons.shopping_cart_outlined, phase: 4),
      (label: l10n.moreCustomers, icon: Icons.people_outline, phase: 4),
      (
        label: l10n.moreSuppliers,
        icon: Icons.local_shipping_outlined,
        phase: 4,
      ),
      (label: l10n.moreExpenses, icon: Icons.receipt_long_outlined, phase: 5),
      (
        label: l10n.moreCash,
        icon: Icons.account_balance_wallet_outlined,
        phase: 5,
      ),
      (label: l10n.moreInvoices, icon: Icons.description_outlined, phase: 5),
      (label: l10n.moreReports, icon: Icons.bar_chart_outlined, phase: 5),
      (label: l10n.moreBackup, icon: Icons.backup_outlined, phase: 6),
      (
        label: l10n.moreUsers,
        icon: Icons.admin_panel_settings_outlined,
        phase: 6,
      ),
    ];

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
                for (var i = 0; i < modules.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    enabled: false,
                    leading: Icon(modules[i].icon, color: AppColors.textSecondary),
                    title: Text(modules[i].label),
                    trailing: PhaseChip(
                      label: l10n.phaseChip(modules[i].phase),
                    ),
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
              subtitle: Text(l10n.settingsLanguageSubtitle),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(languageLabel, style: theme.textTheme.labelMedium),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(context.chevronForward, size: 20),
                ],
              ),
              onTap: () => context.push(Routes.languageSettings),
            ),
          ),
        ],
      ),
    );
  }
}
