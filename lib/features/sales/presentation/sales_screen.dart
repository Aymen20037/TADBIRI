import 'package:flutter/material.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../shared/widgets/empty_state.dart';

/// Ventes : accueil du futur point de vente (phase 4).
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSales),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: PhaseChip(label: l10n.phaseChip(4)),
          ),
        ],
      ),
      body: EmptyState(
        icon: Icons.point_of_sale_outlined,
        title: l10n.emptySalesTitle,
        body: l10n.emptySalesBody,
      ),
    );
  }
}
