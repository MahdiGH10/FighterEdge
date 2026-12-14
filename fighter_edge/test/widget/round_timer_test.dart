import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/widgets/primary_button.dart';

import '../helpers/test_harness.dart';

/// A voice that is "heard": records every call instead of speaking.
class _RecordingVoice implements CoachVoice {
  final lines = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> say(String line) async => lines.add(line);

  @override
  Future<void> stop() async {}
}

void main() {
  late DateTime now;
  late _RecordingVoice voice;

  Clock manualClock() => Clock(() => now);
  void advance(Duration d) => now = now.add(d);

  setUp(() {
    now = DateTime(2026, 9, 24, 18);
    voice = _RecordingVoice();
  });

  Future<AppState> pumpTimer(WidgetTester tester,
      {bool withSession = false}) async {
    final repo = await makeRepo(signedIn: true);
    // A Thursday; six days a week includes it.
    final state = AppState(clock: () => DateTime(2026, 9, 24, 18));
    final plan = PlanController(log: state)
      ..startFresh(
          weeklyTrainingDays: 6, goal: 'Gain muscle', level: 'Intermediate');
    await tester.pumpWidget(wrapApp(
      RoundTimerScreen(
        clock: manualClock(),
        session: withSession ? plan.todaySession!.session : null,
      ),
      repo: repo,
      state: state,
      planController: plan,
      coachVoice: voice,
    ));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('shows the true position after the phone was locked (P-1)',
      (tester) async {
    await pumpTimer(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();

    // Locked for 13:20 with no frames at all, then unlocked.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    advance(const Duration(minutes: 13, seconds: 20));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('03:40'), findsOneWidget);
    expect(find.text('WORK'), findsOneWidget);
  });

  testWidgets('calls the round, the ten-second warning and the rest',
      (tester) async {
    await pumpTimer(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(voice.lines, ['Round 1']);

    advance(const Duration(minutes: 4, seconds: 50));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(voice.lines.last, 'Ten seconds');

    advance(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(voice.lines.last, 'Rest');
    expect(find.text('REST'), findsOneWidget);
    expect(find.text('01:00'), findsWidgets);

    advance(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(voice.lines.last, 'Round 2');
    expect(find.text('2 / 5'), findsOneWidget);
    expect(voice.lines.where((l) => l == 'Ten seconds'), hasLength(1));
  });

  testWidgets('pausing freezes the clock however long it waits',
      (tester) async {
    await pumpTimer(tester);
    await tester.tap(find.text('Start'));
    advance(const Duration(seconds: 30));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.tap(find.text('Pause'));
    await tester.pump();

    advance(const Duration(minutes: 20));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:30'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('a finished standalone timer shows an inline done card',
      (tester) async {
    final state = await pumpTimer(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();

    advance(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();

    expect(find.text('DONE'), findsOneWidget);
    expect(voice.lines.last, 'Time');
    // Rounds done x round length, one primary, restart as a quiet action.
    expect(find.byKey(const ValueKey('timer-done-card')), findsOneWidget);
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('5 rounds × 05:00'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Done'), findsOneWidget);
    expect(find.byKey(const ValueKey('timer-restart')), findsOneWidget);
    expect(find.text('How hard was it?'), findsNothing);
    expect(state.trainingLog, isEmpty);

    await tester.tap(find.byKey(const ValueKey('timer-restart')));
    await tester.pump();
    expect(find.byKey(const ValueKey('timer-done-card')), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('a planned session opens the finish sheet and never auto-logs',
      (tester) async {
    final state = await pumpTimer(tester, withSession: true);
    await tester.tap(find.text('Start'));
    await tester.pump();

    advance(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.text('DONE'), findsOneWidget);
    expect(voice.lines.last, 'Time');
    // The sheet asks; nothing was saved on its own, and no effort is chosen.
    expect(find.text('How hard was it?'), findsOneWidget);
    expect(state.trainingLog, isEmpty);
    expect(
        tester
            .widget<PrimaryButton>(
                find.byKey(const ValueKey('session-finish-save')))
            .onPressed,
        isNull);

    await tester.tap(find.text('8'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    final entry = state.trainingLog.single;
    expect(entry.rpe, 8);
    expect(entry.note, '');
    // The recap says what the timer did.
    expect(find.text('5 rounds · 29 min · Effort 8 of 10'), findsOneWidget);
  });

  testWidgets('closing the finish sheet leaves the session unlogged but open',
      (tester) async {
    final state = await pumpTimer(tester, withSession: true);
    await tester.tap(find.text('Start'));
    await tester.pump();
    advance(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(state.trainingLog, isEmpty);
    // The same sheet is one tap away on the finished timer.
    expect(find.widgetWithText(PrimaryButton, 'Log session'), findsOneWidget);
    await tester.tap(find.text('Log session'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('How hard was it?'), findsOneWidget);
  });

  testWidgets('Start is one full-width primary and Reset is a labelled icon',
      (tester) async {
    await pumpTimer(tester);
    final start = find.widgetWithText(PrimaryButton, 'Start');
    expect(start, findsOneWidget);
    final screen = tester.getSize(find.byType(RoundTimerScreen)).width;
    // Everything but the 48 pt icon and the gutters.
    expect(tester.getSize(start).width, greaterThan(screen - 48 - 4 * 16));
    // A button, not a block that fills the pinned area.
    expect(tester.getSize(start).height, lessThan(64));

    expect(find.byTooltip('Reset'), findsOneWidget);
    expect(find.bySemanticsLabel('Reset the timer'), findsOneWidget);
    final reset = find.byKey(const ValueKey('timer-reset'));
    expect(tester.getSize(reset), const Size.square(48));
    expect(find.text('Reset'), findsNothing);

    await tester.tap(find.text('Start'));
    advance(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.tap(reset);
    await tester.pump();
    expect(find.text('05:00'), findsWidgets);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('switching style resets to the new format', (tester) async {
    await pumpTimer(tester);
    await tester.tap(find.text('Start'));
    advance(const Duration(minutes: 2));
    await tester.pump(const Duration(milliseconds: 1100));

    await tester.tap(find.text('BJJ'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsOneWidget);
    expect(find.text('05:00'), findsWidgets);
    expect(find.text('Start'), findsOneWidget);
  });
}
