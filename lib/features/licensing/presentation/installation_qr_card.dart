import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';

/// Sauvegarde d'une image PNG (nom de fichier + octets) -> chemin choisi
/// par l'utilisateur, ou `null` si l'utilisateur annule.
///
/// Injectee dans `InstallationQrCard` (`saveFile`) pour que les tests
/// puissent fournir une fausse sauvegarde sans ouvrir le selecteur de
/// fichiers du systeme.
typedef QrImageSaver =
    Future<String?> Function({
      required String fileName,
      required Uint8List bytes,
    });

Future<String?> _defaultQrImageSaver({
  required String fileName,
  required Uint8List bytes,
}) async {
  // file_picker 13 renvoie un `Uri?` : seul le caractere nul/non nul
  // importe ici (annulation ou non), le chemin n'est pas affiche.
  final uri = await FilePicker.saveFile(fileName: fileName, bytes: bytes);
  return uri?.toString();
}

/// QR code de l'identifiant d'installation.
///
/// Le commerçant le présente à l'émetteur de la licence, qui scanne
/// l'identifiant au lieu de le recopier. Le QR code contient **uniquement**
/// l'identifiant d'installation (un UUID, pas un secret) : il peut être
/// affiché et enregistré sans risque.
///
/// L'enregistrement produit un PNG (fond blanc, pour rester lisible même
/// en thème sombre) via `FilePicker.saveFile`, sans aucun appel réseau.
class InstallationQrCard extends StatefulWidget {
  const InstallationQrCard({
    required this.installationId,
    this.showCopyButton = false,
    this.showSaveButton = true,
    this.saveFile,
    super.key,
  });

  /// Identifiant d'installation à encoder dans le QR code.
  final String installationId;

  /// Affiche aussi le bouton « Copier l'identifiant » (utile sur l'écran
  /// d'activation, qui n'a pas d'autre affichage de l'identifiant).
  final bool showCopyButton;

  /// Affiche le bouton « Enregistrer le QR code ».
  final bool showSaveButton;

  /// Sauvegarde injectable (tests). Par défaut : `FilePicker.saveFile`.
  final QrImageSaver? saveFile;

  @override
  State<InstallationQrCard> createState() => _InstallationQrCardState();
}

class _InstallationQrCardState extends State<InstallationQrCard> {
  final GlobalKey _qrKey = GlobalKey();
  bool _saving = false;

  Future<Uint8List?> _captureQrPng() async {
    final boundary =
        _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      return null;
    }
    final image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _saveQr() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      final png = await _captureQrPng();
      if (!mounted) {
        return;
      }
      if (png == null || png.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.licenseQrSaveFailed)),
        );
        return;
      }
      final path = await (widget.saveFile ?? _defaultQrImageSaver)(
        fileName: 'tadbiri-installation-qr.png',
        bytes: png,
      );
      if (!mounted || path == null) {
        // Annulation par l'utilisateur : pas un échec.
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.licenseQrSaved)),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _copyId() async {
    await Clipboard.setData(ClipboardData(text: widget.installationId));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.licenseInstallationCopied)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.licenseQrTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Center(
          child: RepaintBoundary(
            key: _qrKey,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: QrImageView(
                data: widget.installationId,
                version: QrVersions.auto,
                size: 200,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                backgroundColor: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.licenseQrHint,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        if (widget.showCopyButton || widget.showSaveButton) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.center,
            children: [
              if (widget.showCopyButton)
                OutlinedButton.icon(
                  onPressed: _copyId,
                  icon: const Icon(Icons.copy),
                  label: Text(l10n.licenseCopyInstallationId),
                ),
              if (widget.showSaveButton)
                OutlinedButton.icon(
                  onPressed: _saving ? null : _saveQr,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download),
                  label: Text(l10n.licenseQrSave),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
