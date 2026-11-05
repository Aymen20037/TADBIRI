import 'package:flutter/material.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../shared/widgets/empty_state.dart';

/// Stock : mouvements, alertes, inventaire (phase 3).
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navInventory),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: PhaseChip(label: l10n.phaseChip(3)),
          ),
        ],
      ),
      body: EmptyState(
        icon: Icons.warehouse_outlined,
        title: l10n.emptyInventoryTitle,
        body: l10n.emptyInventoryBody,
      ),
    );
  }
}
