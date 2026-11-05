import 'package:flutter/material.dart';

/// Palette officielle TADBIRI.
///
/// Ces valeurs sont un contrat d'identite visuelle : ne pas les remplacer par
/// des couleurs Material par defaut dans les ecrans. Toute nouvelle couleur
/// doit etre ajoutee ici avec un nom qui decrit son usage.
abstract final class AppColors {
  static const Color primary = Color(0xFF1769E8);
  static const Color primaryDark = Color(0xFF103B75);
  static const Color success = Color(0xFF22A06B);
  static const Color warning = Color(0xFFF59E0B);
  static const Color purple = Color(0xFF805AD5);
  static const Color background = Color(0xFFF5F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF172033);
  static const Color textSecondary = Color(0xFF718096);
  static const Color border = Color(0xFFE5EAF2);
  static const Color error = Color(0xFFDC3545);
}
