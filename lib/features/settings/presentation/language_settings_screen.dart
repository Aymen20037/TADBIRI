import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';

/// Changement de langue : effet immediat, y compris le sens de lecture (RTL).
class LanguageSettingsScreen extends ConsumerWidget {
  const LanguageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(localeControllerProvider);
    final controller = ref.read(localeControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.language)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LanguageTile(
                  label: l10n.languageFrench,
                  selected: locale.languageCode == 'fr',
                  onTap: () =>
                      unawaited(controller.setLocale(const Locale('fr'))),
                ),
                const Divider(height: 1),
                _LanguageTile(
                  label: l10n.languageArabic,
                  selected: locale.languageCode == 'ar',
                  onTap: () =>
                      unawaited(controller.setLocale(const Locale('ar'))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: selected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : const Icon(Icons.circle_outlined, color: Color(0xFFB7C0D0)),
      onTap: onTap,
    );
  }
}
