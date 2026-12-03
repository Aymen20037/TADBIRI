import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/direction.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/security/permissions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../startup/application/app_session.dart';

/// Point d'entree des reglages : uniquement des entrees fonctionnelles.
class SettingsHubScreen extends ConsumerWidget {
  const SettingsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(appSessionProvider);
    final role = session.currentUserRole;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.storefront_outlined,
                  title: l10n.settingsShop,
                  subtitle: l10n.settingsShopSubtitle,
                  onTap: () => context.push(Routes.shopSettings),
                ),
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.translate,
                  title: l10n.language,
                  subtitle: l10n.settingsLanguageSubtitle,
                  onTap: () => context.push(Routes.languageSettings),
                ),
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.lock_outline,
                  title: l10n.settingsSecurity,
                  subtitle: l10n.settingsSecuritySubtitle,
                  onTap: () => context.push(Routes.securitySettings),
                ),
                if (RolePermissions.allows(
                  role,
                  AppPermission.manageUsers,
                )) ...[
                  const Divider(height: 1),
                  _SettingsTile(
                    icon: Icons.manage_accounts_outlined,
                    title: l10n.securityUsers,
                    subtitle: l10n.securityUsersSubtitle,
                    onTap: () => context.push(Routes.users),
                  ),
                ],
                if (RolePermissions.allows(role, AppPermission.viewAudit)) ...[
                  const Divider(height: 1),
                  _SettingsTile(
                    icon: Icons.history_outlined,
                    title: l10n.securityAudit,
                    subtitle: l10n.securityAuditSubtitle,
                    onTap: () => context.push(Routes.audit),
                  ),
                ],
                if (RolePermissions.allows(
                  role,
                  AppPermission.backupRestore,
                )) ...[
                  const Divider(height: 1),
                  _SettingsTile(
                    icon: Icons.backup_outlined,
                    title: l10n.backupTitle,
                    subtitle: l10n.backupSubtitle,
                    onTap: () => context.push(Routes.backup),
                  ),
                ],
                if (RolePermissions.allows(
                  role,
                  AppPermission.manageLicense,
                )) ...[
                  const Divider(height: 1),
                  _SettingsTile(
                    icon: Icons.verified_outlined,
                    title: l10n.settingsLicense,
                    subtitle: l10n.settingsLicenseSubtitle,
                    onTap: () => context.push(Routes.licenseSettings),
                  ),
                ],
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.info_outline,
                  title: l10n.settingsAbout,
                  subtitle: l10n.settingsAboutSubtitle,
                  onTap: () => context.push(Routes.aboutSettings),
                ),
              ],
            ),
          ),
          if (session.hasAdminPin) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: Icons.lock_clock_outlined,
                title: l10n.settingsLockNow,
                onTap: () => ref.read(appSessionProvider.notifier).lock(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(context.chevronForward, size: 20),
      onTap: onTap,
    );
  }
}
