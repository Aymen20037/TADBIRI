import 'package:flutter/material.dart';

/// Aides pour le sens de lecture (LTR / RTL).
///
/// Flutter inverse automatiquement la mise en page (`Directionality`), mais
/// **pas** les icones directionnelles : un chevron "suivant" doit pointer vers
/// la gauche en arabe. Regrouper la regle ici evite de la dupliquer (et de
/// l'oublier) dans chaque ecran.
extension DirectionContext on BuildContext {
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;

  /// Icone "aller vers l'avant" (detail, sous-menu).
  IconData get chevronForward =>
      isRtl ? Icons.chevron_left : Icons.chevron_right;

  /// Icone "revenir en arriere".
  IconData get chevronBack => isRtl ? Icons.chevron_right : Icons.chevron_left;

  /// Icone "envoyer" (formulaires, POS).
  IconData get sendIcon => isRtl ? Icons.arrow_back : Icons.arrow_forward;
}
