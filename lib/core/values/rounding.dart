/// Arrondis centralises.
///
/// Une seule regle dans toute l'application : division entiere arrondie au plus
/// proche, **demi vers l'exterieur** (0.5 -> 1, -0.5 -> -1). Toute autre
/// variante (troncature, arrondi bancaire) casserait la coherence entre le
/// total affiche et la somme des lignes stockees.
int divideRoundInt(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError('Division par zero');
  }
  final negative = (numerator < 0) != (denominator < 0);
  final n = numerator.abs();
  final d = denominator.abs();
  final quotient = n ~/ d;
  final remainder = n.remainder(d);
  final rounded = remainder * 2 >= d ? quotient + 1 : quotient;
  return negative ? -rounded : rounded;
}
