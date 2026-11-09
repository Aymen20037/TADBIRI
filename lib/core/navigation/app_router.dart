import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/inventory/presentation/inventory_session_screen.dart';
import '../../features/licensing/presentation/activation_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/language_settings_screen.dart';
import '../../features/settings/presentation/license_settings_screen.dart';
import '../../features/settings/presentation/security_settings_screen.dart';
import '../../features/settings/presentation/settings_hub_screen.dart';
import '../../features/settings/presentation/shop_settings_screen.dart';
import '../../features/startup/application/app_session.dart';
import '../../features/startup/presentation/lock_screen.dart';
import '../../features/startup/presentation/onboarding_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Construit le routeur une seule fois pour toute l'application.
///
/// Les redirections traduisent l'etat de demarrage : impossible d'atteindre le
/// tableau de bord sans configuration, licence valide et deverrouillage.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<AppSessionState>(appSessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: Routes.dashboard,
    refreshListenable: refresh,
    redirect: (context, state) => resolveSessionRedirect(
      ref.read(appSessionProvider),
      state.matchedLocation,
    ),
    routes: [
      // --- Parcours de demarrage (plein ecran) ---
      GoRoute(
        path: Routes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Routes.activation,
        builder: (context, state) => const ActivationScreen(),
      ),
      GoRoute(
        path: Routes.lock,
        builder: (context, state) => const LockScreen(),
      ),

      // --- Coquille principale ---
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.sales,
                builder: (context, state) => const SalesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.products,
                builder: (context, state) => const ProductsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.inventory,
                builder: (context, state) => const InventoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.more,
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),

      // --- Ecrans plein ecran hors coquille ---
      GoRoute(
        path: Routes.inventorySession,
        builder: (context, state) => const InventorySessionScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsHubScreen(),
      ),
      GoRoute(
        path: Routes.languageSettings,
        builder: (context, state) => const LanguageSettingsScreen(),
      ),
      GoRoute(
        path: Routes.shopSettings,
        builder: (context, state) => const ShopSettingsScreen(),
      ),
      GoRoute(
        path: Routes.securitySettings,
        builder: (context, state) => const SecuritySettingsScreen(),
      ),
      GoRoute(
        path: Routes.licenseSettings,
        builder: (context, state) => const LicenseSettingsScreen(),
      ),
      GoRoute(
        path: Routes.aboutSettings,
        builder: (context, state) => const AboutScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(child: Text(state.error?.toString() ?? '404')),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});
