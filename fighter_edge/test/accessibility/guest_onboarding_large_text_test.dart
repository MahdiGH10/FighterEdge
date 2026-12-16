import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/privacy/health_consent_screen.dart';
import 'package:fighter_edge/screens/auth/signup_screen.dart';
import 'package:fighter_edge/screens/onboarding/plan_ready_view.dart';

import '../helpers/test_harness.dart';

/// The guest-mode screens on the smallest phone (320x640) at 200% text: the
/// words wrap, the actions stay on screen, and nothing overflows.
void main() {
  const size = Size(320, 640);

  for (final german in [false, true]) {
    final language = german ? 'DE' : 'EN';

    Future<void> pump(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(
        Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: german ? const Locale('de') : const Locale('en'),
            child: MediaQuery(
              data: const MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: screen,
            ),
          ),
        ),
        repo: repo,
      ));
      await tester.pumpAndSettle();
    }

    L l10n(WidgetTester tester, Type screen) =>
        L.of(tester.element(find.byType(screen)));

    testWidgets('guest consent keeps both actions on screen ($language)',
        (tester) async {
      await pump(
        tester,
        HealthConsentScreen(onGuestAgree: () {}, onGuestDecline: () {}),
      );
      final l = l10n(tester, HealthConsentScreen);

      expect(tester.getRect(find.text(l.healthConsentAgree)).bottom,
          lessThan(size.height));
      expect(tester.getRect(find.text(l.healthConsentGuestDecline)).bottom,
          lessThan(size.height));
      expect(find.text(l.healthConsentSignOut), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the guest plan reveal docks Save my plan ($language)',
        (tester) async {
      var saved = false;
      await pump(
        tester,
        PlanReadyView(
          plan: CompletedOnboardingPlan(
            target: NutritionTarget(
              status: NutritionTargetStatus.success,
              policyVersion: 1,
              calculatedAt: DateTime(2026, 12, 1),
              targetCalories: 2400,
              proteinGrams: 150,
              carbGrams: 270,
              fatGrams: 80,
            ),
            nutritionGoal: NutritionGoal.loseFat,
            campGoal: 'Improve technique',
            level: 'Beginner',
            days: 4,
          ),
          isBusy: false,
          onStartTrial: () {},
          onSavePlan: () => saved = true,
          onSignIn: () {},
        ),
      );
      final l = l10n(tester, PlanReadyView);

      expect(find.text(l.planReadySavePlan), findsOneWidget);
      expect(tester.getRect(find.text(l.planReadySavePlan)).bottom,
          lessThan(size.height));
      expect(tester.getRect(find.text(l.startHaveAccount)).bottom,
          lessThan(size.height));
      expect(find.text(l.planReadyStartFreeWeek), findsNothing);
      await tester.tap(find.text(l.planReadySavePlan));
      expect(saved, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'saving the plan asks for the account in plain words '
        '($language)', (tester) async {
      await pump(tester, const SignupScreen(savingPlan: true));
      final l = l10n(tester, SignupScreen);

      expect(find.text(l.signupSaveTitle), findsOneWidget);
      expect(find.text(l.signupSaveSubtitle), findsOneWidget);
      expect(find.text(l.signupTitle), findsNothing);
      // Google and Apple lead; the sign-up button is still reachable below.
      expect(find.text(l.authContinueGoogle), findsOneWidget);
      expect(find.text(l.authContinueApple), findsOneWidget);
      expect(find.text(l.authEmailCode), findsNothing);
      await tester.scrollUntilVisible(find.text(l.authCreateAccount).last, 200,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
    });
  }
}
