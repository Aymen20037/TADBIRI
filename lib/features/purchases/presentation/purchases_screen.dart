import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/values/money.dart';
import '../../../core/values/quantity.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../parties/presentation/parties_providers.dart';
import '../../products/domain/product.dart';
import '../../products/presentation/products_providers.dart';
import '../../sales/presentation/sales_providers.dart';
import '../domain/purchase.dart';
import '../domain/purchases_service.dart';
import 'purchases_providers.dart';

class PurchasesScreen extends ConsumerWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchases = ref.watch(purchasesListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.morePurchases)),
      body: purchases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyState(
              icon: Icons.error_outline,
              title: context.l10n.errorTitle,
              body: error.toString(),
            ),
            TextButton(
              onPressed: () => ref.invalidate(purchasesListProvider),
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: context.l10n.purchaseEmpty,
                body: context.l10n.purchaseEmptyBody,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(purchasesListProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _PurchaseCard(purchase: items[index]),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final saved = await showDialog<bool>(
            context: context,
            builder: (_) => const _PurchaseFormDialog(),
          );
          if (saved == true) ref.invalidate(purchasesListProvider);
        },
        icon: const Icon(Icons.add),
        label: Text(context.l10n.purchaseNew),
      ),
    );
  }
}

class _PurchaseCard extends ConsumerWidget {
  const _PurchaseCard({required this.purchase});
  final Purchase purchase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencySymbolProvider);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  purchase.number,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(_statusLabel(context, purchase.status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(purchase.supplierName ?? context.l10n.purchaseNoSupplier),
          const SizedBox(height: 6),
          Text(
            '${context.l10n.saleTotal}: '
            '${Money(purchase.totalCentimes).format(symbol: currency)}',
          ),
          if (purchase.dueCentimes > 0)
            Text(
              '${context.l10n.saleDue}: '
              '${Money(purchase.dueCentimes).format(symbol: currency)}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const Divider(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (purchase.status.canReceive)
                OutlinedButton.icon(
                  onPressed: () => _receiveAll(context, ref),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(context.l10n.purchaseReceive),
                ),
              if (!purchase.status.isCancelled &&
                  purchase.paidCentimes < purchase.totalCentimes &&
                  purchase.supplierId != null)
                OutlinedButton.icon(
                  onPressed: () => _pay(context, ref),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(context.l10n.purchasePay),
                ),
              if (!purchase.status.isCancelled &&
                  purchase.receivedUnitsMilli == 0)
                TextButton(
                  onPressed: () => _cancel(context, ref),
                  child: Text(context.l10n.commonCancel),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _receiveAll(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(purchasesServiceProvider)
          .receive(
            purchaseId: purchase.id,
            receivedByItemId: {
              for (final item in purchase.items) item.id: item.remainingMilli,
            },
          );
      ref.invalidate(purchasesListProvider);
      ref.invalidate(productsProvider);
      ref.invalidate(stockAlertsProvider);
      ref.invalidate(suppliersListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.purchaseReceived)));
      }
    } on Object catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _pay(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({int amount, String method})>(
      context: context,
      builder: (_) => _PaymentDialog(
        maximumCentimes: purchase.totalCentimes - purchase.paidCentimes,
      ),
    );
    if (result == null) return;
    try {
      await ref
          .read(purchasesServiceProvider)
          .addPayment(
            purchaseId: purchase.id,
            amountCentimes: result.amount,
            methodId: result.method,
          );
      ref.invalidate(purchasesListProvider);
      ref.invalidate(suppliersListProvider);
    } on Object catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.purchaseCancelTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.l10n.purchaseCancelReason,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(context.l10n.commonContinue),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (reason == null || reason.trim().isEmpty) return;
    try {
      await ref
          .read(purchasesServiceProvider)
          .cancel(purchaseId: purchase.id, reason: reason);
      ref.invalidate(purchasesListProvider);
      ref.invalidate(suppliersListProvider);
    } on Object catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  String _statusLabel(BuildContext context, PurchaseStatus status) =>
      switch (status) {
        PurchaseStatus.ordered => context.l10n.purchaseOrdered,
        PurchaseStatus.partiallyReceived => context.l10n.purchasePartial,
        PurchaseStatus.received => context.l10n.purchaseReceivedStatus,
        PurchaseStatus.cancelled => context.l10n.saleCancelled,
      };
}

class _PurchaseFormDialog extends ConsumerStatefulWidget {
  const _PurchaseFormDialog();
  @override
  ConsumerState<_PurchaseFormDialog> createState() =>
      _PurchaseFormDialogState();
}

class _PurchaseFormDialogState extends ConsumerState<_PurchaseFormDialog> {
  String? _supplierId;
  final List<_DraftLine> _lines = [];
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(suppliersListProvider);
    return AlertDialog(
      title: Text(context.l10n.purchaseNew),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              suppliers.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text(error.toString()),
                data: (items) => DropdownButtonFormField<String?>(
                  initialValue: _supplierId,
                  decoration: InputDecoration(
                    labelText: context.l10n.moreSuppliers,
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(context.l10n.purchaseNoSupplier),
                    ),
                    for (final item in items)
                      DropdownMenuItem(value: item.id, child: Text(item.name)),
                  ],
                  onChanged: (value) => setState(() => _supplierId = value),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _addLine,
                icon: const Icon(Icons.add),
                label: Text(context.l10n.purchaseAddProduct),
              ),
              const SizedBox(height: 8),
              if (_lines.isEmpty)
                Text(context.l10n.posEmptyCart)
              else
                for (var i = 0; i < _lines.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_lines[i].product.name),
                    subtitle: Text(
                      '${Quantity(_lines[i].quantityMilli).format()} × '
                      '${Money(_lines[i].costCentimes).format()}',
                    ),
                    trailing: IconButton(
                      onPressed: () => setState(() => _lines.removeAt(i)),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _saving || _lines.isEmpty ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.l10n.commonSave),
        ),
      ],
    );
  }

  Future<void> _addLine() async {
    final line = await showDialog<_DraftLine>(
      context: context,
      builder: (_) => const _PurchaseLineDialog(),
    );
    if (line != null) setState(() => _lines.add(line));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(purchasesServiceProvider)
          .createPurchase(
            supplierId: _supplierId,
            lines: [
              for (final line in _lines)
                PurchaseLineInput(
                  productId: line.product.id,
                  variantId: line.variant.id,
                  qtyMilli: line.quantityMilli,
                  unitCostCentimes: line.costCentimes,
                ),
            ],
          );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) {
        _showError(context, error);
        setState(() => _saving = false);
      }
    }
  }
}

