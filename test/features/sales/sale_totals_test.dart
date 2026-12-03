import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/sales/domain/sale.dart';

void main() {
  group('SaleTotals.compute', () {
    test('calcule quantites decimales, cout et remise de ligne', () {
      final totals = SaleTotals.compute(
        lines: const [
          SaleTotalsLine(
            qtyMilli: 1500,
            unitPriceCentimes: 1234,
            costUnitCentimes: 800,
            discountCentimes: 51,
          ),
        ],
      );

      expect(totals.lineTotals, [1800]);
      expect(totals.lineDiscounts, [51]);
      expect(totals.subtotalCentimes, 1800);
      expect(totals.totalCentimes, 1800);
      expect(totals.costTotalCentimes, 1200);
    });

    test('plafonne les remises de ligne et globale', () {
      final totals = SaleTotals.compute(
        lines: const [
          SaleTotalsLine(
            qtyMilli: 1000,
            unitPriceCentimes: 1500,
            costUnitCentimes: 1000,
            discountCentimes: 9999,
          ),
          SaleTotalsLine(
            qtyMilli: 1000,
            unitPriceCentimes: 500,
            costUnitCentimes: 250,
            discountCentimes: -100,
          ),
        ],
        discountType: 'amount',
        discountValue: 9999,
      );

      expect(totals.lineDiscounts, [1500, 0]);
      expect(totals.lineTotals, [0, 500]);
      expect(totals.subtotalCentimes, 500);
      expect(totals.discountCentimes, 500);
      expect(totals.totalCentimes, 0);
    });

    test('applique une remise en pourcentage en points de base', () {
      final totals = SaleTotals.compute(
        lines: const [
          SaleTotalsLine(
            qtyMilli: 4000,
            unitPriceCentimes: 1500,
            costUnitCentimes: 1000,
          ),
        ],
        discountType: 'percent',
        discountValue: 1000,
      );

      expect(totals.subtotalCentimes, 6000);
      expect(totals.discountCentimes, 600);
      expect(totals.totalCentimes, 5400);
    });

    test('reduit la TVA incluse au prorata de la remise globale', () {
      final totals = SaleTotals.compute(
        lines: const [
          SaleTotalsLine(
            qtyMilli: 1000,
            unitPriceCentimes: 12000,
            costUnitCentimes: 7000,
            taxRateBp: 2000,
          ),
        ],
        discountType: 'percent',
        discountValue: 1000,
      );

      expect(totals.totalCentimes, 10800);
      expect(totals.taxCentimes, 1800);
    });
  });
}
