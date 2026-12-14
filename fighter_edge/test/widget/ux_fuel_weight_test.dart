import 'dart:async';

import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_log_entry.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_day.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import 'package:fighter_edge/features/fight_camp/data/in_memory_fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/domain/calendar.dart';
import 'package:fighter_edge/features/fight_camp/domain/fight_camp.dart';
import 'package:fighter_edge/features/fight_camp/domain/weight_cut_policy.dart';
import 'package:fighter_edge/features/fight_camp/presentation/fight_camp_controller.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_setup_screen.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/features/weekly_review/presentation/weekly_review_screen.dart';
import 'package:fighter_edge/screens/nutrition_screen.dart';
import 'package:fighter_edge/screens/weight_tracker_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/theme/app_icons.dart';
import 'package:fighter_edge/widgets/app_scaffold.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/widgets/progress_ring.dart';
import 'package:fighter_edge/widgets/segmented_tabs.dart';
import 'package:fighter_edge/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/test_harness.dart';

/// Never delivers the day: the Fuel tab stays in its first-load state.
class _NeverLoadsFuel extends InMemoryEdgeFuelRepository {
  @override
  Stream<NutritionDay> watchNutritionDay(
    String userId,
    DateTime localDate, {
    NutritionTarget? targetSnapshot,
  }) =>
      StreamController<NutritionDay>().stream;
}

