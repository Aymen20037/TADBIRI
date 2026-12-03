import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/values/money.dart';
import '../../../core/values/price_tier.dart';
import '../../../core/values/quantity.dart';
import '../../../shared/widgets/app_card.dart';
import '../../products/presentation/products_providers.dart';
import '../../products/domain/product.dart';
import 'pos_controller.dart';
import 'sales_providers.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _paidController = TextEditingController();
  String _methodId = 'pm_cash';
  bool _saving = false;

  @override
  void dispose() {
    _discountController.dispose();
    _paidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cart = ref.watch(posCartProvider);
    final totals = cart.totals;
    final currency = ref.watch(currencySymbolProvider);
    final customers = ref.watch(customersProvider);
    final methods = ref.watch(paymentMethodsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _leavePos),
        title: Text(l10n.posTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<PriceTier>(
            initialValue: cart.priceTier,
            decoration: InputDecoration(labelText: l10n.posPriceTier),
            items: [
              for (final tier in PriceTier.values)
                DropdownMenuItem(
                  value: tier,
                  child: Text(_tierLabel(context, tier)),
                ),
            ],
            onChanged: (tier) {
              if (tier != null) {
                ref.read(posCartProvider.notifier).setPriceTier(tier);
              }
            },
          ),
          const SizedBox(height: 12),
          customers.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _InlineLoadError(
              message: error.toString(),
              onRetry: () => ref.invalidate(customersProvider),
            ),
            data: (items) => DropdownButtonFormField<String?>(
              initialValue: cart.customer?.id,
              decoration: InputDecoration(labelText: l10n.posCustomer),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.saleWalkInCustomer),
                ),
                for (final customer in items)
                  DropdownMenuItem<String?>(
                    value: customer.id,
                    child: Text(customer.name),
                  ),
              ],
              onChanged: (id) {
                final customer = id == null
                    ? null
                    : items.firstWhere((item) => item.id == id);
                ref.read(posCartProvider.notifier).setCustomer(customer);
              },
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.posCart,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: _showProductPicker,
                icon: const Icon(Icons.add),
                label: Text(l10n.posAddProduct),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (cart.lines.isEmpty)
            AppCard(child: Text(l10n.posEmptyCart))
          else
            for (final line in cart.lines) ...[
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.product.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${Money(line.unitPriceCentimes).format(symbol: currency)} × '
                            '${Quantity(line.qtyMilli).format()} ${line.product.unitSymbol}',
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.posQuantity,
                      onPressed: () => _editQuantity(line),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: l10n.posRemove,
                      onPressed: () => ref
                          .read(posCartProvider.notifier)
                          .removeLine(line.variantId),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 12),
          TextField(
            controller: _discountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.posDiscountPercent,
              suffixText: '%',
            ),
            onChanged: (value) {
              try {
                ref
                    .read(posCartProvider.notifier)
                    .setDiscountBp(
                      value.trim().isEmpty ? 0 : Money.parse(value).centimes,
                    );
              } on FormatException {
                ref.read(posCartProvider.notifier).setDiscountBp(0);
              }
            },
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                _TotalRow(
                  label: l10n.saleTotal,
                  value: Money(totals.totalCentimes).format(symbol: currency),
                  emphasized: true,
                ),
                if (totals.discountCentimes > 0)
                  _TotalRow(
                    label: l10n.posDiscount,
                    value:
                        '-${Money(totals.discountCentimes).format(symbol: currency)}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          methods.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _InlineLoadError(
              message: error.toString(),
              onRetry: () => ref.invalidate(paymentMethodsProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return _InlineLoadError(
                  message: l10n.posNoPaymentMethods,
                  onRetry: () => ref.invalidate(paymentMethodsProvider),
                );
              }
              final selected = items.any((item) => item.id == _methodId)
                  ? _methodId
                  : items.first.id;
              _methodId = selected;
              return DropdownButtonFormField<String>(
                key: ValueKey(selected),
                initialValue: selected,
                decoration: InputDecoration(labelText: l10n.posPaymentMethod),
                items: [
                  for (final method in items)
                    DropdownMenuItem(
                      value: method.id,
                      child: Text(method.name),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) {
                    setState(() => _methodId = id);
                  }
                },
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _paidController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.posPaidAmount,
              suffixText: currency,
              helperText: l10n.posCreditHint,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () {
                _paidController.text = Money(totals.totalCentimes)
                    .format(withSymbol: false);
              },
              child: Text(l10n.posPayFull),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: cart.lines.isEmpty || _saving ? null : _checkout,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(l10n.posValidate),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _showProductPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const FractionallySizedBox(
        heightFactor: 0.8,
        child: _ProductPicker(),
      ),
    );
  }

  Future<void> _editQuantity(PosLine line) async {
    final controller = TextEditingController(
      text: Quantity(line.qtyMilli).format(),
    );
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.posQuantity),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              try {
                context.pop(Quantity.parse(controller.text).milli);
              } on FormatException {
                context.pop();
              }
            },
            child: Text(context.l10n.commonSave),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (value != null && mounted) {
      if (!line.product.allowsDecimals && value % 1000 != 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.posWholeQuantityRequired)),
        );
        return;
      }
      ref.read(posCartProvider.notifier).setQuantity(line.variantId, value);
    }
  }

  Future<void> _checkout() async {
    setState(() => _saving = true);
    try {
      final paid = _paidController.text.trim().isEmpty
          ? 0
          : Money.parse(_paidController.text).centimes;
      final sale = await ref
          .read(posCartProvider.notifier)
          .checkout(paidCentimes: paid, methodId: _methodId);
      ref.invalidate(salesListProvider);
      ref.invalidate(productsProvider);
      ref.invalidate(stockAlertsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.posSaved(sale.number))),
        );
        _leavePos();
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _tierLabel(BuildContext context, PriceTier tier) => switch (tier) {
    PriceTier.retail => context.l10n.priceTierRetail,
    PriceTier.semiWholesale => context.l10n.priceTierSemiWholesale,
    PriceTier.wholesale => context.l10n.priceTierWholesale,
    PriceTier.carton => context.l10n.priceTierCarton,
  };

  void _leavePos() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.sales);
    }
  }
}

