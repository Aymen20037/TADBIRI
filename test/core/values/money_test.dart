// ignore_for_file: prefer_const_constructors
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/values/money.dart';

void main() {
  group('Money.parse', () {
    test('accepte le separateur decimal virgule', () {
      expect(Money.parse('12,50').centimes, 1250);
      expect(Money.parse('12.50').centimes, 1250);
      expect(Money.parse('12').centimes, 1200);
      expect(Money.parse('0,05').centimes, 5);
    });

    test('ignore les separateurs de milliers', () {
      expect(Money.parse('1 234,56').centimes, 123456);
      expect(Money.parse('1.234,56').centimes, 123456);
      expect(Money.parse('1,234.56').centimes, 123456);
    });

    test('gere les montants negatifs (avoirs, remboursements)', () {
      expect(Money.parse('-15,75').centimes, -1575);
    });

    test('convertit les chiffres arabo-indiens', () {
      expect(Money.parse('١٥٠,٥٠').centimes, 15050);
      expect(Money.parse('۱۵۰').centimes, 15000);
    });

    test('arrondit au-dela de deux decimales sans troncature', () {
      expect(Money.parse('1,234').centimes, 123);
      expect(Money.parse('1,235').centimes, 124);
      expect(Money.parse('1,239').centimes, 124);
    });

    test('refuse une saisie vide ou invalide', () {
      expect(() => Money.parse(''), throwsFormatException);
      expect(() => Money.parse('   '), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
      expect(() => Money.parse('-'), throwsFormatException);
    });
  });

  group('Money.format', () {
    test('affiche deux decimales avec le symbole', () {
      expect(Money(1250).format(), contains('12,50'));
      expect(Money(1250).format(), contains('DH'));
      expect(Money(-1575).format(), contains('15,75'));
    });

    test('sans symbole', () {
      expect(Money(100000).format(withSymbol: false), '1000.00');
    });
  });

  group('Money.divideRound', () {
    test('arrondit le demi vers l\'exterieur', () {
      expect(Money.divideRound(5, 10), 1);
      expect(Money.divideRound(4, 10), 0);
      expect(Money.divideRound(-5, 10), -1);
      expect(Money.divideRound(15, 10), 2);
    });

    test('rejette la division par zero', () {
      expect(() => Money.divideRound(1, 0), throwsArgumentError);
    });
  });

  group('TVA et arithmetique', () {
    test('applique un taux en points de base', () {
      // 20 % de 100,00 DH
      expect(Money(10000).applyRateBasisPoints(2000).centimes, 2000);
      // Arrondi : 20 % de 0,01 DH -> 0 (0,2 centime)
      expect(Money(1).applyRateBasisPoints(2000).centimes, 0);
      // 20 % de 0,05 DH -> 1 centime
      expect(Money(5).applyRateBasisPoints(2000).centimes, 1);
    });

    test('additionne sans perte de precision', () {
      final total = [Money(10), Money(20), Money(30)].reduce((a, b) => a + b);
      expect(total.centimes, 60);
    });

    test('conserve l\'egalite et le tri', () {
      expect(const Money(100), const Money(100));
      expect(const Money(100).compareTo(const Money(50)), greaterThan(0));
      expect(const Money(10) < const Money(20), isTrue);
    });
  });
}
