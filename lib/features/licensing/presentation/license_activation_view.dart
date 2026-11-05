import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/license.dart';
import 'license_messages.dart';

/// Saisie et activation d'une cle de licence.
///
/// Composant reutilise par l'assistant de demarrage et par les parametres :
/// une seule implementation de la verification, donc un seul comportement.
class LicenseActivationView extends ConsumerStatefulWidget {
  const LicenseActivationView({required this.onActivated, super.key});

  final ValueChanged<LicenseState> onActivated;

  @override
  ConsumerState<LicenseActivationView> createState() =>
      _LicenseActivationViewState();
}

class _LicenseActivationViewState extends ConsumerState<LicenseActivationView> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final l10n = context.l10n;
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = l10n.licenseInvalid);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final result = await ref.read(licenseServiceProvider).activate(raw);

    if (!mounted) {
      return;
    }

    if (result.isSuccess) {
      setState(() => _busy = false);
      widget.onActivated(result.state!);
      return;
    }

    setState(() {
      _busy = false;
      _error = licenseFailureMessage(l10n, result.reason);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.licenseBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _controller,
          enabled: !_busy,
          minLines: 3,
          maxLines: 5,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: 'monospace',
            color: theme.colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            labelText: l10n.licenseField,
            alignLabelWithHint: true,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _error!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: _busy ? null : _activate,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.licenseActivate),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _busy ? null : () => _showNoKeyDialog(context),
          child: Text(l10n.licenseNoKey),
        ),
      ],
    );
  }

  void _showNoKeyDialog(BuildContext context) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.licenseNoKey),
        content: Text(l10n.licenseNoKeyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }
}
