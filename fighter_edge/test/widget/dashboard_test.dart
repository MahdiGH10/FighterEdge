import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_status.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/features/weekly_review/domain/weekly_review.dart';
import 'package:fighter_edge/screens/dashboard_screen.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/widgets/glass_surface.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/theme/app_icons.dart';

import '../helpers/test_harness.dart';

void main() {
  final wednesday = DateTime(2026, 9, 23, 20);
  testWidgets('shows the fighter, the day and this week', (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState(clock: () => wednesday);
    await tester.pumpWidget(wrapApp(
      DashboardScreen(onNavigate: (_) {}),
      repo: repo,
      state: state,
    ));
    await tester.pump();

    expect(find.text('Ayoub'), findsOneWidget);
    expect(find.text('Wed, Sep 23'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('THIS WEEK'), 300);
    expect(find.text('THIS WEEK'), findsOneWidget);
  });

  testWidgets('Home keeps one daily decision: no shortcuts, stats or history',
      (tester) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final state = AppState(clock: () => wednesday);
    await tester.pumpWidget(wrapApp(
      DashboardScreen(onNavigate: (_) {}),
      repo: repo,
      state: state,
    ));
    await tester.pumpAndSettle();

    // The shortcut row, the stats card and recent activity are gone; each
    // destination is still reachable from its own tab.
    expect(find.text('Add weigh-in'), findsNothing);
    expect(find.text('Round timer'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Fuel'), findsNothing);
    expect(find.text('Weight'), findsNothing);
    expect(find.text('Sessions'), findsNothing);
    expect(find.text('Streak'), findsNothing);
    expect(find.text('Recent activity'), findsNothing);
    expect(find.text('See all'), findsNothing);
    expect(find.text('THIS WEEK'), findsOneWidget);
  });

  testWidgets(
      'Today action is pinned below the list and is the only crimson '
      'control', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final data = InMemoryDataRepository();
    final userId = repo.currentUser!.id;
    final state = AppState(dataRepository: data, clock: () => wednesday)
      ..setUser(userId);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: userId)
      ..startFresh(
          weeklyTrainingDays: 3,
          goal: 'Build fight-camp structure',
          level: 'Beginner');
    await tester.pumpWidget(wrapApp(DashboardScreen(onNavigate: (_) {}),
        repo: repo, state: state, planController: plan));
    await tester.pumpAndSettle();

    final action = find.byKey(const ValueKey('home-today-action'));
    expect(action, findsOneWidget);
    // Pinned: it stays on screen however far the list is scrolled, and the
    // Today card itself has no button of its own.
    final bottom = tester.getBottomLeft(action).dy;
    expect(bottom, lessThanOrEqualTo(844));
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(action).dy, bottom);
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(GlassCard), matching: find.byType(PrimaryButton)),
        findsNothing);
    expect(find.text('Log session'), findsOneWidget);
  });

  testWidgets('with a fuel target the Today card says what is left and why',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final edgeFuelRepo = InMemoryEdgeFuelRepository();
    await edgeFuelRepo.saveTarget(
        repo.currentUser!.id,
        NutritionTarget(
          status: NutritionTargetStatus.success,
          policyVersion: 1,
          calculatedAt: DateTime(2026, 1, 1),
          targetCalories: 2400,
          proteinGrams: 180,
          carbGrams: 280,
          fatGrams: 70,
        ));
    await edgeFuelRepo.saveProfileDraft(
        repo.currentUser!.id,
        const NutritionSetupDraft(
            confirmed: true,
            screeningStatus: NutritionScreeningStatus.completed));
    await tester.pumpWidget(wrapApp(DashboardScreen(onNavigate: (_) {}),
        repo: repo,
        state: AppState(clock: () => wednesday),
        edgeFuelRepo: edgeFuelRepo));
    await tester.pumpAndSettle();

    expect(find.textContaining('kcal left today'), findsWidgets);
    expect(find.text('Why this target matters'), findsNothing);
    await tester.tap(find.byTooltip('Why this target matters'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Calories support'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('one hero starts the exact session planned for today',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final data = InMemoryDataRepository();
    final userId = repo.currentUser!.id;
    final state = AppState(dataRepository: data, clock: () => wednesday)
      ..setUser(userId);
    // Three days a week is Mon, Wed, Fri: Wednesday has a session.
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: userId)
      ..startFresh(
          weeklyTrainingDays: 3,
          goal: 'Build fight-camp structure',
          level: 'Beginner');
    await tester.pumpWidget(wrapApp(DashboardScreen(onNavigate: (_) {}),
        repo: repo, state: state, planController: plan));
    await tester.pumpAndSettle();
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.text('Skill session'), findsOneWidget);
    expect(find.text('45 min'), findsOneWidget);
    // No fuel target yet: the one quiet line in the card asks for it, and
    // there is no target to explain.
    expect(find.textContaining('Set up EdgeFuel'), findsOneWidget);
    expect(find.byTooltip('Why this target matters'), findsNothing);
    // Logging is the main action. It opens the RPE sheet, never the timer,
    // and nothing is logged until the athlete saves.
    await tester.tap(find.text('Log session'));
    await tester.pumpAndSettle();
    expect(find.byType(RoundTimerScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('How hard was it?'), findsOneWidget);
    expect(plan.todaySession, isNotNull);
    // Nothing is chosen for the athlete: Save waits for an effort.
    expect(
        tester
            .widget<PrimaryButton>(
                find.byKey(const ValueKey('session-finish-save')))
            .onPressed,
        isNull);
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('session-finish-effort')),
        matching: find.text('7')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Session logged'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-finish-done')));
    await tester.pumpAndSettle();
    expect(plan.todaySession, isNull);
    expect(plan.todayRow!.status, SessionStatus.completed);
    expect(state.trainingLog.single.rpe, 7);
    expect(state.trainingLog.single.planSlotId, plan.todayRow!.session.id);
    expect(find.text('Skill session done'), findsOneWidget);
    expect(find.text('Log session'), findsNothing);
  });

  testWidgets('read-only Home never opens the session log sheet',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final data = InMemoryDataRepository();
    final userId = repo.currentUser!.id;
    final state = AppState(dataRepository: data, clock: () => wednesday)
      ..setUser(userId);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: userId)
      ..startFresh(
          weeklyTrainingDays: 3,
          goal: 'Build fight-camp structure',
          level: 'Beginner');
    state.accessSource = () => const AccessState.readOnly();
    var blocked = false;
    state.onWriteBlocked = () => blocked = true;
    await tester.pumpWidget(wrapApp(DashboardScreen(onNavigate: (_) {}),
        repo: repo, state: state, planController: plan));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log session'));
    await tester.pumpAndSettle();
    expect(blocked, isTrue);
    expect(find.text('How hard was it?'), findsNothing);
    expect(state.trainingLog, isEmpty);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('dashboard labels fit at 320px and text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(DashboardScreen(onNavigate: (_) {}),
          repo: repo,
          state: AppState(
              dataRepository: InMemoryDataRepository(),
              clock: () => wednesday)));
      await tester.pumpAndSettle();
      final action = find.byKey(const ValueKey('home-today-action'));
      expect(action, findsOneWidget);
      // The pinned action stays on screen and its label is never cut.
      expect(tester.getBottomLeft(action).dy, lessThanOrEqualTo(568));
      final label = tester.widget<Text>(
          find.descendant(of: action, matching: find.byType(Text)));
      expect(label.maxLines, isNull);
      expect(label.overflow, isNot(TextOverflow.ellipsis));
      await tester.scrollUntilVisible(find.text('THIS WEEK'), 150);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unverified users can request another verification email',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = VerificationLocalAuthRepository();
    await repo.init();
    await repo.signUpWithEmail(
      email: testEmail,
      password: testPassword,
      displayName: testName,
    );

    await tester.pumpWidget(wrapApp(
      DashboardScreen(onNavigate: (_) {}),
      repo: repo,
      state: AppState(clock: () => wednesday),
    ));
    await tester.pump();

    expect(find.byIcon(AppIcons.warning), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Verify your email'), 300);
    await tester.ensureVisible(find.text('Verify your email'));
    await tester.pump();
    expect(find.text('Verify your email'), findsOneWidget);

    // Resend moved off the banner and onto the screen that can actually
    // resolve this: a bare "Resend" told the user nothing about whether the
    // address was ever confirmed.
    await tester.tap(find.text('Verify your email'));
    // Not pumpAndSettle: the verify screen polls on a periodic timer and so
    // never reaches a settled state by design.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Resend email'), findsOneWidget);
    await tester.tap(find.text('Resend email'));
    await tester.pump();

    expect(repo.verificationSent, isTrue);
    expect(find.text('Verification email sent.'), findsWidgets);

    // The verify screen polls on a timer; tear it down before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('weekly target card', () {
    Future<(PlanController, AppState)> pumpHome(
      WidgetTester tester,
      DateTime now, {
      int days = 3,
      ValueChanged<int>? onNavigate,
    }) async {
      tester.view.physicalSize = const Size(430, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = await makeRepo(signedIn: true);
      final data = InMemoryDataRepository();
      final userId = repo.currentUser!.id;
      final state = AppState(dataRepository: data, clock: () => now)
        ..setUser(userId);
      // Three days a week is Mon, Wed, Fri.
      final plan = PlanController(log: state, repository: data)
        ..configure(userId: userId)
        ..startFresh(
            weeklyTrainingDays: days,
            goal: 'Build fight-camp structure',
            level: 'Beginner');
      await tester.pumpWidget(wrapApp(
          DashboardScreen(onNavigate: onNavigate ?? (_) {}),
          repo: repo,
          state: state,
          planController: plan));
      await tester.pumpAndSettle();
      return (plan, state);
    }

    final monday = DateTime(2026, 10, 19, 9);

    testWidgets('says how many sessions are done and what is next',
        (tester) async {
      await pumpHome(tester, monday);
      await tester.scrollUntilVisible(find.text('THIS WEEK'), 300);
      expect(find.text('0 of 3 done'), findsOneWidget);
      expect(find.text('Next: Wed Conditioning session'), findsOneWidget);
    });

    testWidgets('moves when a session is done', (tester) async {
      final (plan, _) = await pumpHome(tester, monday);
      plan.complete(plan.todaySession!.session, title: 'Skill session');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('THIS WEEK'), 300);
      expect(find.text('1 of 3 done'), findsOneWidget);
    });

    testWidgets('tapping it opens the week to act on', (tester) async {
      var navigatedTo = -1;
      await pumpHome(tester, monday, onNavigate: (i) => navigatedTo = i);
      await tester.scrollUntilVisible(find.text('THIS WEEK'), 300);
      await tester.tap(find.text('0 of 3 done'));
      await tester.pump();
      expect(navigatedTo, 1);
    });

    testWidgets('on a rest day the pinned action opens camp', (tester) async {
      var navigatedTo = -1;
      await pumpHome(tester, DateTime(2026, 10, 20, 9),
          onNavigate: (i) => navigatedTo = i);
      expect(find.text('Rest day'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-today-action')));
      await tester.pump();
      expect(find.text('Open camp'), findsOneWidget);
      expect(navigatedTo, 1);
    });

    testWidgets('a week with no sessions is a rest week, never a miss',
        (tester) async {
      // The plan starts on a Sunday, so the week it is in has nothing planned.
      await pumpHome(tester, DateTime(2026, 10, 25, 9));
      await tester.scrollUntilVisible(find.text('THIS WEEK'), 300);
      expect(find.text('Rest week'), findsOneWidget);
      expect(find.textContaining('missed'), findsNothing);
      expect(find.textContaining('Not done'), findsNothing);
    });

    testWidgets('no freeze banner and no daily streak any more',
        (tester) async {
      await pumpHome(tester, DateTime(2026, 10, 23, 20));
      expect(find.text('Streak at risk'), findsNothing);
      expect(find.text('Freeze'), findsNothing);
    });

    testWidgets('offers the weekly review on Sunday until it is answered',
        (tester) async {
      final (plan, _) =
          await pumpHome(tester, DateTime(2026, 10, 25, 20), days: 6);
      await tester.scrollUntilVisible(find.text('Weekly review'), 300);
      expect(find.text('Weekly review'), findsOneWidget);

      plan.recordReview(DateTime(2026, 10, 19), ReviewDecision.kept);
      await tester.pumpAndSettle();
      expect(find.text('Weekly review'), findsNothing);
    });

    testWidgets('offers no review in the middle of the week', (tester) async {
      await pumpHome(tester, DateTime(2026, 10, 22, 20));
      expect(find.text('Weekly review'), findsNothing);
    });
  });
}

class VerificationLocalAuthRepository extends LocalAuthRepository {
  bool verificationSent = false;

  @override
  bool get supportsEmailVerification => true;

  @override
  Future<void> sendEmailVerification() async {
    verificationSent = true;
  }
}
