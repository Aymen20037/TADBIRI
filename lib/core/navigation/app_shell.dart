import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/l10n_extensions.dart';
import 'routes.dart';

/// Coquille de navigation : barre inferieure persistante (5 entrees).
///
/// `StatefulShellRoute.indexedStack` conserve l'etat de chaque onglet : revenir
/// sur "Produits" ne recharge pas la liste.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const List<({String path, IconData icon, IconData selectedIcon})>
      _tabs = [
    (
      path: Routes.dashboard,
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard,
    ),
    (
      path: Routes.sales,
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale,
    ),
    (
      path: Routes.products,
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
    ),
    (
      path: Routes.inventory,
      icon: Icons.warehouse_outlined,
      selectedIcon: Icons.warehouse,
    ),
    (
      path: Routes.more,
      icon: Icons.more_horiz_outlined,
      selectedIcon: Icons.more_horiz,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = [
      l10n.navDashboard,
      l10n.navSales,
      l10n.navProducts,
      l10n.navInventory,
      l10n.navMore,
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          // Re-taper un onglet actif revient a sa racine (comportement attendu).
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          for (var i = 0; i < _tabs.length; i++)
            NavigationDestination(
              icon: Icon(_tabs[i].icon),
              selectedIcon: Icon(_tabs[i].selectedIcon),
              label: labels[i],
            ),
        ],
      ),
    );
  }
}
