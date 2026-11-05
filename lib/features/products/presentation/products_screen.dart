import 'package:flutter/material.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../shared/widgets/empty_state.dart';

/// Catalogue produits (phase 3).
class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navProducts),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: PhaseChip(label: l10n.phaseChip(3)),
          ),
        ],
      ),
      body: EmptyState(
        icon: Icons.inventory_2_outlined,
        title: l10n.emptyProductsTitle,
        body: l10n.emptyProductsBody,
      ),
    );
  }
}
