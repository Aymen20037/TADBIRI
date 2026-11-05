import 'package:flutter/material.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../shared/widgets/empty_state.dart';

/// Tableau de bord : synthese de l'activite.
///
/// Volontairement vide pour l'instant : les indicateurs seront branches sur de
/// vraies requetes (ventes, achats, depenses, creances). Afficher des zeros ou
/// des chiffres d'exemple donnerait une fausse impression de fonctionnement.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navDashboard),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: PhaseChip(label: l10n.phaseChip(2)),
          ),
        ],
      ),
      body: EmptyState(
        icon: Icons.insights_outlined,
        title: l10n.emptyDashboardTitle,
        body: l10n.emptyDashboardBody,
      ),
    );
  }
}
