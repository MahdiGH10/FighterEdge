import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/training_plan/domain/models/discipline.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_harness.dart';

void main() {
  final session = PlannedSession(
    id: '2026-10-23.skill',
    date: DateTime(2026, 10, 23),
    kind: SessionKind.skill,
    intensity: Intensity.moderate,
    titleKey: 'skill',
    estimatedMinutes: 45,
    blocks: const [PlannedBlock(kind: BlockKind.main, minutes: 45)],
  );

  testWidgets('neutral session player fits a small phone at 200% text',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: session), repo: repo));
    await tester.pump();

    expect(find.text('Session'), findsWidgets);
    expect(find.text('Pause'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('read-only session cannot save an effort', (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState()..accessSource = () => const AccessState.readOnly();
    var blocked = false;
    state.onWriteBlocked = () => blocked = true;
    await tester.pumpWidget(wrapApp(SessionPlayerScreen(session: session),
        repo: repo, state: state));
    await tester.pump();

    await tester.tap(find.text('Finish').first);
    await tester.pump();
    expect(blocked, isTrue);
    expect(find.text('How hard was it?'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('controls are the app buttons, no stock Material buttons',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: session), repo: repo));
    await tester.pump();

    expect(find.widgetWithText(PrimaryButton, 'Pause'), findsOneWidget);
    expect(find.widgetWithText(GhostButton, 'Skip'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsNothing);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a thin progress bar advances with the stages', (tester) async {
    final staged = PlannedSession(
      id: '2026-10-23.skill',
      date: DateTime(2026, 10, 23),
      kind: SessionKind.skill,
      intensity: Intensity.moderate,
      titleKey: 'skill',
      estimatedMinutes: 40,
      blocks: const [
        PlannedBlock(kind: BlockKind.warmUp, minutes: 10),
        PlannedBlock(kind: BlockKind.main, minutes: 30),
      ],
    );
    final repo = await makeRepo(signedIn: true);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: staged), repo: repo));
    await tester.pump();

    double factor() => tester
        .widget<FractionallySizedBox>(find.descendant(
            of: find.byKey(const ValueKey('session-progress')),
            matching: find.byType(FractionallySizedBox)))
        .widthFactor!;
    expect(find.text('Warm-up'), findsWidgets);
    expect(factor(), closeTo(0, .01));
    // The bar is thin and labelled for screen readers.
    expect(
        tester.getSize(find.byKey(const ValueKey('session-progress'))).height,
        lessThanOrEqualTo(8));
    expect(find.bySemanticsLabel('Session progress'), findsOneWidget);

    // Skipping the 10 minute warm-up is a quarter of the 40 minutes.
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.text('Session'), findsWidgets);
    expect(factor(), closeTo(.25, .01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('finishing opens the finish sheet and saves once confirmed',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState();
    await tester.pumpWidget(wrapApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SessionPlayerScreen(session: session),
            ),
          ),
          child: const Text('Go'),
        ),
      ),
      repo: repo,
      state: state,
    ));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    await tester.tap(find.text('Finish').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('How hard was it?'), findsOneWidget);
    expect(state.trainingLog, isEmpty);

    await tester.tap(find.text('9'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(state.trainingLog.single.rpe, 9);
    expect(find.text('Session logged'), findsOneWidget);

    // After the recap the player closes.
    await tester.tap(find.text('Done').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(SessionPlayerScreen), findsNothing);
  });

  testWidgets('leaving the finish sheet keeps the session open',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState();
    await tester.pumpWidget(wrapApp(SessionPlayerScreen(session: session),
        repo: repo, state: state));
    await tester.pump();

    await tester.tap(find.text('Finish').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.byType(SessionPlayerScreen), findsOneWidget);
    expect(state.trainingLog, isEmpty);
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('guided session', () {
    PlannedSession guided({
      Discipline? discipline = Discipline.boxing,
      List<PlannedBlock>? blocks,
    }) =>
        PlannedSession(
          id: '2026-10-23.skill',
          date: DateTime(2026, 10, 23),
          kind: SessionKind.skill,
          discipline: discipline,
          intensity: Intensity.moderate,
          titleKey: 'tplGenericSkill',
          estimatedMinutes: 20,
          blocks: blocks ??
              const [
                PlannedBlock(
                  kind: BlockKind.drillRounds,
                  rounds: 3,
                  workSec: 180,
                  restSec: 60,
                  drillIds: ['jab', 'one_two', 'lead_hook'],
                ),
              ],
        );

    final jab = DrillCatalog.byId('jab')!;
    final oneTwo = DrillCatalog.byId('one_two')!;

    Future<void> open(
      WidgetTester tester,
      PlannedSession session, {
      Plan plan = Plan.pro,
      CoachVoice? voice,
      bool tall = true,
    }) async {
      // A tall screen, so the whole guide is built (the list is lazy).
      if (tall) {
        tester.view.physicalSize = const Size(400, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final repo = await makeRepo(signedIn: true, plan: plan);
      await tester.pumpWidget(wrapApp(
        SessionPlayerScreen(session: session),
        repo: repo,
        coachVoice: voice,
      ));
      await tester.pump();
    }

    Future<void> skip(WidgetTester tester) async {
      await tester.tap(find.text('Skip'));
      await tester.pump();
    }

    Future<void> leave(WidgetTester tester) =>
        tester.pumpWidget(const SizedBox.shrink());

    testWidgets('a drill round names the drill and its first key points',
        (tester) async {
      await open(tester, guided());

      expect(find.text('Drill round 1 of 3'), findsOneWidget);
      expect(find.text('The Jab'), findsOneWidget);
      for (final point in jab.keyPoints.take(3)) {
        expect(find.text(point), findsOneWidget);
      }
      expect(find.text(jab.keyPoints[3]), findsNothing);
      // Nothing to prepare for, no corner during work.
      expect(find.byKey(const ValueKey('session-next-up')), findsNothing);
      expect(find.text('Your corner'), findsNothing);
      expect(find.text('Coming up'), findsOneWidget);
      expect(find.text('Drill round 2 of 3 · The 1-2'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('tapping the drill opens the drill sheet', (tester) async {
      await open(tester, guided());

      await tester.tap(find.byKey(const ValueKey('session-drill-card')));
      await tester.pumpAndSettle();
      expect(find.text(jab.summary), findsOneWidget);
      expect(find.text(jab.commonMistakes.first), findsOneWidget);

      // Back to the session, still running.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text(jab.summary), findsNothing);
      expect(find.text('Pause'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a rest says what is next and Pro gets the corner',
        (tester) async {
      await open(tester, guided());
      await skip(tester);

      expect(find.text('Rest'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('session-next-up'))).data,
        'Next up: Drill round 2 of 3 · The 1-2',
      );
      // The next drill is shown to get ready for.
      expect(find.text('The 1-2'), findsOneWidget);
      expect(find.text(oneTwo.keyPoints.first), findsOneWidget);
      // Round 2 of 3 is the middle of the session, in the boxing voice.
      expect(find.text('Your corner'), findsOneWidget);
      expect(find.textContaining('Go to the body'), findsOneWidget);
      // The coming round is not listed twice.
      expect(find.text('Drill round 2 of 3 · The 1-2'), findsNothing);
      expect(find.text('Drill round 3 of 3 · Lead Hook'), findsOneWidget);

      await skip(tester);
      expect(find.text('Drill round 2 of 3'), findsOneWidget);
      expect(find.byKey(const ValueKey('session-next-up')), findsNothing);
      expect(find.text('Your corner'), findsNothing);
      await leave(tester);
    });

    testWidgets('the corner follows the discipline', (tester) async {
      await open(tester, guided(discipline: Discipline.bjj));
      await skip(tester);
      expect(find.textContaining('Frames and elbows in'), findsOneWidget);
      await leave(tester);

      await open(tester, guided(discipline: Discipline.wrestling));
      await skip(tester);
      expect(find.textContaining('Mix strikes into level changes'),
          findsOneWidget);
      await leave(tester);
    });

    testWidgets('free sees the quiet teaser in the rest, not the cue',
        (tester) async {
      await open(tester, guided(), plan: Plan.free);
      await skip(tester);

      expect(find.text('Your corner'), findsNothing);
      expect(find.textContaining('Pro puts a corner in your rest'),
          findsOneWidget);
      // What is next is still said.
      expect(find.byKey(const ValueKey('session-next-up')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a timed block shows its cues', (tester) async {
      await open(
        tester,
        guided(blocks: const [
          PlannedBlock(
            kind: BlockKind.warmUp,
            minutes: 10,
            cueKeys: ['cueWarmUpEasy', 'cueWarmUpMobility'],
          ),
          PlannedBlock(
            kind: BlockKind.coolDown,
            minutes: 5,
            cueKeys: ['cueCoolDownWalk'],
          ),
        ]),
      );

      expect(find.text('Warm-up'), findsWidgets);
      expect(find.text('Get warm'), findsOneWidget);
      expect(find.textContaining('Jog, skip or jump rope'), findsOneWidget);
      expect(find.text('Loosen up'), findsOneWidget);
      expect(find.text('Your corner'), findsNothing);

      await skip(tester);
      expect(find.text('Cool-down'), findsWidgets);
      expect(find.text('Come down'), findsOneWidget);
      expect(find.text('Get warm'), findsNothing);
      await leave(tester);
    });

    testWidgets('a circuit shows one exercise a round, cycled, and no corner',
        (tester) async {
      await open(
        tester,
        guided(
          discipline: null,
          blocks: const [
            PlannedBlock(
              kind: BlockKind.strength,
              rounds: 3,
              workSec: 40,
              restSec: 20,
              cueKeys: ['cueStrengthSquat', 'cueStrengthPushUp'],
            ),
          ],
        ),
      );

      expect(find.text('Strength 1 of 3'), findsOneWidget);
      expect(find.text('Goblet squat'), findsOneWidget);
      await skip(tester);
      expect(find.text('Rest'), findsOneWidget);
      expect(find.text('Next up: Strength 2 of 3 · Push-up'), findsOneWidget);
      expect(find.text('Your corner'), findsNothing);
      expect(find.textContaining('Pro puts a corner'), findsNothing);
      await skip(tester);
      await skip(tester);
      await skip(tester);
      expect(find.text('Strength 3 of 3'), findsOneWidget);
      expect(find.text('Goblet squat'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('every stage change is felt and called', (tester) async {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          // Stage changes are the medium impact; button taps are lighter.
          if (call.method == 'HapticFeedback.vibrate' &&
              call.arguments == 'HapticFeedbackType.mediumImpact') {
            haptics.add(call.arguments as String);
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final voice = _RecordingVoice();
      await open(tester, guided(), voice: voice);
      final atStart = haptics.length;

      await skip(tester);
      expect(haptics.length, atStart + 1);
      expect(voice.lines, ['Rest']);
      await skip(tester);
      expect(haptics.length, atStart + 2);
      expect(voice.lines, ['Rest', 'Round 2']);

      // Time passing without a change is quiet.
      await tester.pump(const Duration(seconds: 3));
      expect(haptics.length, atStart + 2);
      await leave(tester);
    });

    testWidgets('it fits 320x640 at 200% text in a drill round and a rest',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, guided(), tall: false);
      expect(tester.takeException(), isNull);
      // The test font is far wider than the real one, so the guide sits
      // lower here than on a phone: it must be reachable by scrolling.
      await tester.scrollUntilVisible(
        find.text('The Jab'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('The Jab'), findsOneWidget);

      await skip(tester);
      expect(tester.takeException(), isNull);
      // Everything is reachable by scrolling.
      await tester.scrollUntilVisible(
        find.textContaining('Go to the body'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Go to the body'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The controls stay put.
      expect(find.text('Pause'), findsOneWidget);
      await leave(tester);
    });
  });
}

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