/// UX pass, group G: Fuel, weekly review, weight tracker and fight setup.
void main() {
  void phone(WidgetTester tester, {double height = 844}) {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  FoodLogEntry oats({String notes = '80 g'}) => FoodLogEntry(
        id: 'm1',
        name: 'Oats and milk',
        notes: notes,
        calories: 350,
        proteinGrams: 12,
        carbGrams: 60,
        fatGrams: 6,
        source: FoodLogSource.manual,
        loggedAt: DateTime.now(),
      );

  Future<InMemoryEdgeFuelRepository> withTarget(String userId) async {
    final repo = InMemoryEdgeFuelRepository();
    await repo.saveTarget(
        userId,
        NutritionTarget(
          status: NutritionTargetStatus.success,
          policyVersion: 1,
          calculatedAt: DateTime(2026, 9, 26),
          targetCalories: 2500,
          proteinGrams: 150,
          carbGrams: 280,
          fatGrams: 87,
        ));
    await repo.saveProfileDraft(
        userId,
        const NutritionSetupDraft(
            confirmed: true,
            screeningStatus: NutritionScreeningStatus.completed));
    return repo;
  }

  // The crimson family: fills and small text that mean "do this".
  final crimson = <Color>{
    AppColors.primary,
    AppColors.primaryFill,
    AppColors.accentText,
  };

  bool isCrimsonSpan(InlineSpan span) {
    if (span is! TextSpan) return false;
    if (crimson.contains(span.style?.color)) return true;
    return (span.children ?? const []).any(isCrimsonSpan);
  }

  /// Icons and text in a crimson colour that are not inside [allowed].
  List<String> crimsonOutside(WidgetTester tester, Finder allowed) {
    final inside = <Element>{
      for (final e in allowed.evaluate()) ...[e],
    };
    bool isInside(Element element) {
      var found = false;
      element.visitAncestorElements((a) {
        if (inside.contains(a)) {
          found = true;
          return false;
        }
        return true;
      });
      return found;
    }

    return [
      for (final e in find.byType(Icon).evaluate())
        if (crimson.contains((e.widget as Icon).color) && !isInside(e))
          'icon ${(e.widget as Icon).icon}',
      for (final e in find.byType(RichText).evaluate())
        if (isCrimsonSpan((e.widget as RichText).text) && !isInside(e))
          'text ${(e.widget as RichText).text.toPlainText()}',
    ];
  }

  group('Fuel tab', () {
    testWidgets('loads as a skeleton, not a spinner, with no entry actions',
        (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(const Scaffold(body: NutritionScreen()),
          repo: repo, edgeFuelRepo: _NeverLoadsFuel()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // The first snapshot may hold a log from another device: nothing can be
      // logged until it has been merged.
      expect(find.byKey(const ValueKey('fuel-log-food')), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
    });

    testWidgets('Log food is the only crimson control', (tester) async {
      phone(tester, height: 1400);
      final repo = await makeRepo(signedIn: true);
      final fuelRepo = await withTarget(repo.currentUser!.id);
      await tester.pumpWidget(wrapApp(const Scaffold(body: NutritionScreen()),
          repo: repo, edgeFuelRepo: fuelRepo));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(NutritionScreen));
      await tester
          .runAsync(() => context.read<EdgeFuelController>().addEntry(oats()));
      await tester.pumpAndSettle();

      final logFood = find.byKey(const ValueKey('fuel-log-food'));
      expect(logFood, findsOneWidget);
      // Today: ring, macros, food row.
      expect(tester.widget<ProgressRing>(find.byType(ProgressRing)).gradient,
          AppColors.progressRamp);
      final row = find.byKey(const ValueKey('m1'));
      expect(row, findsOneWidget);
      expect(crimsonOutside(tester, logFood), isEmpty);

      // Meals: quick adds and the quick-start tiles are neutral too.
      await tester.tap(find.descendant(
          of: find.byType(SegmentedTabs), matching: find.text('Meals')));
      await tester.pumpAndSettle();
      expect(crimsonOutside(tester, logFood), isEmpty);
      await tester.runAsync(
          () => context.read<EdgeFuelController>().deleteEntry(oats()));
      await tester.pumpAndSettle();
      expect(find.text('Start with something simple'), findsOneWidget);
      expect(find.byIcon(AppIcons.plusCircle), findsWidgets);
      expect(crimsonOutside(tester, logFood), isEmpty);
    });

    Future<void> openManual(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('fuel-log-food')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enter macros manually'));
      await tester.pumpAndSettle();
    }

    Finder sheetFields() => find.descendant(
        of: find.byKey(const ValueKey('manual-food-sheet')),
        matching: find.byType(TextField));

    testWidgets('manual food entry is two fields, five after the reveal',
        (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(
          wrapApp(const Scaffold(body: NutritionScreen()), repo: repo));
      await tester.pumpAndSettle();
      await openManual(tester);

      expect(find.text('Add food'), findsOneWidget);
      expect(sheetFields(), findsNWidgets(2));
      expect(find.text('Notes'), findsNothing);
      expect(find.text('Add protein, carbs and fat'), findsOneWidget);

      // Save is pinned under the fields, in the bottom third.
      final save = find.byKey(const ValueKey('manual-food-save'));
      expect(tester.getBottomLeft(save).dy, greaterThan(844 * 2 / 3));

      await tester.tap(find.text('Add protein, carbs and fat'));
      await tester.pumpAndSettle();
      expect(sheetFields(), findsNWidgets(5));
      expect(find.text('Add protein, carbs and fat'), findsNothing);

      // The three macros are saved with the entry.
      await tester.enterText(
          find.widgetWithText(TextField, 'Food or meal name'), 'Rice bowl');
      await tester.enterText(find.widgetWithText(TextField, 'Calories'), '600');
      await tester.enterText(find.widgetWithText(TextField, 'Protein'), '40');
      await tester.enterText(find.widgetWithText(TextField, 'Carbs'), '70');
      await tester.enterText(find.widgetWithText(TextField, 'Fats'), '12');
      await tester.tap(save);
      await tester.pumpAndSettle();
      final fuel = tester
          .element(find.byType(NutritionScreen))
          .read<EdgeFuelController>();
      final entry = fuel.entries.single;
      expect(
          [entry.calories, entry.proteinGrams, entry.carbGrams, entry.fatGrams],
          [600, 40, 70, 12]);
    });

    testWidgets('editing an entry keeps its note, whatever else changes',
        (tester) async {
      phone(tester, height: 1400);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(
          wrapApp(const Scaffold(body: NutritionScreen()), repo: repo));
      await tester.pumpAndSettle();
      final fuel = tester
          .element(find.byType(NutritionScreen))
          .read<EdgeFuelController>();
      await tester.runAsync(
          () => fuel.addEntry(oats(notes: '80 g · from Greek yogurt')));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
          of: find.byKey(const ValueKey('m1')),
          matching: find.text('Oats and milk')));
      await tester.pumpAndSettle();
      expect(find.text('Edit food'), findsOneWidget);
      expect(find.text('Notes'), findsNothing);
      // It already has macros, so they are shown from the start.
      expect(sheetFields(), findsNWidgets(5));

      await tester.enterText(
          find.widgetWithText(TextField, 'Food or meal name'), 'Porridge');
      await tester.tap(find.byKey(const ValueKey('manual-food-save')));
      await tester.pumpAndSettle();

      final entry = fuel.entries.single;
      expect(entry.name, 'Porridge');
      expect(entry.notes, '80 g · from Greek yogurt');
      expect(entry.id, 'm1');
    });
  });

  group('weekly review', () {
    testWidgets('loads as a skeleton shaped like the review, not a spinner',
        (tester) async {
      phone(tester, height: 1600);
      final repo = await makeRepo(signedIn: true);
      final data = InMemoryDataRepository();
      final userId = repo.currentUser!.id;
      final state = AppState(dataRepository: data)..setUser(userId);
      final plan = PlanController(log: state, repository: data)
        ..configure(userId: userId);
      await tester.pumpWidget(wrapApp(
          WeeklyReviewScreen(weekStart: DateTime(2026, 10, 19)),
          repo: repo,
          state: state,
          planController: plan));
      // The nutrition choice is read asynchronously: the first frames wait.
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Recommendation'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text('Recommendation'), findsOneWidget);
    });
  });

  group('weight tracker', () {
    Future<AppState> pumpTracker(
      WidgetTester tester, {
      double? goalKg,
      double? nextKg,
    }) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      final state = AppState();
      await tester.pump();
      final fuelRepo = InMemoryEdgeFuelRepository();
      if (goalKg != null) {
        await fuelRepo.saveProfileDraft(
            repo.currentUser!.id,
            NutritionSetupDraft(
                goal: NutritionGoal.loseFat, targetWeightKg: goalKg));
      }
      if (nextKg != null) {
        state.addWeight(DateTime.now(), nextKg);
      }
      await tester.pumpWidget(wrapApp(const WeightTrackerScreen(),
          repo: repo, state: state, edgeFuelRepo: fuelRepo));
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('Add weigh-in is pinned at the bottom and the header has no +',
        (tester) async {
      await pumpTracker(tester);
      final add = find.byKey(const ValueKey('weight-add'));
      expect(add, findsOneWidget);
      expect(tester.getBottomLeft(add).dy, greaterThan(844 * 2 / 3));
      expect(
          find.descendant(
              of: find.byType(AppHeader), matching: find.byIcon(AppIcons.plus)),
          findsNothing);

      // Still pinned after scrolling the history away.
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('weight-add')), findsOneWidget);
      expect(tester.getBottomLeft(add).dy, greaterThan(844 * 2 / 3));
    });

    test('a change is toward the goal only when it closes the gap', () {
      bool toward(double latest, double delta, double? goal) =>
          weightMovedTowardGoal(latestKg: latest, deltaKg: delta, goalKg: goal);
      expect(toward(81, -1, 75), isTrue, reason: 'losing toward a lower goal');
      expect(toward(83, 1, 90), isTrue, reason: 'gaining toward a higher goal');
      expect(toward(83, 1, 75), isFalse, reason: 'gaining away from the goal');
      expect(toward(81, -1, 90), isFalse, reason: 'losing away from the goal');
      expect(toward(81, 0, 75), isFalse, reason: 'no change');
      expect(toward(81, -1, null), isFalse, reason: 'no goal to judge by');
    });

    Color? changeColor(WidgetTester tester) => tester
        .widget<Text>(find.textContaining('vs last weigh-in'))
        .style
        ?.color;

    testWidgets('the change is green only when it moves toward the goal',
        (tester) async {
      final state = AppState();
      await tester.pump();
      final start = state.latestWeight;
      expect(start, greaterThan(0));
      await pumpTracker(tester, goalKg: start - 10, nextKg: start - 1);
      expect(changeColor(tester), AppColors.positive);
    });

    testWidgets('away from the goal, or with no goal, the change is neutral',
        (tester) async {
      final probe = AppState();
      await tester.pump();
      final start = probe.latestWeight;
      await pumpTracker(tester, goalKg: start - 10, nextKg: start + 1);
      expect(changeColor(tester), AppColors.textSecondary);
      expect(find.byIcon(AppIcons.arrowUp), findsWidgets);

      await pumpTracker(tester, nextKg: start - 1);
      expect(changeColor(tester), AppColors.textSecondary,
          reason: 'with no goal a loss is not judged good or bad');
      expect(crimsonOutside(tester, find.byType(PrimaryButton)), isEmpty);
    });
  });

  group('fight setup', () {
    testWidgets('Save is pinned, Remove is a quiet link, the date is a field',
        (tester) async {
      phone(tester);
      final repo = await makeRepo(signedIn: true);
      final state = AppState();
      final fights = FightCamp.tryCreate(
        fightDate: addDays(state.now, 30),
        weightLimitKg: 77.1,
        category: CompetitionCategory.grappling,
        campWeeks: 6,
      )!;
      final fightRepo = InMemoryFightCampRepository();
      await fightRepo.saveFight(repo.currentUser!.id, fights);
      // The saved fight is read from storage first, as it is by the time the
      // athlete opens the screen from the countdown card.
      await tester.pumpWidget(wrapApp(const SizedBox.shrink(),
          repo: repo, state: state, fightCampRepo: fightRepo));
      tester
          .element(find.byType(SizedBox))
          .read<FightCampController>(); // providers are lazy
      await tester.pumpAndSettle();
      await tester.pumpWidget(wrapApp(const FightSetupScreen(),
          repo: repo, state: state, fightCampRepo: fightRepo));
      await tester.pumpAndSettle();

      final save = find.byKey(const ValueKey('fight-save'));
      expect(tester.getBottomLeft(save).dy, greaterThan(844 * 2 / 3));
      // The date is a real field (read-only, opens the picker), prefilled.
      final date = find.byKey(const ValueKey('fight-date'));
      expect(date, findsOneWidget);
      expect(
          tester
              .widget<TextField>(
                  find.descendant(of: date, matching: find.byType(TextField)))
              .controller!
              .text,
          isNotEmpty);

      final remove = find.byKey(const ValueKey('fight-remove'));
      await tester.scrollUntilVisible(remove, 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.byType(PrimaryButton), findsOneWidget,
          reason: 'one primary action on the screen');
      expect(
          tester
              .widget<Text>(
                  find.descendant(of: remove, matching: find.byType(Text)))
              .style
              ?.color,
          AppColors.textSecondary);
      expect(crimsonOutside(tester, find.byType(PrimaryButton)), isEmpty);
    });
  });
}
