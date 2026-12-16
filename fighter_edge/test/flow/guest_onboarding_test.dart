import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/main.dart';
import 'package:fighter_edge/models/app_user.dart';
import 'package:fighter_edge/observability/telemetry.dart';
import 'package:fighter_edge/privacy/data_consent.dart';
import 'package:fighter_edge/privacy/health_consent_screen.dart';
import 'package:fighter_edge/screens/home_shell.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_draft_store.dart';
import 'package:fighter_edge/screens/onboarding/setup_progress.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/widgets/skeleton.dart';

import '../helpers/test_harness.dart';

/// Value before account: a new person answers the questions and sees their
/// plan as a guest, and the account is only made to save it.
///
/// The thing under test is where the data goes. Until "Save my plan" creates
/// the account, everything lives on the phone (the guest draft); afterwards it
/// is written to the account and the guest draft is gone.

/// Counts what is written to the account's nutrition records.
class _SpyEdgeFuelRepository extends InMemoryEdgeFuelRepository {
  final List<String> confirmedPlanFor = [];
  final List<String> draftsFor = [];

  @override
  Future<void> saveConfirmedPlan(
    String userId,
    NutritionSetupDraft draft,
    NutritionTarget target,
  ) {
    confirmedPlanFor.add(userId);
    return super.saveConfirmedPlan(userId, draft, target);
  }

  @override
  Future<void> saveProfileDraft(String userId, NutritionSetupDraft draft) {
    draftsFor.add(userId);
    return super.saveProfileDraft(userId, draft);
  }
}

/// Signs in with a profile the server has not answered yet (the app sees the
/// defaults: not set up), then delivers the real one.
class _SlowProfileAuthRepository extends LocalAuthRepository {
  final profile = StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> authStateChanges() => profile.stream;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final real = await super.signInWithEmail(email: email, password: password);
    return real.copyWith(
        onboardingComplete: false, entitlementConfirmed: false);
  }

  Future<void> profileArrives() async => profile.add(currentUser);
}

