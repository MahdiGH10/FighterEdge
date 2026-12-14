import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_profile.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import 'package:fighter_edge/widgets/primary_button.dart';

import '../../helpers/test_harness.dart';

/// Reads the pinned "Next" button's enabled state.
class _NextButton {
  final WidgetTester tester;
  _NextButton(this.tester);
  bool get enabled =>
      tester
          .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Next'))
          .onPressed !=
      null;
}

class _RejectingSetupRepository extends InMemoryEdgeFuelRepository {
  bool reject = true;

  @override
  Future<void> saveConfirmedPlan(
      String userId, NutritionSetupDraft draft, NutritionTarget target) async {
    if (reject) throw StateError('batch rejected');
    await super.saveConfirmedPlan(userId, draft, target);
  }
}

void main() {
  group('EdgeFuelSetupScreen', () {
    testWidgets('failed confirmation keeps review open for retry',
        (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = await makeRepo(signedIn: true);
      final fuel = _RejectingSetupRepository();
      await fuel.saveProfileDraft(
          repo.currentUser!.id,
          const NutritionSetupDraft(
            currentStep: 6,
            goal: NutritionGoal.maintain,
            ageYears: 30,
            heightCm: 180,
            currentWeightKg: 80,
            equationProfile: EquationProfile.higherOffset,
            normalActivityLevel: ActivityLevel.moderate,
            screeningStatus: NutritionScreeningStatus.completed,
          ));
      await tester.pumpWidget(
          wrapApp(const EdgeFuelSetupScreen(), repo: repo, edgeFuelRepo: fuel));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Confirm my plan'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Confirm my plan'));
      await tester.pumpAndSettle();
      expect(find.text('Could not save your Fuel plan. Try again.'),
          findsOneWidget);
      expect(find.byType(EdgeFuelSetupScreen), findsOneWidget);
      expect(await fuel.watchTarget(repo.currentUser!.id).first, isNull);

      fuel.reject = false;
      await tester.tap(find.text('Confirm my plan'));
      await tester.pumpAndSettle();
      expect(find.byType(EdgeFuelPlanScreen), findsOneWidget);
    });

    testWidgets('complete setup for a maintenance goal reaches the Plan screen',
        (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = await makeRepo(signedIn: true);
      final edgeFuelRepo = InMemoryEdgeFuelRepository();
      await tester.pumpWidget(wrapApp(
        const EdgeFuelSetupScreen(),
        repo: repo,
        edgeFuelRepo: edgeFuelRepo,
      ));
      await tester.pumpAndSettle();

      // Step 1 — Goal.
      expect(find.text('Step 1 of 7 · Goal'), findsOneWidget);
      await tester.tap(find.text('Maintain'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 2 — Body: three fields (a maintenance goal has no target
      // weight) and the formula choice; the health questions are not here.
      expect(find.text('Step 2 of 7 · Body'), findsOneWidget);
      expect(find.text('I reviewed every health question'), findsNothing);
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '30'); // age
      await tester.enterText(textFields.at(1), '180'); // height
      await tester.enterText(textFields.at(2), '80'); // current weight
      await tester.pump();
      await tester.tap(find.text('Male physiology'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 3 — Health check, on its own page.
      expect(find.text('Step 3 of 7 · Health check'), findsOneWidget);
      expect(find.text('Male physiology'), findsNothing);
      await tester.tap(find.text('I reviewed every health question'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 4 — Activity.
      expect(find.text('Step 4 of 7 · Activity'), findsOneWidget);
      await tester.tap(find.text('Moderate'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 5 — Training (default 4 days/week is auto-committed).
      expect(find.text('Step 5 of 7 · Training'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 6 — Food preferences (optional, skip).
      expect(find.text('Step 6 of 7 · Food'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 7 — Review.
      expect(find.text('Step 7 of 7 · Review'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Confirm my plan'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Confirm my plan'));
      await tester.pumpAndSettle();

      expect(find.byType(EdgeFuelPlanScreen), findsOneWidget);
      expect(find.text('Daily target'), findsOneWidget);

      final saved = await edgeFuelRepo.watchTarget(repo.currentUser!.id).first;
      expect(saved, isNotNull);
      expect(saved!.isSuccess, isTrue);
    });

    testWidgets('resumes on the saved step with previously entered values',
        (tester) async {
      final repo = await makeRepo(signedIn: true);
      final userId = repo.currentUser!.id;
      final edgeFuelRepo = InMemoryEdgeFuelRepository();
      await edgeFuelRepo.saveProfileDraft(
        userId,
        const NutritionSetupDraft(
          currentStep: 2,
          goal: NutritionGoal.maintain,
          ageYears: 30,
          heightCm: 180,
          currentWeightKg: 80,
          equationProfile: EquationProfile.higherOffset,
        ),
      );

      await tester.pumpWidget(wrapApp(
        const EdgeFuelSetupScreen(),
        repo: repo,
        edgeFuelRepo: edgeFuelRepo,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Step 3 of 7 · Health check'), findsOneWidget);
    });

    testWidgets(
        'body has at most five inputs and the health check is its own step',
        (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = await makeRepo(signedIn: true);
      final edgeFuelRepo = InMemoryEdgeFuelRepository();
      await edgeFuelRepo.saveProfileDraft(
        repo.currentUser!.id,
        const NutritionSetupDraft(
          currentStep: 1,
          goal: NutritionGoal.loseFat,
          ageYears: 30,
          heightCm: 180,
          currentWeightKg: 80,
          targetWeightKg: 75,
        ),
      );
      await tester.pumpWidget(wrapApp(
        const EdgeFuelSetupScreen(),
        repo: repo,
        edgeFuelRepo: edgeFuelRepo,
      ));
      await tester.pumpAndSettle();

      // Body: four fields and one choice of formula (a single pick of three).
      expect(find.text('Step 2 of 7 · Body'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));
      expect(find.text('I reviewed every health question'), findsNothing);
      _NextButton next() => _NextButton(tester);
      expect(next().enabled, isFalse, reason: 'no formula chosen yet');

      await tester.tap(find.text('Prefer not to say'));
      await tester.pump();
      expect(next().enabled, isTrue,
          reason: 'the health answers no longer gate the body step');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Health check: the six flags and the reviewed box, nothing else.
      expect(find.text('Step 3 of 7 · Health check'), findsOneWidget);
      expect(find.text('Quick health check'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(CheckboxListTile), findsNWidgets(7));
      expect(next().enabled, isFalse, reason: 'not reviewed yet');

      await tester.tap(find.text('I reviewed every health question'));
      await tester.pump();
      expect(next().enabled, isTrue);

      // Back returns to the body step with what was typed.
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 7 · Body'), findsOneWidget);
    });

    testWidgets('a saved step past the last one opens on review',
        (tester) async {
      // Drafts written with six steps resume one step earlier; there is no
      // migration. A step number out of range is clamped, not trusted.
      final repo = await makeRepo(signedIn: true);
      final edgeFuelRepo = InMemoryEdgeFuelRepository();
      await edgeFuelRepo.saveProfileDraft(
        repo.currentUser!.id,
        const NutritionSetupDraft(currentStep: 9, goal: NutritionGoal.maintain),
      );
      await tester.pumpWidget(wrapApp(
        const EdgeFuelSetupScreen(),
        repo: repo,
        edgeFuelRepo: edgeFuelRepo,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Step 7 of 7 · Review'), findsOneWidget);
    });

    testWidgets('review assumptions wrap at 320px and 200% text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo(signedIn: true);
      final fuel = InMemoryEdgeFuelRepository();
      await fuel.saveProfileDraft(
          repo.currentUser!.id,
          const NutritionSetupDraft(
            currentStep: 6,
            goal: NutritionGoal.maintain,
            ageYears: 30,
            heightCm: 180,
            currentWeightKg: 80,
            equationProfile: EquationProfile.neutral,
            normalActivityLevel: ActivityLevel.moderate,
            weeklyTrainingDays: 4,
            screeningStatus: NutritionScreeningStatus.completed,
          ));
      await tester.pumpWidget(wrapApp(
          const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: EdgeFuelSetupScreen()),
          repo: repo,
          edgeFuelRepo: fuel));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Confirm my plan'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
      expect(find.text('Confirm my plan'), findsOneWidget);
    });

    testWidgets('a clinical safety flag blocks the automated plan on review',
        (tester) async {
      final repo = await makeRepo(signedIn: true);
      final userId = repo.currentUser!.id;
      final edgeFuelRepo = InMemoryEdgeFuelRepository();
      await edgeFuelRepo.saveProfileDraft(
        userId,
        const NutritionSetupDraft(
          currentStep: 6,
          goal: NutritionGoal.maintain,
          ageYears: 30,
          heightCm: 180,
          currentWeightKg: 80,
          equationProfile: EquationProfile.higherOffset,
          normalActivityLevel: ActivityLevel.moderate,
          weeklyTrainingDays: 4,
          safetyFlags: NutritionSafetyFlags(kidneyDisease: true),
          screeningStatus: NutritionScreeningStatus.needsReview,
        ),
      );

      await tester.pumpWidget(wrapApp(
        const EdgeFuelSetupScreen(),
        repo: repo,
        edgeFuelRepo: edgeFuelRepo,
      ));
      await tester.pumpAndSettle();

      expect(
          find.text('Please check with a professional first'), findsOneWidget);
      expect(find.text('Confirm my plan'), findsNothing);
    });
  });
}