class _PurchaseLineDialog extends ConsumerStatefulWidget {
  const _PurchaseLineDialog();
  @override
  ConsumerState<_PurchaseLineDialog> createState() =>
      _PurchaseLineDialogState();
}

class _PurchaseLineDialogState extends ConsumerState<_PurchaseLineDialog> {
  Product? _product;
  ProductVariant? _variant;
  final _quantity = TextEditingController(text: '1');
  final _cost = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return AlertDialog(
      title: Text(context.l10n.purchaseAddProduct),
      content: SizedBox(
        width: 420,
        child: products.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(error.toString()),
          data: (items) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: context.l10n.navProducts,
                ),
                items: [
                  for (final item in items)
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
                ],
                onChanged: (id) {
                  final product = items.firstWhere((item) => item.id == id);
                  setState(() {
                    _product = product;
                    _variant = product.defaultVariant;
                    _cost.text = Money(product.costAvgCentimes)
                        .format(withSymbol: false);
                  });
                },
              ),
              if ((_product?.variants.length ?? 0) > 1)
                DropdownButtonFormField<String>(
                  initialValue: _variant?.id,
                  decoration: InputDecoration(
                    labelText: context.l10n.productVariants,
                  ),
                  items: [
                    for (final item in _product!.variants)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.displayLabel(
                            context.l10n.productStandardVariant,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() {
                    _variant = _product!.variants.firstWhere(
                      (item) => item.id == id,
                    );
                  }),
                ),
              TextField(
                controller: _quantity,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.posQuantity,
                ),
              ),
              TextField(
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.purchaseUnitCost,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _product == null || _variant == null
              ? null
              : () {
                  try {
                    final quantity = Quantity.parse(_quantity.text).milli;
                    if (!_product!.allowsDecimals && quantity % 1000 != 0) {
                      throw const FormatException();
                    }
                    Navigator.pop(
                      context,
                      _DraftLine(
                        product: _product!,
                        variant: _variant!,
                        quantityMilli: quantity,
                        costCentimes: Money.parse(_cost.text).centimes,
                      ),
                    );
                  } on FormatException {
                    _showError(context, context.l10n.purchaseInvalidLine);
                  }
                },
          child: Text(context.l10n.posAddProduct),
        ),
      ],
    );
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  const _PaymentDialog({required this.maximumCentimes});
  final int maximumCentimes;
  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  late final TextEditingController _amount;
  String _method = 'pm_cash';

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: Money(widget.maximumCentimes).format(withSymbol: false),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final methods = ref.watch(paymentMethodsProvider);
    return AlertDialog(
      title: Text(context.l10n.purchasePay),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: context.l10n.posPaidAmount),
          ),
          methods.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text(error.toString()),
            data: (items) {
              if (items.isNotEmpty && !items.any((e) => e.id == _method)) {
                _method = items.first.id;
              }
              return DropdownButtonFormField<String>(
                initialValue: items.any((e) => e.id == _method)
                    ? _method
                    : null,
                decoration: InputDecoration(
                  labelText: context.l10n.posPaymentMethod,
                ),
                items: [
                  for (final item in items)
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
                ],
                onChanged: (value) => _method = value ?? _method,
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            try {
              final amount = Money.parse(_amount.text).centimes;
              if (amount <= 0 || amount > widget.maximumCentimes) {
                throw const FormatException();
              }
              Navigator.pop(context, (amount: amount, method: _method));
            } on FormatException {
              _showError(context, context.l10n.purchaseInvalidPayment);
            }
          },
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}

class _DraftLine {
  const _DraftLine({
    required this.product,
    required this.variant,
    required this.quantityMilli,
    required this.costCentimes,
  });
  final Product product;
  final ProductVariant variant;
  final int quantityMilli;
  final int costCentimes;
}

void _showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(error.toString())));
}
