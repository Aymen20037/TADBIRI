import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/routes.dart';
import '../../licensing/domain/license.dart';

/// Etape de demarrage imposee a l'utilisateur.
enum SessionPhase {
  /// Configuration initiale du commerce et du PIN.
  onboarding,

  /// Licence absente, invalide ou expiree.
  activation,

  /// Application verrouillee : PIN requis.
  locked,

  /// Application utilisable.
  ready,
}

/// Etat de demarrage de l'application, charge **avant** le premier ecran.
///
/// Il conditionne les redirections : on ne peut pas atteindre le tableau de bord
/// sans avoir termine la configuration, active une licence valide et deverrouille
/// l'application.
@immutable
class AppSessionState {
  const AppSessionState({
    required this.onboardingCompleted,
    required this.license,
    required this.hasAdminPin,
    required this.locked,
    this.adminUserId,
    this.installationId,
    this.currentUserId,
    this.currentUserRole = 'admin',
  });

  final bool onboardingCompleted;
  final LicenseState license;
  final bool hasAdminPin;
  final bool locked;
  final String? adminUserId;
  final String? installationId;
  final String? currentUserId;
  final String currentUserRole;

  SessionPhase get phase {
    if (!onboardingCompleted) {
      return SessionPhase.onboarding;
    }
    if (!license.isUsable) {
      return SessionPhase.activation;
    }
    if (hasAdminPin && locked) {
      return SessionPhase.locked;
    }
    return SessionPhase.ready;
  }

  AppSessionState copyWith({
    bool? onboardingCompleted,
    LicenseState? license,
    bool? hasAdminPin,
    bool? locked,
    String? adminUserId,
    String? installationId,
    String? currentUserId,
    String? currentUserRole,
  }) {
    return AppSessionState(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      license: license ?? this.license,
      hasAdminPin: hasAdminPin ?? this.hasAdminPin,
      locked: locked ?? this.locked,
      adminUserId: adminUserId ?? this.adminUserId,
      installationId: installationId ?? this.installationId,
      currentUserId: currentUserId ?? this.currentUserId,
      currentUserRole: currentUserRole ?? this.currentUserRole,
    );
  }
}

/// Etat charge au demarrage (surcharge dans `bootstrap.dart`).
final Provider<AppSessionState> initialSessionProvider =
    Provider<AppSessionState>(
      (ref) => throw UnimplementedError(
        'initialSessionProvider doit etre surcharge dans bootstrap.dart',
      ),
    );

/// Calcule la destination imposee pour une route demandee.
///
/// Fonction pure : testable sans interface ni base de donnees.
String? resolveSessionRedirect(AppSessionState session, String location) {
  final isOnboarding = location.startsWith(Routes.onboarding);
  final isActivation = location.startsWith(Routes.activation);
  final isLock = location.startsWith(Routes.lock);

  switch (session.phase) {
    case SessionPhase.onboarding:
      return isOnboarding ? null : Routes.onboarding;
    case SessionPhase.activation:
      return isActivation ? null : Routes.activation;
    case SessionPhase.locked:
      return isLock ? null : Routes.lock;
    case SessionPhase.ready:
      if (isOnboarding || isActivation || isLock) {
        return Routes.dashboard;
      }
      return null;
  }
}

/// Transitions d'etat pendant la session.
class AppSessionController extends Notifier<AppSessionState> {
  @override
  AppSessionState build() => ref.watch(initialSessionProvider);

  /// Configuration initiale terminee : on n'impose pas de PIN tout de suite,
  /// l'utilisateur vient de le definir.
  void completeOnboarding({required bool pinCreated, String? adminUserId}) {
    state = state.copyWith(
      onboardingCompleted: true,
      hasAdminPin: pinCreated || state.hasAdminPin,
      locked: false,
      adminUserId: adminUserId ?? state.adminUserId,
    );
  }

  void licenseActivated(LicenseState license) {
    state = state.copyWith(license: license, locked: state.hasAdminPin);
  }

  void licenseReloaded(LicenseState license) {
    state = state.copyWith(license: license);
  }

  void pinDefined(String adminUserId) {
    state = state.copyWith(hasAdminPin: true, adminUserId: adminUserId);
  }

  void unlock({String? userId, String? role}) {
    state = state.copyWith(
      locked: false,
      currentUserId: userId ?? state.adminUserId,
      currentUserRole: role ?? state.currentUserRole,
    );
  }

  void lock() {
    if (state.hasAdminPin) {
      state = state.copyWith(locked: true);
    }
  }
}

final NotifierProvider<AppSessionController, AppSessionState>
appSessionProvider = NotifierProvider<AppSessionController, AppSessionState>(
  AppSessionController.new,
);
