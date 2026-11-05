// ignore_for_file: prefer_const_constructors
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/values/quantity.dart';

void main() {
  group('Quantity.parse', () {
    test('accepte les decimales (vente au poids)', () {
      expect(Quantity.parse('0,250').milli, 250);
      expect(Quantity.parse('1.750').milli, 1750);
      expect(Quantity.parse('3').milli, 3000);
    });

    test('convertit les chiffres arabo-indiens', () {
      expect(Quantity.parse('٢,٥').milli, 2500);
    });

    test('arrondit au millieme au-dela de trois decimales', () {
      expect(Quantity.parse('1,2345').milli, 1235);
      expect(Quantity.parse('1,2344').milli, 1234);
    });

    test('refuse une saisie invalide', () {
      expect(() => Quantity.parse(''), throwsFormatException);
      expect(() => Quantity.parse('.'), throwsFormatException);
      expect(() => Quantity.parse('1.2.3'), throwsFormatException);
    });
  });

  group('Quantity.format', () {
    test('retire les zeros de fin', () {
      expect(Quantity(2500).format(), '2,5');
      expect(Quantity(3000).format(), '3');
      expect(Quantity(250).format(), '0,25');
    });

    test('conserve les decimales demandees', () {
      expect(
        Quantity(2500).format(decimals: 3, trimTrailingZeros: false),
        '2,500',
      );
    });
  });

  group('Arithmetique des quantites', () {
    test('additionne et soustrait exactement', () {
      final stock = Quantity.parse('0,1') + Quantity.parse('0,2');
      expect(stock.milli, 300);
      expect(stock.format(), '0,3');
    });

    test('fromUnits convertit les unites en milli-unites', () {
      expect(Quantity.fromUnits(2.5).milli, 2500);
    });

    test('compare deux quantites', () {
      expect(Quantity.parse('0,250') == Quantity.parse('0,25'), isTrue);
      expect(Quantity.parse('1') > Quantity.parse('0,999'), isTrue);
    });
  });
}