void main() {
  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1400, 3400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> welcomeAndConsent(WidgetTester tester) async {
    await tap(tester, 'Get started');
    await tap(tester, 'Continue');
    await tap(tester, 'Continue');
    await tap(tester, 'Build my plan');
  }

  /// From the consent screen through every question to "Start my plan".
  Future<void> questionsToReveal(
    WidgetTester tester, {
    String weight = '77.2',
  }) async {
    await tap(tester, 'I agree');
    await tap(tester, 'Continue'); // goal
    await tap(tester, 'Continue'); // nutrition goal
    await tester.enterText(find.byType(TextField).at(0), '28');
    await tester.enterText(find.byType(TextField).at(1), '178');
    await tester.enterText(find.byType(TextField).at(2), weight);
    await tap(tester, 'Continue'); // body
    await tap(tester, 'I reviewed every health question');
    await tap(tester, 'Continue'); // health check
    await tap(tester, 'Continue'); // formula
    await tap(tester, 'Continue'); // activity
    await tap(tester, 'Continue'); // days
    await tap(tester, 'Start my plan');
  }

  Future<void> createAccount(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), testName);
    await tester.enterText(find.byType(TextField).at(1), testEmail);
    await tester.enterText(find.byType(TextField).at(2), 'journey-pass-1');
    await tester.enterText(find.byType(TextField).at(3), 'journey-pass-1');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton));
    await settle(tester);
  }

  Future<Map<String, dynamic>?> guestDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(OnboardingDraftStore.guestKey);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  /// An account that exists on the phone but is signed out.
  Future<LocalAuthRepository> repoWithSignedOutAccount({
    required bool onboarded,
  }) async {
    final repo = await makeRepo(
      signedIn: true,
      onboarded: onboarded,
      healthConsent: onboarded,
    );
    await repo.signOut();
    return repo;
  }

  group('guest setup', () {
    testWidgets('a guest answers every question and sees the plan, no account',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);

      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      expect(
          find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
      expect(find.text('Your first 7 days'), findsOneWidget,
          reason: 'the week is built on the phone');
      expect(find.textContaining('kcal'), findsWidgets);
      expect(find.text('Save my plan'), findsOneWidget);
      expect(find.text('I already have an account'), findsOneWidget);
      expect(find.text('Start your free week'), findsNothing,
          reason: 'the paywall comes after the account');
      expect(find.text('Continue read-only'), findsNothing);

      // No account, and nothing was written for one.
      expect(repo.currentUser, isNull);
      expect(fuel.confirmedPlanFor, isEmpty);
      expect(fuel.draftsFor, isEmpty);
    });

    testWidgets('consent comes before the first question about the body',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);

      await welcomeAndConsent(tester);

      expect(find.byType(HealthConsentScreen), findsOneWidget);
      expect(find.text('What should Fighter Edge build first?'), findsNothing);
      expect(find.text('Not now'), findsOneWidget);
      expect(find.text('Delete my account instead'), findsNothing);
      // The consent screen says where the data is until there is an account.
      expect(find.textContaining('On this phone only'), findsOneWidget);
      // Nothing is kept on the phone before the person agrees.
      expect(await guestDraft(), isNull);

      await tap(tester, 'I agree');
      expect(
          find.text('What should Fighter Edge build first?'), findsOneWidget);
    });

    testWidgets('consent is recorded on the phone with its purpose and version',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await welcomeAndConsent(tester);
      await tap(tester, 'I agree');

      final draft = await guestDraft();
      expect(draft, isNotNull);
      expect(draft!['consent'], {
        'purpose': DataConsentPurpose.healthData.key,
        'version': DataConsentPurpose.healthData.currentVersion,
      });
      expect(repo.currentUser, isNull);
    });

    testWidgets('declining leaves setup and keeps nothing', (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await welcomeAndConsent(tester);

      await tap(tester, 'Not now');

      expect(find.text('Get started'), findsOneWidget);
      expect(await guestDraft(), isNull);
    });

    testWidgets('leaving and coming back resumes where the guest was',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await welcomeAndConsent(tester);
      await tap(tester, 'I agree');
      await tap(tester, 'Improve technique');
      await tap(tester, 'Continue');
      expect(find.text('What should EdgeFuel optimize for?'), findsOneWidget);

      // The app is closed and opened again.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await tap(tester, 'Get started');

      expect(find.text('What should EdgeFuel optimize for?'), findsOneWidget,
          reason: 'no second welcome, no second consent');
      await tap(tester, 'Back');
      final chip = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('Improve technique'),
        matching: find.byType(ChoiceChip),
      ));
      expect(chip.selected, isTrue);
    });

    testWidgets('the plan reveal comes back too, with its week',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await tap(tester, 'Get started');

      expect(
          find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
      expect(find.text('Your first 7 days'), findsOneWidget);
      expect(find.text('Save my plan'), findsOneWidget);
    });

    testWidgets('a guest draft carries only the answers, never an identity',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((k) => k.startsWith('fe_onboarding_draft')),
        isEmpty,
        reason: 'no account-keyed draft exists before the account',
      );
      final draft = (await guestDraft())!;
      expect(draft['ready'], isTrue);
      expect(draft.keys, isNot(contains('email')));
      expect(draft.keys, isNot(contains('userId')));
    });

    testWidgets('every question step is reported, as a number only',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      final telemetry = MemoryTelemetry();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, telemetry: telemetry));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      final steps = [
        for (final r in telemetry.records)
          if (r.event == TelemetryEvent.onboardingStepViewed)
            r.parameters['step'],
      ];
      expect(steps.toSet(),
          {for (var i = 1; i <= SetupProgress.questionUnits; i++) i},
          reason: 'none dropped by the allow-list, including the last');
    });

    testWidgets('onboarding events carry a step number and nothing else',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      final telemetry = MemoryTelemetry();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, telemetry: telemetry));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      final onboarding = telemetry.records.where((r) =>
          r.event == TelemetryEvent.onboardingStepViewed ||
          r.event == TelemetryEvent.planRevealed);
      expect(onboarding, isNotEmpty);
      for (final record in onboarding) {
        expect(record.parameters.keys.toSet().difference({'step'}), isEmpty,
            reason: '${record.event} must not carry anything but a step');
      }
      expect(
        telemetry.records.map((r) => r.event),
        isNot(contains(TelemetryEvent.onboardingCompleted)),
        reason: 'completion is reported once the account exists',
      );
    });
  });

  group('saving the plan', () {
    testWidgets(
        '"Save my plan" -> sign-up -> consent and answers are in the account, '
        'the guest draft is gone, and the paywall follows', (tester) async {
      tallView(tester);
      final repo = await makeRepo();
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      await tap(tester, 'Save my plan');
      expect(find.text('Save your plan'), findsOneWidget);
      expect(find.text('Step 1 of 10'), findsNothing);
      await createAccount(tester);

      final user = repo.currentUser!;
      // Consent first, then the answers, all on the new account.
      expect(user.hasHealthDataConsent, isTrue);
      expect(user.consents.recordFor(DataConsentPurpose.healthData)!.version,
          DataConsentPurpose.healthData.currentVersion);
      expect(fuel.confirmedPlanFor, [user.id]);
      expect(await guestDraft(), isNull);
      // Setup completes after the paywall, exactly as before.
      expect(user.onboardingComplete, isFalse);
      expect(
          find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
      expect(find.text('Your plan is saved.'), findsOneWidget);
      expect(find.text('Save my plan'), findsNothing);
      // No store here, so the way on is the read-only continuation.
      await tap(tester, 'Continue read-only');
      expect(repo.currentUser!.onboardingComplete, isTrue);
      expect(repo.currentUser!.goal, 'Build fight-camp structure');
      expect(find.byType(HomeShell), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(OnboardingDraftStore.key(user.id)), isNull);
    });

    for (final provider in ['Google', 'Apple']) {
      testWidgets(
          'Continue with $provider on the save path moves the answers into '
          'the new account', (tester) async {
        tallView(tester);
        final repo = await makeRepo();
        final fuel = _SpyEdgeFuelRepository();
        await tester
            .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
        await settle(tester);
        await welcomeAndConsent(tester);
        await questionsToReveal(tester);

        await tap(tester, 'Save my plan');
        // One tap options lead; the email form follows them.
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(find.text('Continue with Apple'), findsOneWidget);
        expect(find.text('More ways to sign in'), findsNothing);
        expect(find.text('Email me a sign-in code'), findsNothing);
        expect(
          tester.getTopLeft(find.text('Continue with Google')).dy,
          lessThan(tester.getTopLeft(find.byType(TextField).first).dy),
        );
        await tap(tester, 'Continue with $provider');

        final user = repo.currentUser!;
        expect(user.hasHealthDataConsent, isTrue);
        expect(fuel.confirmedPlanFor, [user.id]);
        expect(await guestDraft(), isNull);
        expect(user.onboardingComplete, isFalse);
        expect(find.text('Your plan is saved.'), findsOneWidget);
        expect(find.text('Continue read-only'), findsOneWidget);
      });
    }

    testWidgets(
        'a guest who signs in to an account that is not set up yet '
        'uses the answers given here', (tester) async {
      tallView(tester);
      final repo = await repoWithSignedOutAccount(onboarded: false);
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      await tap(tester, 'I already have an account');
      await tester.enterText(find.byType(TextField).at(0), testEmail);
      await tester.enterText(find.byType(TextField).at(1), testPassword);
      await tester.tap(find.byType(PrimaryButton));
      await settle(tester);

      final user = repo.currentUser!;
      expect(user.hasHealthDataConsent, isTrue);
      expect(fuel.confirmedPlanFor, [user.id]);
      expect(await guestDraft(), isNull);
      expect(
          find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
    });

    testWidgets(
        'signing in to an account that is already set up leaves it alone and '
        'drops the guest answers', (tester) async {
      tallView(tester);
      final repo = await repoWithSignedOutAccount(onboarded: true);
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester, weight: '95');
      expect(await guestDraft(), isNotNull);

      await tap(tester, 'I already have an account');
      await tester.enterText(find.byType(TextField).at(0), testEmail);
      await tester.enterText(find.byType(TextField).at(1), testPassword);
      await tester.tap(find.byType(PrimaryButton));
      await settle(tester);

      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.textContaining('already has a plan'), findsOneWidget,
          reason: 'the person is told, briefly');
      final user = repo.currentUser!;
      expect(user.startingWeightKg, 77.2, reason: 'the account is untouched');
      expect(user.weeklyTrainingDays, 4);
      expect(fuel.confirmedPlanFor, isEmpty);
      expect(fuel.draftsFor, isEmpty);
      expect(await guestDraft(), isNull);
    });

    testWidgets(
        'an account whose profile has not been read yet is not mistaken for a '
        'new one', (tester) async {
      tallView(tester);
      SharedPreferences.setMockInitialValues({});
      final repo = _SlowProfileAuthRepository();
      await repo.init();
      await repo.signUpWithEmail(
        email: testEmail,
        password: testPassword,
        displayName: testName,
      );
      await repo.setDataConsent(DataConsentPurpose.healthData, granted: true);
      await repo.completeOnboarding(
        goal: 'Gain muscle',
        experienceLevel: 'Advanced',
        weeklyTrainingDays: 6,
        startingWeightKg: 80,
      );
      await repo.signOut();
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);
      await welcomeAndConsent(tester);
      await questionsToReveal(tester);

      await tap(tester, 'I already have an account');
      await tester.enterText(find.byType(TextField).at(0), testEmail);
      await tester.enterText(find.byType(TextField).at(1), testPassword);
      await tester.tap(find.byType(PrimaryButton));
      // The skeleton shimmers for as long as it waits, so pumpAndSettle would
      // never come back.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SetupStepSkeleton), findsOneWidget);

      // The profile is still unknown: nothing is written, the guest answers
      // wait on the phone.
      expect(fuel.confirmedPlanFor, isEmpty);
      expect(find.text('Save my plan'), findsNothing);
      expect(await guestDraft(), isNotNull);

      // The profile arrives: it is already set up, so it is left alone.
      await repo.profileArrives();
      await settle(tester);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(fuel.confirmedPlanFor, isEmpty);
      expect(repo.currentUser!.weeklyTrainingDays, 6);
      expect(await guestDraft(), isNull);
    });

    testWidgets('a stale guest draft is dropped when a set-up account opens',
        (tester) async {
      tallView(tester);
      final repo = await makeRepo(signedIn: true, onboarded: true);
      await const OnboardingDraftStore().writeGuest({
        'consent': OnboardingDraftStore.guestConsentRecord(),
        'step': 3,
      });

      await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
      await settle(tester);

      expect(find.byType(HomeShell), findsOneWidget);
      expect(await guestDraft(), isNull);
    });
  });

  group('accounts that are already signed in', () {
    testWidgets(
        'an account without setup is unchanged: consent goes to the '
        'account, nothing is kept as a guest', (tester) async {
      tallView(tester);
      final repo = await makeRepo(signedIn: true, healthConsent: false);
      final fuel = _SpyEdgeFuelRepository();
      await tester
          .pumpWidget(FighterEdgeApp(authRepo: repo, edgeFuelRepo: fuel));
      await settle(tester);

      await tap(tester, 'Continue');
      await tap(tester, 'Continue');
      await tap(tester, 'Build my plan');
      expect(find.byType(HealthConsentScreen), findsOneWidget);
      expect(find.text('Not now, sign out'), findsOneWidget);
      await questionsToReveal(tester);

      expect(repo.currentUser!.hasHealthDataConsent, isTrue);
      expect(fuel.confirmedPlanFor, [repo.currentUser!.id]);
      expect(find.text('Save my plan'), findsNothing);
      expect(find.text('Continue read-only'), findsOneWidget);
      expect(await guestDraft(), isNull);
    });
  });
}
