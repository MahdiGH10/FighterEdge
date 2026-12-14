import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/fight_camp/domain/camp_screening.dart';
import 'package:fighter_edge/features/fight_camp/presentation/camp_screening_from_draft.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_screen.dart';
import 'package:fighter_edge/theme/glass_policy.dart';

import '../helpers/test_harness.dart';

class _FailingOnboardingPlanRepository extends InMemoryEdgeFuelRepository {
  bool reject = true;

  @override
  Future<void> saveConfirmedPlan(
      String userId, NutritionSetupDraft draft, NutritionTarget target) async {
    if (reject) throw StateError('batch rejected');
    await super.saveConfirmedPlan(userId, draft, target);
  }
}

Future<void> _tapVisible(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _reachBody(WidgetTester tester) async {
  await _tapVisible(tester, 'Skip');
  await _tapVisible(tester, 'Continue');
  await _tapVisible(tester, 'Continue');
  expect(find.text('Tell us your starting point.'), findsOneWidget);
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), '30');
  await tester.enterText(fields.at(1), '180');
  await tester.enterText(fields.at(2), '80');
  await tester.pumpAndSettle();
}

/// Body details done: on to the health check, its own step.
Future<void> _toHealth(WidgetTester tester) async {
  await _tapVisible(tester, 'Continue');
  expect(find.text('Quick health check'), findsOneWidget);
}

Future<void> _finishQuestions(WidgetTester tester) async {
  // Formula, daily activity, training rhythm, then Review.
  for (var step = 0; step < 4; step++) {
    await _tapVisible(tester, 'Continue');
  }
  expect(find.text('Your first plan is ready.'), findsOneWidget);
  await _tapVisible(tester, 'Start my plan');
}

void main() {
  testWidgets('health screening renders in reduced transparency',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      const GlassPolicyScope(
        policy: GlassPolicy(reduceTransparency: true),
        child: OnboardingScreen(),
      ),
      repo: authRepo,
    ));
    await tester.pumpAndSettle();
    await _reachBody(tester);
    // The body step no longer carries the screening.
    expect(find.text('Quick health check'), findsNothing);
    await _toHealth(tester);
    expect(tester.takeException(), isNull);
    await _tapVisible(tester, 'I reviewed every health question');
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed initial plan commit leaves setup restricted and retries',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    final fuelRepo = _FailingOnboardingPlanRepository();
    await tester.pumpWidget(wrapApp(
      const OnboardingScreen(),
      repo: authRepo,
      edgeFuelRepo: fuelRepo,
    ));
    await tester.pumpAndSettle();
    await _reachBody(tester);
    await _toHealth(tester);
    await _tapVisible(tester, 'I reviewed every health question');
    await _finishQuestions(tester);
    expect(find.text('Could not save setup. Try again.'), findsOneWidget);
    expect(await fuelRepo.watchTarget(authRepo.currentUser!.id).first, isNull);
    expect(await fuelRepo.watchProfileDraft(authRepo.currentUser!.id).first,
        isNull);

    fuelRepo.reject = false;
    await _tapVisible(tester, 'Start my plan');
    expect(find.text('Your first Fighter Edge plan is ready'), findsOneWidget);
    expect(
        (await fuelRepo.watchProfileDraft(authRepo.currentUser!.id).first)
            ?.confirmed,
        isTrue);
    expect(
        (await fuelRepo.watchTarget(authRepo.currentUser!.id).first)?.isSuccess,
        isTrue);
  });

  testWidgets('initial onboarding requires explicit review before a target',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    final fuelRepo = InMemoryEdgeFuelRepository();
    await tester.pumpWidget(wrapApp(
      const OnboardingScreen(),
      repo: authRepo,
      edgeFuelRepo: fuelRepo,
    ));
    await tester.pumpAndSettle();
    await _reachBody(tester);
    await _toHealth(tester);

    for (final question in const [
      'Pregnant or breastfeeding',
      'Eating-disorder history or symptoms',
      'Diabetes requiring medication',
      'Kidney disease',
      'Serious liver disease',
      'Another clinician-managed diet',
    ]) {
      expect(find.text(question), findsOneWidget);
    }
    await _tapVisible(tester, 'Continue');
    expect(find.text('Review every health question before creating a target.'),
        findsOneWidget);
    // The error sits on the health step, which stays on screen.
    expect(find.text('Quick health check'), findsOneWidget);
    expect(find.text('Tell us your starting point.'), findsNothing);

    await _tapVisible(tester, 'I reviewed every health question');
    await _finishQuestions(tester);
    final draft =
        await fuelRepo.watchProfileDraft(authRepo.currentUser!.id).first;
    final target = await fuelRepo.watchTarget(authRepo.currentUser!.id).first;
    expect(draft?.screeningStatus, NutritionScreeningStatus.completed);
    expect(draft?.confirmed, isTrue);
    expect(campScreeningFromDraft(draft), CampScreening.cleared);
    expect(target?.isSuccess, isTrue);
  });

  testWidgets('a reviewed clinical flag never creates an automated target',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    final fuelRepo = InMemoryEdgeFuelRepository();
    await tester.pumpWidget(wrapApp(
      const OnboardingScreen(),
      repo: authRepo,
      edgeFuelRepo: fuelRepo,
    ));
    await tester.pumpAndSettle();
    await _reachBody(tester);
    await _toHealth(tester);
    await _tapVisible(tester, 'Kidney disease');
    await _tapVisible(tester, 'I reviewed every health question');
    await _finishQuestions(tester);

    final draft =
        await fuelRepo.watchProfileDraft(authRepo.currentUser!.id).first;
    final target = await fuelRepo.watchTarget(authRepo.currentUser!.id).first;
    expect(draft?.screeningStatus, NutritionScreeningStatus.needsReview);
    expect(draft?.confirmed, isFalse);
    expect(
        campScreeningFromDraft(draft), CampScreening.needsProfessionalReview);
    expect(target, isNull);
  });
  testWidgets('body details are checked on the body step, not the health step',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: authRepo));
    await tester.pumpAndSettle();
    await _tapVisible(tester, 'Skip');
    await _tapVisible(tester, 'Continue');
    await _tapVisible(tester, 'Continue');
    expect(find.text('Tell us your starting point.'), findsOneWidget);

    // Nothing typed: the age error shows and the step stays put.
    await _tapVisible(tester, 'Continue');
    expect(find.text('Enter an age from 18 to 90 for automated targets.'),
        findsOneWidget);
    expect(find.text('Tell us your starting point.'), findsOneWidget);
    expect(find.text('Quick health check'), findsNothing);
  });

  testWidgets('the health step goes back to the body step and keeps answers',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final authRepo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: authRepo));
    await tester.pumpAndSettle();
    await _reachBody(tester);
    await _toHealth(tester);
    await _tapVisible(tester, 'Kidney disease');

    await _tapVisible(tester, 'Back');
    expect(find.text('Tell us your starting point.'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        '30');
    await _tapVisible(tester, 'Continue');
    final kidney = tester.widget<CheckboxListTile>(find.ancestor(
      of: find.text('Kidney disease'),
      matching: find.byType(CheckboxListTile),
    ));
    expect(kidney.value, isTrue);
  });
}
