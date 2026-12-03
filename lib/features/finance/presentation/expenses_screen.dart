import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../payments/domain/payment.dart';
import '../domain/finance.dart';
import 'finance_providers.dart';

class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expensesProvider);
    final currency = ref.watch(currencySymbolProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.moreExpenses)),
      body: expenses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: context.l10n.errorTitle,
          body: error.toString(),
        ),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: context.l10n.expenseEmpty,
                body: context.l10n.expenseEmptyBody,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(expensesProvider.future),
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
                          child: Icon(Icons.payments_outlined),
                        ),
                        title: Text('${item.number} · ${item.categoryName}'),
                        subtitle: Text(
                          [item.methodName, item.description]
                              .whereType<String>()
                              .where((value) => value.isNotEmpty)
                              .join(' · '),
                        ),
                        trailing: Text(
                          Money(item.amountCentimes).format(symbol: currency),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.l10n.expenseNew),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final categories = await ref.read(expenseCategoriesProvider.future);
    final methods = await ref.read(financeMethodsProvider.future);
    if (!context.mounted) return;
    final result = await showDialog<_ExpenseInput>(
      context: context,
      builder: (_) => _ExpenseDialog(categories: categories, methods: methods),
    );
    if (result == null) return;
    try {
      await ref
          .read(financeServiceProvider)
          .createExpense(
            categoryId: result.categoryId,
            methodId: result.methodId,
            amountCentimes: result.amountCentimes,
            description: result.description,
          );
      ref.invalidate(expensesProvider);
      ref.invalidate(openCashSessionProvider);
      ref.invalidate(cashSessionsProvider);
      ref.invalidate(financeOverviewProvider);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

final class _ExpenseInput {
  const _ExpenseInput({
    required this.categoryId,
    required this.methodId,
    required this.amountCentimes,
    this.description,
  });
  final String categoryId;
  final String methodId;
  final int amountCentimes;
  final String? description;
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.categories, required this.methods});
  final List<ExpenseCategoryOption> categories;
  final List<PaymentMethodOption> methods;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final amount = TextEditingController();
  final description = TextEditingController();
  String? categoryId;
  String? methodId;
  String? error;

  @override
  void initState() {
    super.initState();
    categoryId = widget.categories.isEmpty ? null : widget.categories.first.id;
    methodId = widget.methods.isEmpty ? null : widget.methods.first.id;
  }

  @override
  void dispose() {
    amount.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.expenseNew),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: categoryId,
            decoration: InputDecoration(
              labelText: context.l10n.expenseCategory,
            ),
            items: [
              for (final item in widget.categories)
                DropdownMenuItem(value: item.id, child: Text(item.name)),
            ],
            onChanged: (value) => categoryId = value,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: methodId,
            decoration: InputDecoration(labelText: context.l10n.expenseMethod),
            items: [
              for (final item in widget.methods)
                DropdownMenuItem(value: item.id, child: Text(item.name)),
            ],
            onChanged: (value) => methodId = value,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: context.l10n.financeAmount,
              errorText: error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: description,
            decoration: InputDecoration(
              labelText: context.l10n.expenseDescription,
            ),
          ),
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
          try {
            final parsed = Money.parse(amount.text).centimes;
            if (parsed <= 0 || categoryId == null || methodId == null) {
              setState(() => error = context.l10n.errorTitle);
              return;
            }
            Navigator.pop(
              context,
              _ExpenseInput(
                categoryId: categoryId!,
                methodId: methodId!,
                amountCentimes: parsed,
                description: description.text,
              ),
            );
          } on FormatException {
            setState(() => error = context.l10n.errorTitle);
          }
        },
        child: Text(context.l10n.financeSave),
      ),
    ],
  );
}
