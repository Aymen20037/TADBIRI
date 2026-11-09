import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../domain/csv_import.dart';
import 'products_providers.dart';

/// Import de produits depuis un fichier CSV.
///
/// L'analyse est separee de l'application : l'utilisateur voit exactement ce
/// qui sera cree et ce qui sera rejete avant de valider.
class CsvImportScreen extends ConsumerStatefulWidget {
  const CsvImportScreen({super.key});

  @override
  ConsumerState<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends ConsumerState<CsvImportScreen> {
  final CsvImportService _service = CsvImportService();
  ParsedImport? _parsed;
  String? _fileName;
  String? _error;
  bool _busy = false;

  Future<void> _pickFile() async {
    final l10n = context.l10n;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
    );
    if (result.isEmpty) {
      return;
    }
    final file = result.first;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      setState(() => _error = l10n.importEmpty);
      return;
    }
    final content = utf8.decode(bytes, allowMalformed: true);
    final parsed = _service.parse(content);
    setState(() {
      _parsed = parsed;
      _fileName = file.name;
      _error = parsed.rows.isEmpty ? l10n.importEmpty : null;
    });
  }

  Future<void> _apply() async {
    final l10n = context.l10n;
    final parsed = _parsed;
    if (parsed == null || parsed.validRows.isEmpty) {
      return;
    }
    setState(() => _busy = true);

    final units = await ref.read(unitsProvider.future);
    final outcome = await _service.apply(
      parsed: parsed,
      products: ref.read(productServiceProvider),
      units: units,
    );

    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    invalidateStockViews(ref);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.importDone(outcome.imported, outcome.skipped)),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final parsed = _parsed;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.importTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.importColumns, style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickFile,
                  icon: const Icon(Icons.attach_file),
                  label: Text(l10n.importPickFile),
                ),
                if (_fileName != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(_fileName!, style: theme.textTheme.labelMedium),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          if (parsed != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.importPreview, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            if (parsed.rows.isEmpty)
              EmptyState(
                icon: Icons.description_outlined,
                title: l10n.importEmpty,
                body: l10n.importColumns,
              )
            else
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final row in parsed.validRows.take(10))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.success,
                          size: 18,
                        ),
                        title: Text(row.name),
                        subtitle: Text(
                          '${row.unitCode} · ${(row.priceRetailCentimes / 100).toStringAsFixed(2)} · '
                          '${row.stock?.format() ?? '0'}',
                        ),
                      ),
                    for (final row in parsed.invalidRows.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: const Icon(
                          Icons.error_outline,
                          color: AppColors.error,
                          size: 18,
                        ),
                        title: Text('${l10n.importPreview} ${row.lineNumber}'),
                        subtitle: Text(row.error ?? ''),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _busy || parsed.validRows.isEmpty ? null : _apply,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('${l10n.importApply} (${parsed.validRows.length})'),
            ),
          ],
        ],
      ),
    );
  }
}
