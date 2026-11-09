import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/values/money.dart';
import '../../../core/values/quantity.dart';
import '../../../shared/widgets/app_card.dart';
import '../data/product_image_service.dart';
import '../domain/product.dart';
import 'barcode_scanner_screen.dart';
import 'products_providers.dart';

/// Creation et modification d'un produit.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({this.productId, super.key});

  /// `null` = creation.
  final String? productId;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ProductImageService _images = ProductImageService();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _nameAr = TextEditingController();
  final TextEditingController _barcode = TextEditingController();
  final TextEditingController _barcodeCarton = TextEditingController();
  final TextEditingController _unitsPerCarton = TextEditingController();
  final TextEditingController _priceRetail = TextEditingController();
  final TextEditingController _priceSemi = TextEditingController();
  final TextEditingController _priceWholesale = TextEditingController();
  final TextEditingController _priceCarton = TextEditingController();
  final TextEditingController _minStock = TextEditingController();
  final TextEditingController _openingStock = TextEditingController();
  final TextEditingController _openingCost = TextEditingController();

  String? _unitId;
  String? _categoryId;
  String? _imagePath;
  bool _trackStock = true;
  bool _busy = false;
  bool _loaded = false;
  String? _error;

  bool get _isEditing => widget.productId != null;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _nameAr,
      _barcode,
      _barcodeCarton,
      _unitsPerCarton,
      _priceRetail,
      _priceSemi,
      _priceWholesale,
      _priceCarton,
      _minStock,
      _openingStock,
      _openingCost,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fill(Product product) {
    _name.text = product.name;
    _nameAr.text = product.nameAr ?? '';
    _barcode.text = product.barcode ?? '';
    _barcodeCarton.text = product.barcodeCarton ?? '';
    _unitsPerCarton.text = product.unitsPerCarton?.toString() ?? '';
    _priceRetail.text = (product.priceRetailCentimes / 100).toStringAsFixed(2);
    _priceSemi.text = product.priceSemiWholesaleCentimes == null
        ? ''
        : (product.priceSemiWholesaleCentimes! / 100).toStringAsFixed(2);
    _priceWholesale.text = product.priceWholesaleCentimes == null
        ? ''
        : (product.priceWholesaleCentimes! / 100).toStringAsFixed(2);
    _priceCarton.text = product.priceCartonCentimes == null
        ? ''
        : (product.priceCartonCentimes! / 100).toStringAsFixed(2);
    _minStock.text = product.minStock.format();
    _unitId = product.unitId;
    _categoryId = product.categoryId;
    _imagePath = product.imagePath;
    _trackStock = product.trackStock;
  }

  int? _parseMoney(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return Money.parse(trimmed).centimes;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null) {
      return;
    }
    final relative = await _images.save(picked.path);
    setState(() => _imagePath = relative);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_unitId == null) {
      setState(() => _error = l10n.commonRequired);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final service = ref.read(productServiceProvider);
    try {
      final retail = _parseMoney(_priceRetail.text) ?? 0;
      final minStock = _minStock.text.trim().isEmpty
          ? 0
          : Quantity.parse(_minStock.text).milli;

      if (_isEditing) {
        await service.update(
          id: widget.productId!,
          name: _name.text,
          nameAr: _nameAr.text,
          unitId: _unitId!,
          categoryId: _categoryId,
          barcode: _barcode.text,
          barcodeCarton: _barcodeCarton.text,
          unitsPerCarton: int.tryParse(_unitsPerCarton.text.trim()),
          priceRetailCentimes: retail,
          priceSemiWholesaleCentimes: _parseMoney(_priceSemi.text),
          priceWholesaleCentimes: _parseMoney(_priceWholesale.text),
          priceCartonCentimes: _parseMoney(_priceCarton.text),
          minStockMilli: minStock,
          trackStock: _trackStock,
          imagePath: _imagePath,
        );
      } else {
        await service.create(
          name: _name.text,
          nameAr: _nameAr.text,
          unitId: _unitId!,
          categoryId: _categoryId,
          barcode: _barcode.text,
          barcodeCarton: _barcodeCarton.text,
          unitsPerCarton: int.tryParse(_unitsPerCarton.text.trim()),
          priceRetailCentimes: retail,
          priceSemiWholesaleCentimes: _parseMoney(_priceSemi.text),
          priceWholesaleCentimes: _parseMoney(_priceWholesale.text),
          priceCartonCentimes: _parseMoney(_priceCarton.text),
          minStockMilli: minStock,
          trackStock: _trackStock,
          imagePath: _imagePath,
          openingStock: _openingStock.text.trim().isEmpty
              ? null
              : Quantity.parse(_openingStock.text),
          openingUnitCostCentimes: _parseMoney(_openingCost.text),
        );
      }

      if (!mounted) {
        return;
      }
      invalidateStockViews(ref);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? l10n.productUpdated : l10n.productCreated),
        ),
      );
      Navigator.of(context).pop(true);
    } on FormatException {
      setState(() {
        _busy = false;
        _error = l10n.importInvalidQuantity;
      });
    } on AppFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _error = failure is ConflictFailure
            ? l10n.licenseInvalid
            : l10n.errorTitle;
      });
    }
  }

  Future<void> _archive() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.productArchive),
        content: Text(l10n.productArchiveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.productArchive),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await ref.read(productServiceProvider).archive(widget.productId!);
    if (!mounted) {
      return;
    }
    invalidateStockViews(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.productArchived)));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final units = ref.watch(unitsProvider).asData?.value ?? const <Unit>[];
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? const <Category>[];

    if (_unitId == null && units.isNotEmpty) {
      _unitId = units.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.productEdit : l10n.productNew),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _archive,
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.productArchive,
            ),
        ],
      ),
      body: _isEditing
          ? _buildEditBody(units, categories)
          : _buildForm(units, categories),
    );
  }

  Widget _buildEditBody(List<Unit> units, List<Category> categories) {
    final product = ref.watch(productDetailProvider(widget.productId!));

    return product.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text(context.l10n.errorTitle)),
      data: (value) {
        if (value == null) {
          return Center(child: Text(context.l10n.errorTitle));
        }
        if (!_loaded) {
          _fill(value);
          _loaded = true;
        }
        return _buildForm(units, categories, product: value);
      },
    );
  }

  Widget _buildForm(
    List<Unit> units,
    List<Category> categories, {
    Product? product,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.productDetailInfo,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '${l10n.productName} *',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? l10n.commonRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _nameAr,
                  decoration: InputDecoration(labelText: l10n.productNameAr),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _unitId,
                  decoration: InputDecoration(labelText: l10n.productUnit),
                  items: [
                    for (final unit in units)
                      DropdownMenuItem(
                        value: unit.id,
                        child: Text(
                          '${unit.displayName(arabic: Localizations.localeOf(context).languageCode == 'ar')} (${unit.symbol})',
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _unitId = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  decoration: InputDecoration(labelText: l10n.productCategory),
                  items: [
                    DropdownMenuItem(child: Text(l10n.productFilterAll)),
                    for (final category in categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          category.displayName(
                            arabic:
                                Localizations.localeOf(context).languageCode ==
                                'ar',
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productBarcode, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _barcode,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.productBarcode,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: () async {
                        final code = await BarcodeScannerScreen.open(context);
                        if (code != null) {
                          setState(() => _barcode.text = code);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _unitsPerCarton,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.productUnitsPerCarton,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _barcodeCarton,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.productCartonBarcode,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productPrices, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                _NumberField(
                  controller: _priceRetail,
                  label: '${l10n.productPriceRetail} *',
                ),
                const SizedBox(height: AppSpacing.sm),
                _NumberField(
                  controller: _priceSemi,
                  label: l10n.productPriceSemi,
                ),
                const SizedBox(height: AppSpacing.sm),
                _NumberField(
                  controller: _priceWholesale,
                  label: l10n.productPriceWholesale,
                ),
                const SizedBox(height: AppSpacing.sm),
                _NumberField(
                  controller: _priceCarton,
                  label: l10n.productPriceCarton,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.productDetailStock,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _trackStock,
                  title: Text(l10n.productTrackStock),
                  onChanged: (value) => setState(() => _trackStock = value),
                ),
                _NumberField(
                  controller: _minStock,
                  label: l10n.productMinStock,
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _NumberField(
                    controller: _openingStock,
                    label: l10n.productOpeningStock,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _NumberField(
                    controller: _openingCost,
                    label: l10n.productOpeningCost,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productImage, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                FutureBuilder<File?>(
                  future: _images.resolve(_imagePath),
                  builder: (context, snapshot) {
                    final file = snapshot.data;
                    return Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0x141769E8),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: file == null
                              ? const Icon(
                                  Icons.image_outlined,
                                  color: Color(0xFF1769E8),
                                )
                              : Image.file(file, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OutlinedButton(
                                onPressed: _pickImage,
                                child: Text(l10n.productAddImage),
                              ),
                              if (_imagePath != null)
                                TextButton(
                                  onPressed: () async {
                                    await _images.delete(_imagePath);
                                    setState(() => _imagePath = null);
                                  },
                                  child: Text(l10n.productRemoveImage),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          if (_isEditing && product != null) ...[
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.productVariants,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  for (final variant in product.variants)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        variant.displayLabel(l10n.productStandardVariant),
                      ),
                      subtitle: variant.barcode == null
                          ? null
                          : Text(variant.barcode!),
                      trailing: Text(
                        '${variant.stock.format()} ${product.unitSymbol}',
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _addVariant(product),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.productVariantAdd),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.productSave),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _addVariant(Product product) async {
    final l10n = context.l10n;
    final label = TextEditingController();
    final size = TextEditingController();
    final color = TextEditingController();
    final barcode = TextEditingController();
    final stock = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.productVariantAdd),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: label,
                decoration: InputDecoration(
                  labelText: l10n.productVariantLabel,
                ),
              ),
              TextField(
                controller: size,
                decoration: InputDecoration(labelText: l10n.productVariantSize),
              ),
              TextField(
                controller: color,
                decoration: InputDecoration(
                  labelText: l10n.productVariantColor,
                ),
              ),
              TextField(
                controller: barcode,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.productVariantBarcode,
                ),
              ),
              TextField(
                controller: stock,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.productVariantStock,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) {
      label.dispose();
      size.dispose();
      color.dispose();
      barcode.dispose();
      stock.dispose();
      return;
    }

    try {
      await ref
          .read(productServiceProvider)
          .addVariant(
            productId: product.id,
            label: label.text,
            size: size.text,
            color: color.text,
            barcode: barcode.text,
            openingStock: stock.text.trim().isEmpty
                ? null
                : Quantity.parse(stock.text),
          );
      ref.invalidate(productDetailProvider(product.id));
      ref.invalidate(productsProvider);
    } on AppFailure {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.errorTitle)));
      }
    }
    label.dispose();
    size.dispose();
    color.dispose();
    barcode.dispose();
    stock.dispose();
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return null;
        }
        try {
          Quantity.parse(text);
          return null;
        } on FormatException {
          return context.l10n.importInvalidQuantity;
        }
      },
    );
  }
}
