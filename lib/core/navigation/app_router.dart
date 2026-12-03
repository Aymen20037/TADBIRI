import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/finance/presentation/cash_screen.dart';
import '../../features/finance/presentation/expenses_screen.dart';
import '../../features/finance/presentation/reports_screen.dart';
import '../../features/documents/presentation/documents_screen.dart';
import '../../features/documents/presentation/document_preview_screen.dart';
import '../../features/inventory/presentation/inventory_session_screen.dart';
import '../../features/licensing/presentation/activation_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/parties/presentation/parties_screen.dart';
import '../../features/purchases/presentation/purchases_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/sales/presentation/pos_screen.dart';
import '../../features/security/presentation/audit_screen.dart';
import '../../features/security/presentation/backup_screen.dart';
import '../../features/security/presentation/users_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/language_settings_screen.dart';
import '../../features/settings/presentation/license_settings_screen.dart';
import '../../features/settings/presentation/security_settings_screen.dart';
import '../../features/settings/presentation/settings_hub_screen.dart';
import '../../features/settings/presentation/shop_settings_screen.dart';
import '../../features/startup/application/app_session.dart';
import '../../features/startup/presentation/lock_screen.dart';
import '../../features/startup/presentation/onboarding_screen.dart';
import '../security/permissions.dart';
import 'app_shell.dart';
import 'routes.dart';

/// Construit le routeur une seule fois pour toute l'application.
///
/// Les redirections traduisent l'etat de demarrage : impossible d'atteindre le
/// tableau de bord sans configuration, licence valide et deverrouillage.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<AppSessionState>(appSessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.dashboard,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(appSessionProvider);
      final sessionRedirect = resolveSessionRedirect(
        session,
        state.matchedLocation,
      );
      if (sessionRedirect != null) return sessionRedirect;
      final required = _permissionFor(state.matchedLocation);
      if (required != null &&
          !RolePermissions.allows(session.currentUserRole, required)) {
        return Routes.dashboard;
      }
      return null;
    },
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
      // Le POS reste independant du navigateur d'onglet. Le rattacher a la
      // branche Ventes tout en l'affichant sur le navigateur racine pouvait
      // provoquer une desactivation transitoire d'InheritedWidget sur Android.
      GoRoute(path: Routes.pos, builder: (context, state) => const PosScreen()),
      GoRoute(
        path: Routes.inventorySession,
        builder: (context, state) => const InventorySessionScreen(),
      ),
      GoRoute(
        path: Routes.purchases,
        builder: (context, state) => const PurchasesScreen(),
      ),
      GoRoute(
        path: Routes.customers,
        builder: (context, state) =>
            const PartiesScreen(kind: PartyKind.customer),
      ),
      GoRoute(
        path: Routes.suppliers,
        builder: (context, state) =>
            const PartiesScreen(kind: PartyKind.supplier),
      ),
      GoRoute(
        path: Routes.cash,
        builder: (context, state) => const CashScreen(),
      ),
      GoRoute(
        path: Routes.expenses,
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: Routes.reports,
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: Routes.documents,
        builder: (context, state) => const DocumentsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                DocumentPreviewScreen(documentId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.users,
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: Routes.audit,
        builder: (context, state) => const AuditScreen(),
      ),
      GoRoute(
        path: Routes.backup,
        builder: (context, state) => const BackupScreen(),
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

AppPermission? _permissionFor(String location) {
  if (location.startsWith(Routes.users)) return AppPermission.manageUsers;
  if (location.startsWith(Routes.audit)) return AppPermission.viewAudit;
  if (location.startsWith(Routes.backup)) return AppPermission.backupRestore;
  if (location.startsWith(Routes.licenseSettings)) {
    return AppPermission.manageLicense;
  }
  if (location.startsWith(Routes.reports)) return AppPermission.reports;
  if (location.startsWith(Routes.documents)) return AppPermission.documents;
  if (location.startsWith(Routes.expenses)) return AppPermission.expenses;
  if (location.startsWith(Routes.cash)) return AppPermission.cash;
  if (location.startsWith(Routes.purchases)) return AppPermission.purchases;
  if (location.startsWith(Routes.customers) ||
      location.startsWith(Routes.suppliers)) {
    return AppPermission.parties;
  }
  if (location.startsWith(Routes.pos) || location.startsWith(Routes.sales)) {
    return AppPermission.sales;
  }
  if (location.startsWith(Routes.inventory)) return AppPermission.inventory;
  if (location.startsWith(Routes.products)) return AppPermission.catalog;
  if (location.startsWith(Routes.settings)) return AppPermission.settings;
  return null;
}
