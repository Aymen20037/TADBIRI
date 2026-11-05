import 'package:intl/intl.dart';

import 'rounding.dart';

/// Quantite **exacte**, stockee en milli-unites (1 unite = 1000).
///
/// Necessaire pour les commerces qui vendent au poids ou au metre : 0,250 kg,
/// 1,750 m. Un `double` ne peut pas representer 0,1 exactement en binaire ; les
/// stocks finiraient par deriver. 3 decimales couvrent tous les usages courants
/// (gramme pres).
final class Quantity implements Comparable<Quantity> {
  const Quantity(this.milli);

  static const Quantity zero = Quantity(0);
  static const int scale = 1000;

  /// Nombre de milli-unites.
  final int milli;

  bool get isZero => milli == 0;
  bool get isNegative => milli < 0;

  double get asDouble => milli / scale;

  /// Construit depuis une valeur en unites (3.5 -> 3500).
  factory Quantity.fromUnits(num units) =>
      Quantity((units * scale).round());

  Quantity operator +(Quantity other) => Quantity(milli + other.milli);

  Quantity operator -(Quantity other) => Quantity(milli - other.milli);

  Quantity operator -() => Quantity(-milli);

  bool operator <(Quantity other) => milli < other.milli;
  bool operator <=(Quantity other) => milli <= other.milli;
  bool operator >(Quantity other) => milli > other.milli;
  bool operator >=(Quantity other) => milli >= other.milli;

  @override
  int compareTo(Quantity other) => milli.compareTo(other.milli);

  @override
  bool operator ==(Object other) => other is Quantity && other.milli == milli;

  @override
  int get hashCode => milli.hashCode;

  /// Saisie utilisateur : accepte `,` et `.` comme separateur decimal et
  /// convertit les chiffres arabo-indiens.
  factory Quantity.parse(String input) {
    final normalized = StringBuffer();
    for (final rune in input.runes) {
      var char = String.fromCharCode(rune);
      const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
      const extendedArabicIndic = '۰۱۲۳۴۵۶۷۸۹';
      final index = arabicIndic.indexOf(char);
      final extendedIndex = extendedArabicIndic.indexOf(char);
      if (index >= 0) {
        char = '$index';
      } else if (extendedIndex >= 0) {
        char = '$extendedIndex';
      }
      normalized.write(char);
    }

    final cleaned = normalized
        .toString()
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^\d.\-]'), '');

    if (cleaned.isEmpty || cleaned == '-' || cleaned == '.') {
      throw const FormatException('Quantite vide ou invalide');
    }

    final negative = cleaned.startsWith('-');
    final unsigned = cleaned.replaceAll('-', '');
    final parts = unsigned.split('.');

    if (parts.length > 2) {
      throw const FormatException('Quantite invalide');
    }

    final wholePart = parts.first.isEmpty ? '0' : parts.first;
    var fractionPart = parts.length == 2 ? parts[1] : '';

    if (fractionPart.length > 3) {
      // Plus de 3 decimales : on arrondit au millieme, on ne tronque pas.
      final whole = int.parse(wholePart);
      final fractionValue = int.parse(fractionPart.padRight(4, '0'));
      final rounded = divideRoundInt(fractionValue, 10);
      return Quantity((whole * scale + rounded) * (negative ? -1 : 1));
    }

    fractionPart = fractionPart.padRight(3, '0');
    final whole = int.parse(wholePart);
    final fraction = int.parse(fractionPart);
    return Quantity((whole * scale + fraction) * (negative ? -1 : 1));
  }

  /// Affichage d'une quantite.
  ///
  /// - `decimals` : nombre de decimales souhaite (3 par defaut).
  /// - `trimTrailingZeros` : `true` pour l'affichage lisible (`2,5`), `false`
  ///   pour un champ de saisie ou un tableau a colonnes alignees (`2,500`).
  /// - `withThousands` : separateur de milliers pour les gros volumes.
  String format({
    int decimals = 3,
    bool trimTrailingZeros = true,
    bool withThousands = false,
  }) {
    final value = milli / scale;
    final formatter = NumberFormat.decimalPatternDigits(
      locale: 'fr_MA',
      decimalDigits: decimals,
    );
    var text = formatter.format(value);
    if (!withThousands) {
      text = text.replaceAll(RegExp(r'[\s\u00A0\u202F]'), '');
    }
    if (trimTrailingZeros && decimals > 0 && text.contains(',')) {
      text = text.replaceFirst(RegExp(r',?0+$'), '');
      if (text.endsWith(',')) {
        text = text.substring(0, text.length - 1);
      }
    }
    return text;
  }

  @override
  String toString() => format();
}
