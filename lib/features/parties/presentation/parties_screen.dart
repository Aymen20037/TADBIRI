import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/values/money.dart';
import '../../../core/values/price_tier.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../purchases/domain/purchase.dart';
import '../../sales/domain/sale.dart';
import '../../sales/presentation/sales_providers.dart';
import '../domain/party.dart';
import 'parties_providers.dart';

enum PartyKind { customer, supplier }

class PartiesScreen extends ConsumerWidget {
  const PartiesScreen({required this.kind, super.key});

  final PartyKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final customers = kind == PartyKind.customer
        ? ref.watch(customersListProvider)
        : null;
    final suppliers = kind == PartyKind.supplier
        ? ref.watch(suppliersListProvider)
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          kind == PartyKind.customer ? l10n.moreCustomers : l10n.moreSuppliers,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                labelText: l10n.search,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) {
                if (kind == PartyKind.customer) {
                  ref.read(customerSearchProvider.notifier).setQuery(value);
                } else {
                  ref.read(supplierSearchProvider.notifier).setQuery(value);
                }
              },
            ),
          ),
          Expanded(
            child: kind == PartyKind.customer
                ? customers!.when(
                    loading: _loading,
                    error: (error, _) => _error(context, ref, error),
                    data: (items) => _CustomerList(items: items),
                  )
                : suppliers!.when(
                    loading: _loading,
                    error: (error, _) => _error(context, ref, error),
                    data: (items) => _SupplierList(items: items),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, ref),
        icon: const Icon(Icons.add),
        label: Text(
          kind == PartyKind.customer ? l10n.customerNew : l10n.supplierNew,
        ),
      ),
    );
  }

  Widget _loading() => const Center(child: CircularProgressIndicator());

  Widget _error(BuildContext context, WidgetRef ref, Object error) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      EmptyState(
        icon: Icons.error_outline,
        title: context.l10n.errorTitle,
        body: error.toString(),
      ),
      TextButton(
        onPressed: () => kind == PartyKind.customer
            ? ref.invalidate(customersListProvider)
            : ref.invalidate(suppliersListProvider),
        child: Text(context.l10n.commonRetry),
      ),
    ],
  );

  Future<void> _openForm(BuildContext context, WidgetRef ref) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _PartyFormDialog(kind: kind),
    );
    if (saved == true) {
      ref.invalidate(customersListProvider);
      ref.invalidate(suppliersListProvider);
      ref.invalidate(customersProvider);
    }
  }
}

class _CustomerList extends ConsumerWidget {
  const _CustomerList({required this.items});
  final List<Customer> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline,
        title: context.l10n.customerEmpty,
        body: context.l10n.customerEmptyBody,
      );
    }
    final currency = ref.watch(currencySymbolProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final customer = items[index];
        return AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(customer.name),
            subtitle: Text(customer.phone ?? context.l10n.customerNoPhone),
            trailing: Text(
              Money(customer.balanceCentimes).format(symbol: currency),
              style: TextStyle(
                color: customer.balanceCentimes > 0
                    ? Theme.of(context).colorScheme.error
                    : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _CustomerDetails(customer: customer),
            ),
            onLongPress: () async {
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => _PartyFormDialog(
                  kind: PartyKind.customer,
                  customer: customer,
                ),
              );
              if (saved == true) {
                ref.invalidate(customersListProvider);
                ref.invalidate(customersProvider);
              }
            },
          ),
        );
      },
    );
  }
}

class _SupplierList extends ConsumerWidget {
  const _SupplierList({required this.items});
  final List<Supplier> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.local_shipping_outlined,
        title: context.l10n.supplierEmpty,
        body: context.l10n.supplierEmptyBody,
      );
    }
    final currency = ref.watch(currencySymbolProvider);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final supplier = items[index];
        return AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.local_shipping_outlined),
            ),
            title: Text(supplier.name),
            subtitle: Text(supplier.companyName ?? supplier.phone ?? ''),
            trailing: Text(
              Money(supplier.balanceCentimes).format(symbol: currency),
              style: TextStyle(
                color: supplier.balanceCentimes > 0
                    ? Theme.of(context).colorScheme.error
                    : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _SupplierDetails(supplier: supplier),
            ),
            onLongPress: () async {
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => _PartyFormDialog(
                  kind: PartyKind.supplier,
                  supplier: supplier,
                ),
              );
              if (saved == true) {
                ref.invalidate(suppliersListProvider);
              }
            },
          ),
        );
      },
    );
  }
}

class _PartyFormDialog extends ConsumerStatefulWidget {
  const _PartyFormDialog({required this.kind, this.customer, this.supplier});
  final PartyKind kind;
  final Customer? customer;
  final Supplier? supplier;

  @override
  ConsumerState<_PartyFormDialog> createState() => _PartyFormDialogState();
}

