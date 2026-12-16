import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_labels.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/screens/home_shell.dart';
import 'package:fighter_edge/state/first_run_controller.dart';

import '../helpers/test_harness.dart';

/// The one-time "Day 1" welcome after the trial starts: Home opens it once,
/// with today's (or the next) session, and never again for the account.
void main() {
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1400, 3400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> markDayOne(String uid, {bool pending = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fe_first_run.$uid.active', true);
    if (pending) await prefs.setBool('fe_first_run.$uid.dayOnePending', true);
  }

  final sheet = find.byKey(const ValueKey('day-one-sheet'));

  /// Home for a Pro account on a 3-days-a-week plan (Mon, Wed, Fri). [day]
  /// is "today": Wednesday has a session, Tuesday is a rest day.
  Future<(PlanController, LocalAuthRepository)> pumpHome(
    WidgetTester tester, {
    required DateTime day,
    bool pending = true,
    ConsentController? consent,
  }) async {
    useTallScreen(tester);
    final repo =
        await makeRepo(signedIn: true, onboarded: true, plan: Plan.pro);
    final userId = repo.currentUser!.id;
    await markDayOne(userId, pending: pending);
    final data = InMemoryDataRepository();
    final state = AppState(dataRepository: data, clock: () => day)
      ..setUser(userId);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: userId)
      ..startFresh(
          weeklyTrainingDays: 3,
          goal: 'Build fight-camp structure',
          level: 'Beginner');
    await tester.pumpWidget(wrapApp(const HomeShell(),
        repo: repo, state: state, planController: plan, consent: consent));
    await tester.pumpAndSettle();
    return (plan, repo);
  }

  String sessionLine(PlanController plan) {
    final row = plan.todayRow ?? plan.nextSession;
    expect(row, isNotNull);
    final l = lookupL(const Locale('en'));
    return l.dayOneSessionLine(
      DateFormat.E('en').format(row!.date),
      PlanLabels.title(l, row.session),
    );
  }

  testWidgets('shows once with today\'s session and the unlocked list',
      (tester) async {
    final (plan, repo) = await pumpHome(tester, day: DateTime(2026, 12, 16, 9));
    final userId = repo.currentUser!.id;

    expect(sheet, findsOneWidget);
    expect(find.text('Day 1 of your camp'), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('TODAY')),
        findsOneWidget);
    expect(plan.todayRow, isNotNull);
    expect(
      find.descendant(
          of: find.byKey(const ValueKey('day-one-session')),
          matching: find.text(sessionLine(plan))),
      findsOneWidget,
    );
    expect(find.text('NOW UNLOCKED'), findsOneWidget);
    expect(find.text('Corner cues on every rest in the round timer'),
        findsOneWidget);
    expect(
        find.text(
            'Striking, wrestling, BJJ and clinch drills, each with how to train it'),
        findsOneWidget);

    // Closing it spends it: the flag is gone, now and after a restart.
    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    final shell = tester.element(find.byType(HomeShell));
    expect(shell.read<FirstRunController>().dayOnePending, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('fe_first_run.$userId.dayOnePending'), isFalse);
  });

  testWidgets('on a rest day it names the next session', (tester) async {
    final (plan, _) = await pumpHome(tester, day: DateTime(2026, 12, 15, 9));
    expect(sheet, findsOneWidget);
    expect(plan.todayRow, isNull);
    expect(find.descendant(of: sheet, matching: find.text('UP NEXT')),
        findsOneWidget);
    expect(
      find.descendant(
          of: find.byKey(const ValueKey('day-one-session')),
          matching: find.text(sessionLine(plan))),
      findsOneWidget,
    );
  });

  testWidgets('does not show for accounts that did not start a trial here',
      (tester) async {
    await pumpHome(tester, day: DateTime(2026, 12, 16, 9), pending: false);
    expect(sheet, findsNothing);
  });

  testWidgets('does not come back when Home is built again', (tester) async {
    final (_, repo) = await pumpHome(tester, day: DateTime(2026, 12, 16, 9));
    expect(sheet, findsOneWidget);
    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    // The app reopens for the same account: the saved flag is spent.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(wrapApp(const HomeShell(), repo: repo));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    expect(sheet, findsNothing);
  });

  testWidgets('comes before the analytics question, which follows it',
      (tester) async {
    final consent = ConsentController();
    await consent.load();
    await pumpHome(tester, day: DateTime(2026, 12, 16, 9), consent: consent);
    expect(sheet, findsOneWidget);
    expect(find.byKey(const ValueKey('consent-sheet')), findsNothing);

    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.byKey(const ValueKey('consent-sheet')), findsOneWidget);
  });

  test('German names the timer cues as coaching hints, not "Ecken"', () {
    final de = lookupL(const Locale('de'));
    expect(de.dayOneUnlockSession,
        'Coaching-Hinweise in jeder Pause des Rundentimers');
    expect(lookupL(const Locale('en')).dayOneUnlockSession,
        'Corner cues on every rest in the round timer');
  });
}
