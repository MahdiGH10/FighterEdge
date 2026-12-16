import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/fake_billing_gateway.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/main.dart';
import 'package:fighter_edge/state/glass_policy_controller.dart';
import 'package:fighter_edge/theme/app_icons.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';
import 'package:fighter_edge/widgets/primary_button.dart';

/// Full end-to-end journey against the local backend, on a real device or
/// emulator: guest setup (welcome → consent → questions → plan reveal, no
/// account) → signup to save the plan → dashboard → a store purchase
/// that does *not* grant Pro by itself → the simulated webhook grants it →
/// sign out.
///
/// This mirrors `test/flow/app_journey_test.dart` (the same flow, run
/// headless under `flutter test`) through onboarding, then diverges: that
/// test leaves billing unconfigured to prove the honest-waitlist path (audit
/// M-6); this one configures a [FakeBillingGateway] to exercise the actual
/// purchase button and the server-owned entitlement boundary instead, so the
/// two together cover both paths without duplicating either.
///
/// Every tap/entry goes through [_tapVisible]/[_enterTextVisible] rather than
/// `tester.tap`/`tester.enterText` directly. The CI emulator's default
/// profile is a tiny 320x640 screen: a target further down a screen's
/// scrollable content can be either mounted-but-off-screen (a hit-test miss)
/// or, inside a lazily built list, not mounted at all (a "0 widgets found"
/// failure) — both seen for real on that emulator, in two different screens.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'guest onboarding, signup to save the plan, a store purchase, the server '
    'grants Pro, sign out',
    (tester) async {
      // A tap that misses its target only prints a warning by default, so
      // _retrying never saw it: once, the signup button was tapped while the
      // route layer absorbed pointers, and the journey failed two lines later
      // on a screen that never opened. A fatal miss throws, and the retry
      // scrolls and taps again.
      WidgetController.hitTestWarningShouldBeFatal = true;
      addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
      // Solid fallback keeps the software-rendered CI emulator stable.
      SharedPreferences.setMockInitialValues({
        GlassPolicyController.reduceTransparencyKey: true,
      });
      final repo = LocalAuthRepository();
      await repo.init();
      final billing = FakeBillingGateway();

      await tester.pumpWidget(
        FighterEdgeApp(authRepo: repo, billingGateway: billing),
      );
      await tester.pumpAndSettle();

      // 1. Land on the start screen and start as a guest: no account yet.
      expect(find.text('Get started'), findsOneWidget);
      await _tapVisible(tester, find.text('Get started'));

      // 2. The value pages come before any questions.
      expect(find.text('Your camp, organised.'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Fuel that matches the work.'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('See your progress.'), findsOneWidget);
      await _tapVisible(tester, find.text('Build my plan'));

      // 3. Explicit consent comes before the first question about the body
      // (Art. 9 GDPR). It is recorded on the phone: there is no account yet.
      expect(find.text('Your body data, your call'), findsOneWidget);
      await _tapVisible(tester, find.text('I agree'));
      expect(repo.currentUser, isNull);

      // 4. Onboarding questions.
      expect(
        find.text('What should Fighter Edge build first?'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('What should EdgeFuel optimize for?'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Tell us your starting point.'), findsOneWidget);
      await _enterTextVisible(tester, find.byType(TextField).at(0), '28');
      await _enterTextVisible(tester, find.byType(TextField).at(1), '178');
      await _enterTextVisible(tester, find.byType(TextField).at(2), '77.2');
      await _tapVisible(tester, find.text('Continue'));
      // The health check is its own step after the body details.
      expect(find.text('Quick health check'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(
        find.text('Review every health question before creating a target.'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('I reviewed every health question'));
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Which formula fits your body?'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Outside the gym, how active are you?'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('How many days can you train?'), findsOneWidget);
      await _tapVisible(tester, find.text('Continue'));
      expect(find.text('Your first plan is ready.'), findsOneWidget);
      await _tapVisible(tester, find.text('Start my plan'));

      // 5. The plan is shown before any account exists; saving it creates one.
      expect(
        find.text('Your first Fighter Edge plan is ready'),
        findsOneWidget,
      );
      expect(repo.currentUser, isNull);
      await _tapVisible(tester, find.text('Save my plan'));
      await _enterTextVisible(tester, find.byType(TextField).at(0), 'Ayoub');
      await _enterTextVisible(
        tester,
        find.byType(TextField).at(1),
        'journey@test.com',
      );
      await _enterTextVisible(
        tester,
        find.byType(TextField).at(2),
        'journey-pass-1',
      );
      await _enterTextVisible(
        tester,
        find.byType(TextField).at(3),
        'journey-pass-1',
      );
      await _tapVisible(tester, find.byType(Checkbox));
      await _tapVisible(tester, find.byType(PrimaryButton));
      // The consent and the answers move into the new account.
      await _pumpUntilFound(tester, find.text('Your plan is saved.'));
      expect(repo.currentUser!.hasHealthDataConsent, isTrue);

      // 6. The plan reveal gates entry. A store purchase moves onboarding on,
      // but the server profile remains free until the webhook confirms access.
      expect(
        find.text('Your first Fighter Edge plan is ready'),
        findsOneWidget,
      );
      expect(find.text('Open dashboard'), findsNothing);
      expect(find.text('Continue read-only'), findsNothing);
      await _tapVisible(tester, find.text('See plans'));
      await _tapVisible(tester, find.text('Monthly plan'));
      await _tapVisible(tester, find.text('Continue with monthly plan'));
      expect(billing.purchaseCount, 1);
      expect(repo.currentUser!.isPro, isFalse);
      // The paywall pops, then onboarding saves and swaps in the app: several
      // async hops after the tap. pumpAndSettle only waits for scheduled
      // frames, so on the slow emulator it can return before the dashboard
      // is built. Wait for it.
      await _pumpUntilFound(tester, find.text('Ayoub'));
      expect(find.text('Ayoub'), findsOneWidget);
      // The paywall closed at once (no paid-status page); Home opens with the
      // one-time Day 1 welcome, which has to be closed before the tabs.
      expect(find.text('Day 1 of your camp'), findsOneWidget);
      await _tapVisible(tester, find.text("Let's go"));

      // 7. Profile -> the paid upgrade entry point. Computed from the nav
      // bar's own rect, so it needs no scrolling regardless of screen size.
      final navRect = tester.getRect(find.byType(AppBottomNav));
      await tester.tapAt(
        Offset(navRect.left + navRect.width * .875, navRect.center.dy),
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Upgrade'));
      expect(find.text('Your camp, planned and fueled'), findsOneWidget);

      // 8. The trusted webhook updates the server profile.
      await repo.debugSetPlan(Plan.pro);
      await tester.pumpAndSettle();
      expect(repo.currentUser!.isPro, isTrue);
      // The paid status sits below the benefits list, which is lazily built:
      // on a 320x640 screen it is not mounted until scrolled to.
      await _ensureVisible(tester, find.text("You're on Pro"));
      expect(find.text("You're on Pro"), findsOneWidget);

      // 9. Sign out from Profile -> back to the start screen.
      await _tapVisible(
        tester,
        find.byIcon(AppIcons.caretLeft),
      ); // Paywall -> Profile.
      // The "Pro is active" snackbar covers the bottom of the screen for a few
      // seconds; on the CI emulator's 320x640 screen that is where Sign out
      // lands, so a tap right away hits the snackbar. Also, the paywall has
      // GhostButtons of its own: name the one this step means.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.widgetWithText(GhostButton, 'Sign out'));

      expect(find.text('Get started'), findsOneWidget);
    },
  );
}

/// Scrolls [finder] into view (if it isn't already) before interacting with
/// it — see the file doc comment for why this is needed on every step here.
Future<void> _ensureVisible(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

/// Brings [finder] fully into view, centred. `tester.ensureVisible` aligns
/// the widget's leading edge with the viewport top, which on the tab screens
/// (their lists scroll under the glass header) parks it beneath the header
/// where a tap cannot land. Centring keeps it clear of header and nav bar.
Future<void> _centerInView(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
}

/// Pumps real frames until [finder] matches (or [timeout] passes), for results
/// that arrive after a chain of async work rather than on the next frame.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// Retries: on the real, GPU-less, software-rendered emulator this suite
/// runs on in CI, a target that `_ensureVisible` just confirmed exists has
/// gone missing again by the time the interaction actually runs, at four
/// different steps across four different screens so far. Not one bug in
/// one place — evidence that a widget can transiently vanish and reappear
/// under this emulator's raster/resource pressure, the standard case for
/// retrying a real-device UI interaction rather than treating one missed
/// frame as the whole 140-line journey failing.
Future<void> _retrying(Future<void> Function() action) async {
  for (var attempt = 1;; attempt++) {
    try {
      return await action();
    } catch (_) {
      if (attempt >= 3) rethrow;
    }
  }
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) =>
    _retrying(() async {
      await _ensureVisible(tester, finder);
      // scrollUntilVisible stops as soon as the widget exists, which on a
      // 320x640 screen can leave it half off the edge; bring all of it in.
      await _centerInView(tester, finder);
      await tester.pumpAndSettle();
      // A brief real-time pause before tapping — twice, a tap right after
      // scrolling missed its target the instant the emulator's software
      // (SwiftShader) renderer logged a "Failed to find ColorBuffer" error,
      // consistent with the raster thread lagging behind the UI thread's
      // belief that the scroll had settled. pumpAndSettle only waits for
      // scheduled frames, not raster completion.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finder);
      await tester.pumpAndSettle();
    });

Future<void> _enterTextVisible(
  WidgetTester tester,
  Finder finder,
  String text,
) =>
    _retrying(() async {
      await _ensureVisible(tester, finder);
      await tester.enterText(finder, text);
    });
