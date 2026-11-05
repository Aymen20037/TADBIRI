import 'package:intl/intl.dart';

import 'rounding.dart';

/// Montant monetaire **exact**, stocke en centimes.
///
/// Pourquoi des entiers : en virgule flottante, `0.1 + 0.2 != 0.3`. Sur des
/// milliers de lignes de vente, ces ecarts deviennent des erreurs de caisse et
/// des litiges. Le centime est l'unite de stockage, le dirham n'est qu'un
/// formatage d'affichage.
///
/// Convention TADBIRI : 1 dirham = 100 centimes (santim).
final class Money implements Comparable<Money> {
  const Money(this.centimes);

  /// Montant nul.
  static const Money zero = Money(0);

  /// Nombre de centimes (peut etre negatif : avoir, remboursement).
  final int centimes;

  bool get isZero => centimes == 0;
  bool get isNegative => centimes < 0;
  bool get isPositive => centimes > 0;

  Money operator +(Money other) => Money(centimes + other.centimes);

  Money operator -(Money other) => Money(centimes - other.centimes);

  Money operator *(int factor) => Money(centimes * factor);

  Money operator -() => Money(-centimes);

  /// Applique un taux en points de base (2000 = 20 %), arrondi au centime.
  Money applyRateBasisPoints(int basisPoints) =>
      Money(divideRound(centimes * basisPoints, 10000));

  bool operator <(Money other) => centimes < other.centimes;
  bool operator <=(Money other) => centimes <= other.centimes;
  bool operator >(Money other) => centimes > other.centimes;
  bool operator >=(Money other) => centimes >= other.centimes;

  @override
  int compareTo(Money other) => centimes.compareTo(other.centimes);

  @override
  bool operator ==(Object other) =>
      other is Money && other.centimes == centimes;

  @override
  int get hashCode => centimes.hashCode;

  /// Construit un montant depuis une saisie utilisateur.
  ///
  /// Accepte les separateurs courants au Maroc : `1 234,56`, `1234,56`,
  /// `1.234,56`, `1234.56`. Leve une [FormatException] si la valeur est
  /// inutilisable, afin que l'appelant affiche une erreur de validation.
  factory Money.parse(String input) {
    final normalized = normalizeDigits(input)
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
        .replaceAll(RegExp(r'[^\d,.\-]'), '');

    if (normalized.isEmpty ||
        normalized == '-' ||
        normalized == '.' ||
        normalized == ',') {
      throw const FormatException('Montant vide ou invalide');
    }

    final lastComma = normalized.lastIndexOf(',');
    final lastDot = normalized.lastIndexOf('.');

    String integerPart;
    String fractionPart;
    if (lastComma >= 0 && lastDot >= 0) {
      // Le separateur decimal est le plus a droite ; l'autre est un millier.
      final decimalIndex = lastComma > lastDot ? lastComma : lastDot;
      integerPart = normalized.substring(0, decimalIndex);
      fractionPart = normalized.substring(decimalIndex + 1);
    } else if (lastComma >= 0) {
      integerPart = normalized.substring(0, lastComma);
      fractionPart = normalized.substring(lastComma + 1);
    } else if (lastDot >= 0) {
      integerPart = normalized.substring(0, lastDot);
      fractionPart = normalized.substring(lastDot + 1);
    } else {
      integerPart = normalized;
      fractionPart = '';
    }

    integerPart = integerPart.replaceAll(RegExp(r'[.,]'), '');
    fractionPart = fractionPart.replaceAll(RegExp(r'[.,]'), '');

    final negative = integerPart.startsWith('-');
    integerPart = integerPart.replaceAll('-', '');
    if (integerPart.isEmpty && fractionPart.isEmpty) {
      throw const FormatException('Montant invalide');
    }

    if (fractionPart.length > 2) {
      // On ne fabrique pas de centimes a partir de 3+ decimales : on arrondit.
      final extended = int.parse(
        (integerPart.isEmpty ? '0' : integerPart) + fractionPart,
      );
      final value = divideRound(extended, 10);
      return Money(negative ? -value : value);
    }

    final units = int.parse(integerPart.isEmpty ? '0' : integerPart);
    final cents = int.parse(fractionPart.padRight(2, '0'));
    final total = units * 100 + cents;
    return Money(negative ? -total : total);
  }

  /// Partie entiere en dirhams (tronquee vers zero).
  int get majorUnits => centimes ~/ 100;

  /// Centimes residuels (0-99, toujours positif).
  int get minorUnits => centimes.remainder(100).abs();

  /// Affichage monetaire. Les chiffres latins sont utilises dans les deux
  /// langues (usage courant au Maroc), seul le symbole/disposition s'adapte.
  String format({String symbol = 'DH', bool withSymbol = true}) {
    final formatter = NumberFormat.currency(
      locale: 'fr_MA',
      symbol: symbol,
      decimalDigits: 2,
    );
    final value = centimes / 100;
    return withSymbol ? formatter.format(value) : value.toStringAsFixed(2);
  }

  @override
  String toString() => format();

  /// Voir [divideRoundInt] : regle unique partagee avec les quantites.
  static int divideRound(int numerator, int denominator) =>
      divideRoundInt(numerator, denominator);

  /// Convertit les chiffres arabo-indiens (٠١٢...) en chiffres latins.
  ///
  /// Les claviers de certains telephones produisent ces caracteres : sans cette
  /// conversion, toute saisie de montant echouerait silencieusement.
  static String normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const extendedArabicIndic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final arabicIndex = arabicIndic.indexOf(char);
      if (arabicIndex >= 0) {
        buffer.write(arabicIndex);
        continue;
      }
      final extendedIndex = extendedArabicIndic.indexOf(char);
      if (extendedIndex >= 0) {
        buffer.write(extendedIndex);
        continue;
      }
      buffer.write(char);
    }
    return buffer.toString();
  }
}
