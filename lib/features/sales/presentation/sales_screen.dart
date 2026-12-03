import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../products/presentation/products_providers.dart';
import '../domain/sale.dart';
import 'sales_providers.dart';

/// Historique reel des ventes validees et annulees.
class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sales = ref.watch(salesListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSales)),
      body: sales.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.errorTitle,
          body: error.toString(),
        ),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.point_of_sale_outlined,
                title: l10n.emptySalesTitle,
                body: l10n.emptySalesBody,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(salesListProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _SaleCard(sale: items[index]),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.pos),
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(l10n.posNewSale),
      ),
    );
  }
}

class _SaleCard extends ConsumerWidget {
  const _SaleCard({required this.sale});

  final Sale sale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(currencySymbolProvider);
    final date = DateFormat('dd/MM/yyyy HH:mm').format(sale.soldAt.toLocal());
    final statusColor = sale.isCancelled
        ? AppColors.error
        : sale.isCredit
        ? AppColors.warning
        : AppColors.success;
    final status = sale.isCancelled
        ? l10n.saleCancelled
        : sale.isCredit
        ? l10n.saleCredit
        : l10n.salePaid;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    sale.number,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(sale.customerName ?? l10n.saleWalkInCustomer),
            const SizedBox(height: 4),
            Text(date, style: Theme.of(context).textTheme.bodySmall),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.saleTotal),
                Text(
                  Money(sale.totalCentimes).format(symbol: currency),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            if (!sale.isCancelled && sale.dueCentimes > 0) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.saleDue),
                  Text(
                    Money(sale.dueCentimes).format(symbol: currency),
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            if (!sale.isCancelled) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (sale.dueCentimes > 0)
                    OutlinedButton.icon(
                      onPressed: () => _collect(context, ref),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l10n.saleCollect),
                    ),
                  TextButton(
                    onPressed: () => _cancel(context, ref),
                    child: Text(l10n.saleCancel),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _collect(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({int amount, String method})>(
      context: context,
      builder: (_) => _SalePaymentDialog(maximumCentimes: sale.dueCentimes),
    );
    if (result == null) return;
    try {
      await ref
          .read(salesServiceProvider)
          .addPayment(
            saleId: sale.id,
            amountCentimes: result.amount,
            methodId: result.method,
          );
      _refresh(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.salePaymentSaved)));
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.saleCancelTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: context.l10n.saleCancelReason),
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
          .read(salesServiceProvider)
          .cancelSale(saleId: sale.id, reason: reason);
      _refresh(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.saleCancelledSaved)),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(salesListProvider);
    ref.invalidate(customersProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(stockAlertsProvider);
    ref.invalidate(catalogSummaryProvider);
  }
}

class _SalePaymentDialog extends ConsumerStatefulWidget {
  const _SalePaymentDialog({required this.maximumCentimes});
  final int maximumCentimes;

  @override
  ConsumerState<_SalePaymentDialog> createState() => _SalePaymentDialogState();
}

class _SalePaymentDialogState extends ConsumerState<_SalePaymentDialog> {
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
      title: Text(context.l10n.saleCollect),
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
              final selected = items.any((item) => item.id == _method)
                  ? _method
                  : (items.isEmpty ? null : items.first.id);
              if (selected != null) _method = selected;
              return DropdownButtonFormField<String>(
                key: ValueKey(selected),
                initialValue: selected,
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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.saleInvalidPayment)),
              );
            }
          },
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}
