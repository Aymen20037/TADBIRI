import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../shared/widgets/empty_state.dart';
import 'documents_providers.dart';

class DocumentPreviewScreen extends ConsumerWidget {
  const DocumentPreviewScreen({required this.documentId, super.key});
  final String documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(documentProvider(documentId));
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.documentPreview)),
      body: document.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: context.l10n.errorTitle,
          body: error.toString(),
        ),
        data: (value) => value == null
            ? EmptyState(
                icon: Icons.search_off,
                title: context.l10n.errorTitle,
                body: context.l10n.documentNotFound,
              )
            : PdfPreview(
                pdfFileName: '${value.number}.pdf',
                canChangePageFormat: false,
                canChangeOrientation: false,
                allowPrinting: true,
                allowSharing: true,
                build: (_) => ref
                    .read(commercialPdfServiceProvider)
                    .generate(value, arabic: arabic),
              ),
      ),
    );
  }
}
