import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/navigation/routes.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';
import 'package:tadbiri/features/startup/application/app_session.dart';

AppSessionState session({
  bool onboardingCompleted = true,
  bool licensed = true,
  bool hasAdminPin = true,
  bool locked = false,
}) {
  return AppSessionState(
    onboardingCompleted: onboardingCompleted,
    license: licensed
        ? const LicenseState(status: LicenseStateStatus.active)
        : const LicenseState.none(),
    hasAdminPin: hasAdminPin,
    locked: locked,
  );
}

void main() {
  group('Phases de demarrage', () {
    test('sans configuration, la phase est onboarding', () {
      expect(
        session(onboardingCompleted: false).phase,
        SessionPhase.onboarding,
      );
    });

    test('sans licence, la phase est activation', () {
      expect(session(licensed: false).phase, SessionPhase.activation);
    });

    test('avec PIN et verrou, la phase est locked', () {
      expect(session(locked: true).phase, SessionPhase.locked);
    });

    test('sinon l’application est prete', () {
      expect(session().phase, SessionPhase.ready);
    });
  });

  group('Redirections', () {
    test('onboarding : toute route ramene a l’assistant', () {
      final state = session(onboardingCompleted: false);
      expect(
        resolveSessionRedirect(state, Routes.dashboard),
        Routes.onboarding,
      );
      expect(resolveSessionRedirect(state, Routes.onboarding), isNull);
      // Tant que l'onboarding n'est pas termine, meme l'activation est bloquee.
      expect(
        resolveSessionRedirect(state, Routes.activation),
        Routes.onboarding,
      );
    });

    test('activation : le tableau de bord est inaccessible', () {
      final state = session(licensed: false);
      expect(
        resolveSessionRedirect(state, Routes.dashboard),
        Routes.activation,
      );
      expect(resolveSessionRedirect(state, Routes.activation), isNull);
    });

    test('verrou : le PIN est exige', () {
      final state = session(locked: true);
      expect(resolveSessionRedirect(state, Routes.dashboard), Routes.lock);
      expect(resolveSessionRedirect(state, Routes.lock), isNull);
    });

    test('pret : les ecrans de demarrage renvoient au tableau de bord', () {
      final state = session();
      expect(resolveSessionRedirect(state, Routes.dashboard), isNull);
      expect(
        resolveSessionRedirect(state, Routes.onboarding),
        Routes.dashboard,
      );
      expect(
        resolveSessionRedirect(state, Routes.activation),
        Routes.dashboard,
      );
      expect(resolveSessionRedirect(state, Routes.lock), Routes.dashboard);
    });

    test('sans PIN, l’application n’impose pas de verrou', () {
      final state = session(hasAdminPin: false, locked: true);
      expect(state.phase, SessionPhase.ready);
      expect(resolveSessionRedirect(state, Routes.dashboard), isNull);
    });
  });
}
