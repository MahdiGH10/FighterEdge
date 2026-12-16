import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/main.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/theme/app_icons.dart';

import '../helpers/test_harness.dart';

/// Headless end-to-end journey (runs under `flutter test`), through
/// guest onboarding, the account at the plan reveal, to the dashboard, then proving the honest no-checkout path when
/// billing is unconfigured (audit M-6). `integration_test/app_flow_test.dart`
/// runs the same onboarding on-device, then diverges to exercise a
/// configured store purchase and the server-owned entitlement boundary
/// instead — the two together cover both paywall paths.
void main() {
  testWidgets(
    'guest setup -> save plan (signup) -> hit Pro gate -> checkout stays locked '
    '-> sign out',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 3400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await tester.pumpAndSettle();

      // Start -> setup as a guest: no account yet.
      expect(find.text('Get started'), findsOneWidget);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      // The value pages come before any questions.
      expect(find.text('Your camp, organised.'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Fuel that matches the work.'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('See your progress.'), findsOneWidget);
      await tester.tap(find.text('Build my plan'));
      await tester.pumpAndSettle();

      // Explicit consent comes before the first question about the body.
      expect(find.text('Your body data, your call'), findsOneWidget);
      await tester.tap(find.text('I agree'));
      await tester.pumpAndSettle();
      // Consent is recorded on the phone; there is no account to hold it.
      expect(repo.currentUser, isNull);

      // First-run setup creates a clean personal starting point.
      expect(
        find.text('What should Fighter Edge build first?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('What should EdgeFuel optimize for?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Tell us your starting point.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '28');
      await tester.enterText(find.byType(TextField).at(1), '178');
      await tester.enterText(find.byType(TextField).at(2), '77.2');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      // The health check is its own step after the body details.
      expect(find.text('Quick health check'), findsOneWidget);
      await tester.ensureVisible(find.text('I reviewed every health question'));
      await tester.tap(find.text('I reviewed every health question'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Which formula fits your body?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Outside the gym, how active are you?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('How many days can you train?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Your first plan is ready.'), findsOneWidget);
      await tester.tap(find.text('Start my plan'));
      await tester.pumpAndSettle();

      // The plan is shown before any account exists, and nothing was saved.
      expect(
        find.text('Your first Fighter Edge plan is ready'),
        findsOneWidget,
      );
      expect(find.textContaining('kcal'), findsWidgets);
      expect(repo.currentUser, isNull);
      expect(find.text('Continue read-only'), findsNothing);
      await tester.tap(find.text('Save my plan'));
      await tester.pumpAndSettle();

      // Create the account that keeps it.
      expect(find.text('Save your plan'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'Ayoub');
      await tester.enterText(find.byType(TextField).at(1), 'journey@test.com');
      await tester.enterText(find.byType(TextField).at(2), 'journey-pass-1');
      await tester.enterText(find.byType(TextField).at(3), 'journey-pass-1');
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      // The account now holds the consent and the plan was written to it;
      // setup itself finishes after the paywall, as before.
      expect(repo.currentUser!.hasHealthDataConsent, isTrue);
      expect(repo.currentUser!.onboardingComplete, isFalse);
      expect(
        find.text('Your first Fighter Edge plan is ready'),
        findsOneWidget,
      );
      expect(find.textContaining('kcal'), findsWidgets);
      // No store is configured in this build, so account management remains
      // reachable through an explicit read-only continuation.
      await tester.tap(find.text('Continue read-only'));
      await tester.pumpAndSettle();

      // The account remains viewable without a configured store.
      expect(find.text('Ayoub'), findsOneWidget);
      expect(
        find.text('Your data is saved. Subscribe to keep training.'),
        findsOneWidget,
      );

      // Profile -> paid upgrade entry point.
      final navRect = tester.getRect(find.byType(AppBottomNav));
      await tester.tapAt(
        Offset(navRect.left + navRect.width * .875, navRect.center.dy),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upgrade'));
      await tester.pumpAndSettle();
      expect(find.text('Your camp, planned and fueled'), findsOneWidget);

      // Billing is not wired in this build: the paywall says so plainly, offers
      // no checkout and no waitlist, and must not grant Pro from the client.
      await tester.scrollUntilVisible(
        find.text("Subscriptions aren't available here yet"),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('waitlist'), findsNothing);
      expect(find.text('Start free trial'), findsNothing);

      // Pro remains locked until a trusted billing backend grants it.
      expect(repo.currentUser!.isPro, isFalse);

      // Sign out from Profile -> back to login.
      await tester.tap(find.byIcon(AppIcons.caretLeft)); // Paywall -> Profile.
      await tester.pumpAndSettle();
      final signOut = find.byType(GhostButton);
      await tester.scrollUntilVisible(
        signOut,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(signOut);
      await tester.pumpAndSettle();

      expect(find.text('Get started'), findsOneWidget);
    },
  );
}
