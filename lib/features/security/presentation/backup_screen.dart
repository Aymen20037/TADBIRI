import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/security/pin_hasher.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/services/backup_service.dart';
import '../../../shared/widgets/app_card.dart';
import '../../startup/application/app_session.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool busy = false;

  Future<void> _create() async {
    setState(() => busy = true);
    try {
      final session = ref.read(appSessionProvider);
      final bytes = await ref
          .read(backupServiceProvider)
          .create(userId: session.currentUserId ?? session.adminUserId);
      if (!mounted) return;
      final date = DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now());
      final path = await FilePicker.saveFile(
        dialogTitle: context.l10n.backupCreate,
        fileName: 'tadbiri-$date.tdbk',
        bytes: bytes,
      );
      if (path != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.backupCreated)));
      }
    } on Object catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['tdbk', 'zip'],
    );
    if (picked.isEmpty || !mounted) return;
    final raw = await picked.single.readAsBytes();
    if (raw.isEmpty || !mounted) return;
    setState(() => busy = true);
    try {
      final service = ref.read(backupServiceProvider);
      final validated = await service.validate(raw);
      if (!mounted) return;
      final confirmed = await _confirmRestore(validated.manifest);
      if (!confirmed || !mounted) return;
      final session = ref.read(appSessionProvider);
      final safetyPath = await service.restore(
        raw,
        userId: session.currentUserId ?? session.adminUserId,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.backupRestored),
          content: Text(
            '${context.l10n.backupRestartRequired}\n\n'
            '${context.l10n.backupSafetyCopy}: $safetyPath',
          ),
          actions: [
            FilledButton(
              onPressed: () => SystemNavigator.pop(),
              child: Text(context.l10n.backupRestart),
            ),
          ],
        ),
      );
    } on Object catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> _confirmRestore(BackupManifest manifest) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _RestoreConfirmationDialog(
        manifest: manifest,
        verify: (pin) async {
          final session = ref.read(appSessionProvider);
          final attempt = await ref
              .read(authServiceProvider)
              .verifyPin(
                pin,
                userId: session.currentUserId ?? session.adminUserId,
              );
          return attempt.isSuccess && attempt.user?.role == 'admin';
        },
      ),
    );
    return result ?? false;
  }

  void _showError(Object error) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.backupTitle)),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cloud_done_outlined, size: 48),
              const SizedBox(height: 12),
              Text(context.l10n.backupDescription, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: busy ? null : _create,
                icon: const Icon(Icons.save_alt),
                label: Text(context.l10n.backupCreate),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy ? null : _restore,
                icon: const Icon(Icons.restore),
                label: Text(context.l10n.backupRestore),
              ),
              if (busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _RestoreConfirmationDialog extends StatefulWidget {
  const _RestoreConfirmationDialog({
    required this.manifest,
    required this.verify,
  });

  final BackupManifest manifest;
  final Future<bool> Function(String pin) verify;

  @override
  State<_RestoreConfirmationDialog> createState() =>
      _RestoreConfirmationDialogState();
}

class _RestoreConfirmationDialogState
    extends State<_RestoreConfirmationDialog> {
  final pin = TextEditingController();
  bool error = false;
  bool busy = false;

  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      busy = true;
      error = false;
    });
    final valid = await widget.verify(pin.text);
    if (!mounted) return;
    if (!valid) {
      setState(() {
        busy = false;
        error = true;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.backupRestore),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.backupConfirm(
            DateFormat.yMd(Localizations.localeOf(context).toString())
                .add_Hm()
                .format(widget.manifest.createdAt.toLocal()),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: pin,
          enabled: !busy,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: PinHasher.maxLength,
          onSubmitted: busy ? null : (_) => _submit(),
          decoration: InputDecoration(
            labelText: context.l10n.securityCurrentPin,
            errorText: error ? context.l10n.pinWrong : null,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context, false),
        child: Text(context.l10n.commonCancel),
      ),
      FilledButton(
        onPressed: busy ? null : _submit,
        child: busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(context.l10n.backupRestore),
      ),
    ],
  );
}