class _PartyFormDialogState extends ConsumerState<_PartyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _company;
  late final TextEditingController _credit;
  late PriceTier _tier;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.customer?.name ?? widget.supplier?.name ?? '',
    );
    _phone = TextEditingController(
      text: widget.customer?.phone ?? widget.supplier?.phone ?? '',
    );
    _city = TextEditingController(
      text: widget.customer?.city ?? widget.supplier?.city ?? '',
    );
    _company = TextEditingController(text: widget.supplier?.companyName ?? '');
    _credit = TextEditingController(
      text: widget.customer == null
          ? ''
          : Money(widget.customer!.creditLimitCentimes)
                .format(withSymbol: false),
    );
    _tier = widget.customer?.priceTier ?? PriceTier.retail;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _company.dispose();
    _credit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.customer != null || widget.supplier != null;
    return AlertDialog(
      title: Text(
        widget.kind == PartyKind.customer
            ? (editing ? l10n.customerEdit : l10n.customerNew)
            : (editing ? l10n.supplierEdit : l10n.supplierNew),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.partyName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.commonRequired
                    : null,
              ),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l10n.partyPhone),
              ),
              TextFormField(
                controller: _city,
                decoration: InputDecoration(labelText: l10n.partyCity),
              ),
              if (widget.kind == PartyKind.supplier)
                TextFormField(
                  controller: _company,
                  decoration: InputDecoration(labelText: l10n.supplierCompany),
                ),
              if (widget.kind == PartyKind.customer) ...[
                DropdownButtonFormField<PriceTier>(
                  initialValue: _tier,
                  decoration: InputDecoration(labelText: l10n.posPriceTier),
                  items: [
                    for (final tier in PriceTier.values)
                      DropdownMenuItem(value: tier, child: Text(tier.dbValue)),
                  ],
                  onChanged: (value) => _tier = value ?? _tier,
                ),
                TextFormField(
                  controller: _credit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.customerCreditLimit,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.commonSave),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final dao = ref.read(partiesDaoProvider);
      if (widget.kind == PartyKind.customer) {
        final limit = _credit.text.trim().isEmpty
            ? 0
            : Money.parse(_credit.text).centimes;
        if (widget.customer == null) {
          await dao.createCustomer(
            name: _name.text,
            phone: _phone.text,
            city: _city.text,
            priceTier: _tier,
            creditLimitCentimes: limit,
          );
        } else {
          await dao.updateCustomer(
            id: widget.customer!.id,
            name: _name.text,
            phone: _phone.text,
            city: _city.text,
            priceTier: _tier,
            creditLimitCentimes: limit,
          );
        }
      } else if (widget.supplier == null) {
        await dao.createSupplier(
          name: _name.text,
          phone: _phone.text,
          city: _city.text,
          companyName: _company.text,
        );
      } else {
        await dao.updateSupplier(
          id: widget.supplier!.id,
          name: _name.text,
          phone: _phone.text,
          city: _city.text,
          companyName: _company.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
        setState(() => _saving = false);
      }
    }
  }
}

class _CustomerDetails extends ConsumerWidget {
  const _CustomerDetails({required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(customerSalesProvider(customer.id));
    return _HistoryDialog(
      title: customer.name,
      balance: customer.balanceCentimes,
      history: sales.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (error, _) => [Text(error.toString())],
        data: (items) => [for (final item in items) _SaleHistory(sale: item)],
      ),
    );
  }
}

class _SupplierDetails extends ConsumerWidget {
  const _SupplierDetails({required this.supplier});
  final Supplier supplier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchases = ref.watch(supplierPurchasesProvider(supplier.id));
    return _HistoryDialog(
      title: supplier.name,
      balance: supplier.balanceCentimes,
      history: purchases.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (error, _) => [Text(error.toString())],
        data: (items) => [
          for (final item in items) _PurchaseHistory(purchase: item),
        ],
      ),
    );
  }
}

class _HistoryDialog extends ConsumerWidget {
  const _HistoryDialog({
    required this.title,
    required this.balance,
    required this.history,
  });
  final String title;
  final int balance;
  final List<Widget> history;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.l10n.partyBalance}: '
            '${Money(balance).format(symbol: ref.watch(currencySymbolProvider))}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Divider(height: 24),
          Text(context.l10n.partyHistory),
          const SizedBox(height: 8),
          Flexible(
            child: history.isEmpty
                ? Text(context.l10n.partyNoHistory)
                : ListView(shrinkWrap: true, children: history),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonClose),
      ),
    ],
  );
}

class _SaleHistory extends StatelessWidget {
  const _SaleHistory({required this.sale});
  final Sale sale;
  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(sale.number),
    subtitle: Text(sale.soldAt.toLocal().toString().substring(0, 16)),
    trailing: Text(Money(sale.totalCentimes).format()),
  );
}

class _PurchaseHistory extends StatelessWidget {
  const _PurchaseHistory({required this.purchase});
  final Purchase purchase;
  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(purchase.number),
    subtitle: Text(purchase.orderedAt.toLocal().toString().substring(0, 16)),
    trailing: Text(Money(purchase.totalCentimes).format()),
  );
}
