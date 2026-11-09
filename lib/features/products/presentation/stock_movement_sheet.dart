import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/values/quantity.dart';
import '../../inventory/domain/stock_movement.dart';
import '../domain/product.dart';
import 'products_providers.dart';

/// Formulaire de mouvement de stock (entree, sortie, ajustement, perte).
///
/// L'ajustement se saisit en **stock final** (ce que le commercant constate),
/// pas en delta : c'est ainsi qu'on compte un inventaire. Le service calcule
/// l'ecart et refuse d'ecrire un mouvement inutile.
Future<bool> showStockMovementSheet(
  BuildContext context, {
  required WidgetRef ref,
  required Product product,
  ProductVariant? variant,
  StockMovementType initialType = StockMovementType.purchaseIn,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: _StockMovementForm(
        product: product,
        initialVariant: variant,
        initialType: initialType,
      ),
    ),
  );
  return result ?? false;
}

class _StockMovementForm extends ConsumerStatefulWidget {
  const _StockMovementForm({
    required this.product,
    required this.initialType,
    this.initialVariant,
  });

  final Product product;
  final ProductVariant? initialVariant;
  final StockMovementType initialType;

  @override
  ConsumerState<_StockMovementForm> createState() => _StockMovementFormState();
}

class _StockMovementFormState extends ConsumerState<_StockMovementForm> {
  late ProductVariant _variant;
  late StockMovementType _type;
  final TextEditingController _quantity = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  final TextEditingController _note = TextEditingController();

  bool _busy = false;
  String? _error;

  static const List<StockMovementType> _selectableTypes = [
    StockMovementType.purchaseIn,
    StockMovementType.saleOut,
    StockMovementType.adjustmentIn,
    StockMovementType.damageOut,
  ];

  @override
  void initState() {
    super.initState();
    _variant = widget.initialVariant ?? widget.product.defaultVariant!;
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  String _typeLabel(String Function() standard) {
    final l10n = context.l10n;
    switch (_type) {
      case StockMovementType.opening:
        return l10n.stockTypeOpening;
      case StockMovementType.purchaseIn:
        return l10n.stockTypePurchaseIn;
      case StockMovementType.saleOut:
        return l10n.stockTypeSaleOut;
      case StockMovementType.adjustmentIn:
        return l10n.stockTypeAdjustmentIn;
      case StockMovementType.adjustmentOut:
        return l10n.stockTypeAdjustmentOut;
      case StockMovementType.damageOut:
        return l10n.stockTypeDamageOut;
      case StockMovementType.inventoryGain:
        return l10n.stockTypeInventoryGain;
      case StockMovementType.inventoryLoss:
        return l10n.stockTypeInventoryLoss;
      case StockMovementType.purchaseReturnOut:
        return l10n.stockTypePurchaseIn;
      case StockMovementType.saleReturnIn:
        return l10n.stockTypeSaleOut;
    }
  }

  bool get _isAdjustment => _type == StockMovementType.adjustmentIn;

  Future<void> _submit() async {
    final l10n = context.l10n;
    final service = ref.read(stockServiceProvider);

    final Quantity quantity;
    try {
      quantity = Quantity.parse(_quantity.text);
    } on FormatException {
      setState(() => _error = l10n.importInvalidQuantity);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_isAdjustment) {
        await service.adjustToCounted(
          variantId: _variant.id,
          counted: quantity,
          reason: _reason.text.trim().isEmpty
              ? l10n.stockAdjust
              : _reason.text.trim(),
        );
      } else {
        await service.record(
          variantId: _variant.id,
          type: _type,
          quantity: quantity,
          reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        );
      }

      if (!mounted) {
        return;
      }
      invalidateStockViews(ref);
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.stockMovementSaved)));
    } on AppFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _error =
            failure is ConflictFailure &&
                failure.reason == ConflictReason.insufficientStock
            ? l10n.stockInsufficient
            : l10n.errorTitle;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final unit = widget.product.unitSymbol;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.stockAdjustTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(widget.product.name, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          if (widget.product.variants.length > 1)
            DropdownButtonFormField<String>(
              initialValue: _variant.id,
              decoration: InputDecoration(labelText: l10n.productVariants),
              items: [
                for (final variant in widget.product.variants)
                  DropdownMenuItem(
                    value: variant.id,
                    child: Text(
                      variant.displayLabel(l10n.productStandardVariant),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _variant = widget.product.variants.firstWhere(
                    (variant) => variant.id == value,
                  );
                });
              },
            ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<StockMovementType>(
            initialValue: _type,
            decoration: InputDecoration(labelText: l10n.stockReason),
            items: [
              for (final type in _selectableTypes)
                DropdownMenuItem(
                  value: type,
                  child: Text(_typeLabel(() => '')),
                ),
            ],
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() => _type = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _quantity,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _isAdjustment
                  ? l10n.stockNewValue
                  : l10n.stockQuantity,
              suffixText: unit,
              helperText:
                  '${l10n.stockCurrent} : ${_variant.stock.format()} $unit',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _reason,
            decoration: InputDecoration(
              labelText: _type.requiresReason
                  ? '${l10n.stockReason} *'
                  : l10n.stockReason,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _note,
            decoration: InputDecoration(labelText: l10n.stockNote),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.stockSaveMovement),
          ),
        ],
      ),
    );
  }
}