class _ProductPicker extends ConsumerStatefulWidget {
  const _ProductPicker();

  @override
  ConsumerState<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends ConsumerState<_ProductPicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = ref.watch(currencySymbolProvider);
    final products = ref.watch(posProductsProvider(_query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.posSelectProduct,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: l10n.productSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: (value) => setState(() => _query = value.trim()),
              ),
            ],
          ),
        ),
        Expanded(
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _InlineLoadError(
              message: error.toString(),
              onRetry: () => ref.invalidate(posProductsProvider(_query)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: Text(
                    _query.isEmpty ? l10n.posNoProducts : l10n.productNoResults,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) =>
                    _ProductTile(product: items[index], currency: currency),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product, required this.currency});

  final Product product;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      title: Text(product.name),
      subtitle: Text(
        '${Money(product.priceRetailCentimes).format(symbol: currency)} · '
        '${context.l10n.productStockOf}: ${product.totalStock.format()} ${product.unitSymbol}',
      ),
      trailing: product.variants.length > 1
          ? const Icon(Icons.expand_more)
          : const Icon(Icons.add_circle_outline),
      onTap: () async {
        var variant = product.defaultVariant;
        if (product.variants.length > 1) {
          variant = await showDialog<ProductVariant>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(context.l10n.productVariants),
              children: [
                for (final item in product.variants)
                  SimpleDialogOption(
                    onPressed: () => context.pop(item),
                    child: Text(
                      '${item.displayLabel(context.l10n.productStandardVariant)} · '
                      '${Quantity(item.stockMilli).format()} ${product.unitSymbol}',
                    ),
                  ),
              ],
            ),
          );
        }
        if (variant == null || !context.mounted) {
          return;
        }
        ref
            .read(posCartProvider.notifier)
            .addProduct(product, variantId: variant.id);
        context.pop();
      },
    );
  }
}

class _InlineLoadError extends StatelessWidget {
  const _InlineLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
      ],
    ),
  );
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized ? Theme.of(context).textTheme.titleLarge : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
