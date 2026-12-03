import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/values/price_tier.dart';
import '../../../core/values/rounding.dart';
import '../../parties/domain/party.dart';
import '../../products/domain/product.dart';
import '../domain/sale.dart';
import '../domain/sales_service.dart';
import 'sales_providers.dart';

class PosLine {
  const PosLine({
    required this.product,
    required this.variantId,
    required this.qtyMilli,
    required this.unitPriceCentimes,
  });

  final Product product;
  final String variantId;
  final int qtyMilli;
  final int unitPriceCentimes;

  PosLine copyWith({int? qtyMilli, int? unitPriceCentimes}) => PosLine(
    product: product,
    variantId: variantId,
    qtyMilli: qtyMilli ?? this.qtyMilli,
    unitPriceCentimes: unitPriceCentimes ?? this.unitPriceCentimes,
  );
}

class PosCartState {
  const PosCartState({
    this.lines = const [],
    this.priceTier = PriceTier.retail,
    this.customer,
    this.discountBp = 0,
  });

  final List<PosLine> lines;
  final PriceTier priceTier;
  final Customer? customer;
  final int discountBp;

  SaleTotals get totals => SaleTotals.compute(
    lines: [
      for (final line in lines)
        SaleTotalsLine(
          qtyMilli: line.qtyMilli,
          unitPriceCentimes: line.unitPriceCentimes,
          costUnitCentimes: line.product.costAvgCentimes,
        ),
    ],
    discountType: discountBp > 0 ? 'percent' : null,
    discountValue: discountBp > 0 ? discountBp : null,
  );

  PosCartState copyWith({
    List<PosLine>? lines,
    PriceTier? priceTier,
    Customer? customer,
    bool clearCustomer = false,
    int? discountBp,
  }) => PosCartState(
    lines: lines ?? this.lines,
    priceTier: priceTier ?? this.priceTier,
    customer: clearCustomer ? null : (customer ?? this.customer),
    discountBp: discountBp ?? this.discountBp,
  );
}

final NotifierProvider<PosController, PosCartState> posCartProvider =
    NotifierProvider<PosController, PosCartState>(PosController.new);

class PosController extends Notifier<PosCartState> {
  @override
  PosCartState build() => const PosCartState();

  void addProduct(Product product, {String? variantId}) {
    var variant = product.defaultVariant;
    if (variantId != null) {
      for (final candidate in product.variants) {
        if (candidate.id == variantId) {
          variant = candidate;
          break;
        }
      }
    }
    if (variant == null) {
      return;
    }
    final selectedVariant = variant;
    final index = state.lines.indexWhere(
      (line) => line.variantId == selectedVariant.id,
    );
    if (index >= 0) {
      final updated = [...state.lines];
      final current = updated[index];
      updated[index] = current.copyWith(qtyMilli: current.qtyMilli + 1000);
      state = state.copyWith(lines: updated);
      return;
    }
    state = state.copyWith(
      lines: [
        ...state.lines,
        PosLine(
          product: product,
          variantId: selectedVariant.id,
          qtyMilli: 1000,
          unitPriceCentimes: _priceFor(product, state.priceTier),
        ),
      ],
    );
  }

  void setQuantity(String variantId, int qtyMilli) {
    if (qtyMilli <= 0) {
      removeLine(variantId);
      return;
    }
    state = state.copyWith(
      lines: [
        for (final line in state.lines)
          if (line.variantId == variantId)
            line.copyWith(qtyMilli: qtyMilli)
          else
            line,
      ],
    );
  }

  void removeLine(String variantId) {
    state = state.copyWith(
      lines: state.lines.where((line) => line.variantId != variantId).toList(),
    );
  }

  void setPriceTier(PriceTier tier) {
    state = state.copyWith(
      priceTier: tier,
      lines: [
        for (final line in state.lines)
          line.copyWith(unitPriceCentimes: _priceFor(line.product, tier)),
      ],
    );
  }

  void setCustomer(Customer? customer) {
    if (customer == null) {
      state = state.copyWith(clearCustomer: true);
      return;
    }
    state = state.copyWith(customer: customer);
    setPriceTier(customer.priceTier);
  }

  void setDiscountBp(int value) {
    state = state.copyWith(discountBp: value.clamp(0, 10000));
  }

  Future<Sale> checkout({
    required int paidCentimes,
    required String methodId,
  }) async {
    final current = state;
    final sale = await ref
        .read(salesServiceProvider)
        .createSale(
          lines: [
            for (final line in current.lines)
              SaleLineInput(
                productId: line.product.id,
                variantId: line.variantId,
                qtyMilli: line.qtyMilli,
                unitPriceCentimes: line.unitPriceCentimes,
              ),
          ],
          customerId: current.customer?.id,
          priceTier: current.priceTier,
          discountType: current.discountBp > 0 ? 'percent' : null,
          discountValue: current.discountBp > 0 ? current.discountBp : null,
          payments: paidCentimes > 0
              ? [
                  SalePaymentInput(
                    amountCentimes: paidCentimes,
                    methodId: methodId,
                  ),
                ]
              : const [],
        );
    state = const PosCartState();
    return sale;
  }

  int _priceFor(Product product, PriceTier tier) {
    return switch (tier) {
      PriceTier.retail => product.priceRetailCentimes,
      PriceTier.semiWholesale =>
        product.priceSemiWholesaleCentimes ?? product.priceRetailCentimes,
      PriceTier.wholesale =>
        product.priceWholesaleCentimes ?? product.priceRetailCentimes,
      PriceTier.carton =>
        product.priceCartonCentimes != null &&
                product.unitsPerCarton != null &&
                product.unitsPerCarton! > 0
            ? divideRoundInt(
                product.priceCartonCentimes!,
                product.unitsPerCarton!,
              )
            : product.priceRetailCentimes,
    };
  }
}
