import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../startup/application/app_session.dart';
import '../domain/license.dart';
import '../domain/license_file.dart';
import 'installation_qr_card.dart';
import 'license_file_picker.dart';
import 'license_messages.dart';

/// Saisie et activation d'une cle de licence.
///
/// Composant reutilise par l'assistant de demarrage et par les parametres :
/// une seule implementation de la verification, donc un seul comportement.
///
/// Trois voies d'activation, toutes hors ligne : import d'un fichier
/// `.tdbl` (recommande), collage manuel du jeton, et QR code de
/// l'identifiant d'installation a presenter a l'emetteur de la licence.
class LicenseActivationView extends ConsumerStatefulWidget {
  const LicenseActivationView({
    required this.onActivated,
    this.pickLicenseFileContent,
    super.key,
  });

  final ValueChanged<LicenseState> onActivated;

  /// Selection du contenu d'un fichier `.tdbl`, injectable pour les tests
  /// (par defaut : `pickLicenseFileContent`, selecteur de fichiers systeme).
  /// Retourne `null` si l'utilisateur annule, `''` si le fichier est vide.
  final Future<String?> Function()? pickLicenseFileContent;

  @override
  ConsumerState<LicenseActivationView> createState() =>
      _LicenseActivationViewState();
}

class _LicenseActivationViewState extends ConsumerState<LicenseActivationView> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  bool _importing = false;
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

  /// Importe un fichier `.tdbl` puis active immediatement la licence
  /// extraite : la verification est automatique, le commercant n'a rien
  /// d'autre a faire. Un fichier illisible n'ecrit rien en base.
  Future<void> _importFile() async {
    if (_busy || _importing) {
      return;
    }
    setState(() {
      _importing = true;
      _error = null;
    });
    final pick = widget.pickLicenseFileContent ?? pickLicenseFileContent;
    final content = await pick();
    if (!mounted) {
      return;
    }
    if (content == null) {
      // Selection annulee par l'utilisateur.
      setState(() => _importing = false);
      return;
    }
    final extraction = extractLicenseToken(content);
    if (extraction is LicenseFileError) {
      setState(() {
        _importing = false;
        _error = licenseFileFailureMessage(context.l10n, extraction.failure);
      });
      return;
    }
    // Le jeton extrait est place dans le champ (visible, modifiable) puis
    // active par la voie habituelle : un seul chemin de verification.
    _controller.text = (extraction as LicenseFileToken).token;
    setState(() => _importing = false);
    await _activate();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Resolu au demarrage (bootstrap) : present sur l'ecran d'activation
    // comme dans les reglages. Absent (null) -> section masquee.
    final installationId = ref.watch(appSessionProvider).installationId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.licenseBody, style: theme.textTheme.bodyMedium),
        if (installationId != null) ...[
          const SizedBox(height: AppSpacing.md),
          InstallationQrCard(
            installationId: installationId,
            showCopyButton: true,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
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
        OutlinedButton.icon(
          onPressed: (_busy || _importing) ? null : _importFile,
          icon: _importing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.file_upload),
          label: Text(l10n.licenseImportFile),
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
