import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Pastilles affichant la progression de la saisie d'un PIN.
class PinDots extends StatelessWidget {
  const PinDots({
    required this.length,
    required this.filled,
    this.hasError = false,
    super.key,
  });

  final int length;
  final int filled;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final color = hasError ? AppColors.error : AppColors.primary;
    return Semantics(
      label: '$filled sur $length chiffres saisis',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < length; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 7),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? color : Colors.transparent,
                border: Border.all(
                  color: i < filled ? color : const Color(0xFFB7C0D0),
                  width: 1.6,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pave numerique. Volontairement sans logique metier : il notifie des digits,
/// l'ecran decide quoi en faire (validation, effacement, verrouillage).
class PinPad extends StatelessWidget {
  const PinPad({
    required this.onDigit,
    required this.onBackspace,
    this.onSubmit,
    this.submitEnabled = false,
    this.enabled = true,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onSubmit;
  final bool submitEnabled;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final digit in row)
                  _PadButton(
                    label: digit,
                    enabled: enabled,
                    onTap: () => onDigit(digit),
                  ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _PadButton(
              icon: Icons.backspace_outlined,
              enabled: enabled,
              onTap: onBackspace,
              semanticLabel: 'Effacer',
            ),
            _PadButton(label: '0', enabled: enabled, onTap: () => onDigit('0')),
            _PadButton(
              icon: Icons.check,
              enabled: enabled && submitEnabled && onSubmit != null,
              onTap: onSubmit,
              highlighted: true,
              semanticLabel: 'Valider',
            ),
          ],
        ),
      ],
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    this.label,
    this.icon,
    required this.enabled,
    required this.onTap,
    this.highlighted = false,
    this.semanticLabel,
  });

  final String? label;
  final IconData? icon;
  final bool enabled;
  final VoidCallback? onTap;
  final bool highlighted;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = highlighted
        ? (enabled ? AppColors.primary : AppColors.border)
        : Colors.white;
    final foreground = highlighted
        ? (enabled ? Colors.white : AppColors.textSecondary)
        : (enabled ? AppColors.textPrimary : AppColors.textSecondary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Semantics(
        label: semanticLabel,
        button: true,
        child: SizedBox(
          width: 76,
          height: 60,
          child: Material(
            color: background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              onTap: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Center(
                child: icon != null
                    ? Icon(icon, color: foreground, size: 22)
                    : Text(
                        label ?? '',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
