import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/detail_row.dart';
import '../../licensing/domain/license.dart';
import '../../licensing/presentation/installation_qr_card.dart';
import '../../licensing/presentation/license_activation_view.dart';
import '../../startup/application/app_session.dart';

/// Etat de la licence et changement de cle.
class LicenseSettingsScreen extends ConsumerStatefulWidget {
  const LicenseSettingsScreen({super.key});

  @override
  ConsumerState<LicenseSettingsScreen> createState() =>
      _LicenseSettingsScreenState();
}

class _LicenseSettingsScreenState extends ConsumerState<LicenseSettingsScreen> {
  late final Future<LicenseState> _initial;
  bool _showActivation = false;

  @override
  void initState() {
    super.initState();
    _initial = ref.read(licenseServiceProvider).load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final installationId = ref.watch(appSessionProvider).installationId;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsLicense)),
      body: FutureBuilder<LicenseState>(
        future: _initial,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final state = snapshot.data ?? const LicenseState.none();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.isUsable
                              ? Icons.verified
                              : Icons.gpp_maybe_outlined,
                          color: state.isUsable
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.error,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          state.isUsable
                              ? l10n.licenseActive
                              : l10n.licenseRequired,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const Divider(height: AppSpacing.lg),
                    if (state.payload != null) ...[
                      DetailRow(
                        label: l10n.licenseEdition,
                        value: state.payload!.edition,
                      ),
                      DetailRow(
                        label: l10n.licenseProductVersion,
                        value: state.payload!.purchasedVersion,
                      ),
                      DetailRow(
                        label: l10n.licenseExpires,
                        value: state.payload!.expiresAt == null
                            ? l10n.licensePerpetual
                            : DateFormat.yMMMd(localeName)
                                  .format(state.payload!.expiresAt!.toLocal()),
                      ),
                      // Fin des mises a jour : informative uniquement. Une
                      // licence permanente reste utilisable apres cette date.
                      if (state.payload!.updatesUntil != null)
                        DetailRow(
                          label: l10n.licenseUpdatesUntil,
                          value: state.updatesExpired
                              ? l10n.licenseUpdatesExpired
                              : DateFormat.yMMMd(localeName).format(
                                  state.payload!.updatesUntil!.toLocal(),
                                ),
                        ),
                      if (state.activatedAt != null)
                        DetailRow(
                          label: l10n.licenseActivatedAt,
                          value: DateFormat.yMMMd(localeName)
                              .add_Hm()
                              .format(state.activatedAt!),
                        ),
                    ] else if (state.reason != null) ...[
                      Text(
                        l10n.licenseInvalid,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (installationId != null)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.licenseInstallationId,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      SelectableText(installationId),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: installationId),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.licenseInstallationCopied),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy),
                        label: Text(l10n.licenseCopyInstallationId),
                      ),
                      Text(l10n.licenseRecoveryHelp),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              if (installationId != null)
                AppCard(
                  child: InstallationQrCard(
                    installationId: installationId,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              if (state.isUsable && !_showActivation)
                OutlinedButton(
                  onPressed: () => setState(() => _showActivation = true),
                  child: Text(l10n.licenseChange),
                ),
              if (!state.isUsable || _showActivation)
                AppCard(
                  child: LicenseActivationView(
                    onActivated: (license) {
                      ref
                          .read(appSessionProvider.notifier)
                          .licenseActivated(license);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
