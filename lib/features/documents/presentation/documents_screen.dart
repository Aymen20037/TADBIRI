import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../purchases/presentation/purchases_providers.dart';
import '../../sales/presentation/sales_providers.dart';
import '../domain/commercial_document.dart';
import 'documents_providers.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.documentsTitle)),
      body: documents.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: context.l10n.errorTitle,
          body: error.toString(),
        ),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.description_outlined,
                title: context.l10n.documentsEmpty,
                body: context.l10n.documentsEmptyBody,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(documentsListProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return AppCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.description_outlined),
                        ),
                        title: Text(
                          '${_type(context, item.type)} · ${item.number}',
                        ),
                        subtitle: Text(
                          item.partyName ?? context.l10n.documentNoParty,
                        ),
                        trailing: Text(
                          Money(item.totalCentimes)
                              .format(symbol: item.currencySymbol),
                        ),
                        onTap: () =>
                            context.push('${Routes.documents}/${item.id}'),
                      ),
                    );
                  },
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.documentNew),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final sales = await ref.read(salesListProvider.future);
    final purchases = await ref.read(purchasesListProvider.future);
    if (!context.mounted) return;
    final input = await showDialog<_DocumentInput>(
      context: context,
      builder: (_) => _DocumentDialog(
        sales: sales.where((sale) => !sale.isCancelled).toList(),
        purchases: purchases
            .where((purchase) => !purchase.status.isCancelled)
            .toList(),
      ),
    );
    if (input == null) return;
    try {
      final service = ref.read(documentsServiceProvider);
      switch (input.type) {
        case CommercialDocumentType.invoice:
        case CommercialDocumentType.deliveryNote:
        case CommercialDocumentType.receipt:
          await service.createFromSale(
            saleId: input.sourceId!,
            type: input.type,
          );
        case CommercialDocumentType.purchaseOrder:
          await service.createFromPurchase(input.sourceId!);
        case CommercialDocumentType.quote:
          await service.createQuote(
            lines: [
              QuoteLineInput(
                description: input.description!,
                qtyMilli: input.qtyMilli!,
                unitPriceCentimes: input.priceCentimes!,
              ),
            ],
          );
      }
      ref.invalidate(documentsListProvider);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  String _type(
    BuildContext context,
    CommercialDocumentType type,
  ) => switch (type) {
    CommercialDocumentType.invoice => context.l10n.documentInvoice,
    CommercialDocumentType.quote => context.l10n.documentQuote,
    CommercialDocumentType.purchaseOrder => context.l10n.documentPurchaseOrder,
    CommercialDocumentType.deliveryNote => context.l10n.documentDeliveryNote,
    CommercialDocumentType.receipt => context.l10n.documentReceipt,
  };
}

final class _DocumentInput {
  const _DocumentInput({
    required this.type,
    this.sourceId,
    this.description,
    this.qtyMilli,
    this.priceCentimes,
  });
  final CommercialDocumentType type;
  final String? sourceId;
  final String? description;
  final int? qtyMilli;
  final int? priceCentimes;
}

class _DocumentDialog extends StatefulWidget {
  const _DocumentDialog({required this.sales, required this.purchases});
  final List<dynamic> sales;
  final List<dynamic> purchases;
  @override
  State<_DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<_DocumentDialog> {
  CommercialDocumentType type = CommercialDocumentType.invoice;
  String? sourceId;
  final description = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final price = TextEditingController();

  @override
  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPurchase = type == CommercialDocumentType.purchaseOrder;
    final isQuote = type == CommercialDocumentType.quote;
    final sources = isPurchase ? widget.purchases : widget.sales;
    return AlertDialog(
      title: Text(context.l10n.documentNew),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<CommercialDocumentType>(
              initialValue: type,
              decoration: InputDecoration(labelText: context.l10n.documentType),
              items: [
                for (final value in CommercialDocumentType.values)
                  DropdownMenuItem(
                    value: value,
                    child: Text(_label(context, value)),
                  ),
              ],
              onChanged: (value) => setState(() {
                type = value!;
                sourceId = null;
              }),
            ),
            const SizedBox(height: 12),
            if (!isQuote)
              DropdownButtonFormField<String>(
                initialValue: sourceId,
                decoration: InputDecoration(
                  labelText: isPurchase
                      ? context.l10n.morePurchases
                      : context.l10n.navSales,
                ),
                items: [
                  for (final source in sources)
                    DropdownMenuItem<String>(
                      value: source.id as String,
                      child: Text(source.number as String),
                    ),
                ],
                onChanged: (value) => sourceId = value,
              ),
            if (isQuote) ...[
              TextField(
                controller: description,
                decoration: InputDecoration(
                  labelText: context.l10n.documentDescription,
                ),
              ),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.l10n.documentQuantity,
                ),
              ),
              TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.documentUnitPrice,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (!isQuote && sourceId == null) return;
            if (isQuote) {
              try {
                final qty =
                    (double.parse(quantity.text.replaceAll(',', '.')) * 1000)
                        .round();
                final amount = Money.parse(price.text).centimes;
                if (description.text.trim().isEmpty || qty <= 0 || amount < 0) {
                  return;
                }
                Navigator.pop(
                  context,
                  _DocumentInput(
                    type: type,
                    description: description.text,
                    qtyMilli: qty,
                    priceCentimes: amount,
                  ),
                );
              } on FormatException {
                return;
              }
            } else {
              Navigator.pop(
                context,
                _DocumentInput(type: type, sourceId: sourceId),
              );
            }
          },
          child: Text(context.l10n.financeSave),
        ),
      ],
    );
  }

  String _label(
    BuildContext context,
    CommercialDocumentType value,
  ) => switch (value) {
    CommercialDocumentType.invoice => context.l10n.documentInvoice,
    CommercialDocumentType.quote => context.l10n.documentQuote,
    CommercialDocumentType.purchaseOrder => context.l10n.documentPurchaseOrder,
    CommercialDocumentType.deliveryNote => context.l10n.documentDeliveryNote,
    CommercialDocumentType.receipt => context.l10n.documentReceipt,
  };
}
