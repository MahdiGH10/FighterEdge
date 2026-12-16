import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/features/training_plan/domain/models/discipline.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/training/reaction/coach_voice_choice.dart';
import 'package:fighter_edge/training/reaction/selectable_coach_voice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_harness.dart';

/// A voice that is "heard": records every line, and what was cut off.
class _RecordingVoice implements CoachVoice {
  final lines = <String>[];
  var stops = 0;
  var prepared = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<void> prepare() async => prepared++;

  @override
  Future<void> say(String line) async => lines.add(line);

  @override
  Future<void> stop() async => stops++;
}

void main() {
  PlannedSession session({
    Discipline? discipline = Discipline.boxing,
    Intensity intensity = Intensity.moderate,
    List<PlannedBlock>? blocks,
  }) =>
      PlannedSession(
        id: '2026-10-23.skill',
        date: DateTime(2026, 10, 23),
        kind: SessionKind.skill,
        discipline: discipline,
        intensity: intensity,
        titleKey: 'tplGenericSkill',
        estimatedMinutes: 20,
        blocks: blocks ??
            const [
              PlannedBlock(kind: BlockKind.warmUp, minutes: 1),
              PlannedBlock(
                kind: BlockKind.drillRounds,
                rounds: 2,
                workSec: 60,
                restSec: 30,
                drillIds: ['jab', 'one_two'],
              ),
              PlannedBlock(
                kind: BlockKind.strength,
                rounds: 2,
                workSec: 40,
                restSec: 20,
                cueKeys: ['cueStrengthSquat'],
              ),
            ],
      );

  const switchKey = ValueKey('session-call-strikes');
  const jabCalls = {'Jab!', 'Step in!', 'Step back!'};

  Future<AppState> open(
    WidgetTester tester,
    PlannedSession planned, {
    CoachVoice? voice,
    SelectableCoachVoice? selectable,
    bool on = false,
  }) async {
    SharedPreferences.setMockInitialValues(
        {if (on) 'settings.calledStrikes': true});
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true, plan: Plan.pro);
    SharedPreferences.setMockInitialValues(
        {if (on) 'settings.calledStrikes': true});
    final state = AppState();
    await tester.pumpWidget(wrapApp(
      selectable == null
          ? SessionPlayerScreen(session: planned)
          : Provider<SelectableCoachVoice>.value(
              value: selectable,
              child: SessionPlayerScreen(session: planned),
            ),
      repo: repo,
      state: state,
      coachVoice: selectable ?? voice,
    ));
    await tester.pump();
    await tester.pump();
    return state;
  }

  Future<void> skip(WidgetTester tester) async {
    await tester.tap(find.text('Skip'));
    await tester.pump();
  }

  Future<void> leave(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  group('the switch', () {
    testWidgets('shows on a drill round and the rest before it, off at first',
        (tester) async {
      final voice = _RecordingVoice();
      final state = await open(tester, session(), voice: voice);
      // Warm-up: not eligible.
      expect(find.byKey(switchKey), findsNothing);

      await skip(tester);
      expect(find.text('Drill round 1 of 2'), findsOneWidget);
      expect(find.byKey(switchKey), findsOneWidget);
      expect(find.text('Call strikes'), findsOneWidget);
      expect(find.textContaining('calls moves out loud'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(state.calledStrikes, isFalse);

      await skip(tester);
      expect(find.text('Rest'), findsOneWidget);
      expect(find.byKey(switchKey), findsOneWidget);
      await leave(tester);
    });

    testWidgets('is not on a warm-up, a circuit, or a cool-down',
        (tester) async {
      await open(tester, session(), voice: _RecordingVoice());
      expect(find.byKey(switchKey), findsNothing);
      for (var i = 0; i < 4; i++) {
        await skip(tester);
      }
      // Warm-up, round, rest, round, rest: now the first strength round.
      expect(find.text('Strength 1 of 2'), findsOneWidget);
      expect(find.byKey(switchKey), findsNothing);
      await leave(tester);
    });

    testWidgets('is not on a grappling or clinch drill round', (tester) async {
      Future<void> check(Discipline discipline, List<String> drills,
          {required bool shown}) async {
        await open(
          tester,
          session(discipline: discipline, blocks: [
            PlannedBlock(
              kind: BlockKind.drillRounds,
              rounds: 2,
              workSec: 60,
              restSec: 30,
              drillIds: drills,
            ),
          ]),
          voice: _RecordingVoice(),
        );
        expect(find.byKey(switchKey), shown ? findsOneWidget : findsNothing);
        await leave(tester);
      }

      await check(Discipline.bjj, ['shrimp', 'mount_escape'], shown: false);
      await check(Discipline.muayThai, ['plum_knees', 'teep'], shown: false);
      await check(Discipline.wrestling, ['pummeling', 'sprawl'], shown: false);
      await check(Discipline.wrestling, ['double_leg', 'sprawl'], shown: true);
      await check(Discipline.mma, ['stance_level_change', 'shrimp'],
          shown: true);
    });

    testWidgets('shows on conditioning rounds, not on the timed finisher',
        (tester) async {
      await open(
        tester,
        session(
          discipline: null,
          intensity: Intensity.hard,
          blocks: const [
            PlannedBlock(
              kind: BlockKind.conditioning,
              rounds: 2,
              workSec: 120,
              restSec: 60,
              cueKeys: ['cueStrengthSquat'],
            ),
            PlannedBlock(kind: BlockKind.conditioning, minutes: 5),
          ],
        ),
        voice: _RecordingVoice(),
      );
      expect(find.byKey(switchKey), findsOneWidget);
      await skip(tester);
      await skip(tester);
      await skip(tester);
      expect(find.text('Conditioning'), findsWidgets);
      expect(find.byKey(switchKey), findsNothing);
      await leave(tester);
    });

    testWidgets('is hidden when there is no voice to hear', (tester) async {
      await open(tester, session());
      await skip(tester);
      expect(find.text('Drill round 1 of 2'), findsOneWidget);
      expect(find.byKey(switchKey), findsNothing);
      await leave(tester);
    });

    testWidgets('turning it on is remembered and warms the voice up',
        (tester) async {
      final voice = _RecordingVoice();
      final state = await open(tester, session(), voice: voice);
      await skip(tester);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(state.calledStrikes, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(voice.prepared, greaterThan(0));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('settings.calledStrikes'), isTrue);

      // The next time the app opens it is still on.
      final again = AppState();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(again.calledStrikes, isTrue);
      await leave(tester);
    });
  });

  group('the calls', () {
    testWidgets('none while the switch is off', (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice);
      await skip(tester);
      await tester.pump(const Duration(seconds: 50));
      expect(voice.lines.where(jabCalls.contains), isEmpty);
      await leave(tester);
    });

    testWidgets('on: the round calls its drill, not the first 3 s',
        (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      voice.lines.clear();

      await tester.pump(const Duration(milliseconds: 2900));
      expect(voice.lines, isEmpty);
      await tester.pump(const Duration(seconds: 50));
      expect(voice.lines, isNotEmpty);
      expect(voice.lines.toSet().difference(jabCalls), isEmpty);
      await leave(tester);
    });

    testWidgets('the next round calls its own drill', (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      await skip(tester);
      await skip(tester);
      expect(find.text('Drill round 2 of 2'), findsOneWidget);
      voice.lines.clear();
      await tester.pump(const Duration(seconds: 50));
      expect(voice.lines, isNotEmpty);
      // The 1-2: no step calls from the jab drill.
      expect(
        voice.lines
            .toSet()
            .difference({'Jab!', 'Cross!', 'Slip left!', 'Slip right!'}),
        isEmpty,
      );
      await leave(tester);
    });

    testWidgets('pause stops the calls, resume brings them back',
        (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      await tester.pump(const Duration(seconds: 10));
      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(voice.stops, 0, reason: 'nothing was being said to cut off');
      voice.lines.clear();

      await tester.pump(const Duration(seconds: 60));
      expect(voice.lines, isEmpty);

      await tester.tap(find.text('Resume'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 40));
      expect(voice.lines, isNotEmpty);
      await leave(tester);
    });

    testWidgets('turning the switch off stops further calls', (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      await tester.pump(const Duration(seconds: 10));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      voice.lines.clear();
      await tester.pump(const Duration(seconds: 40));
      expect(voice.lines, isEmpty);
      await leave(tester);
    });

    testWidgets('nothing is called in a rest, and none after the stage ended',
        (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      await skip(tester);
      expect(find.text('Rest'), findsOneWidget);
      voice.lines.clear();
      await tester.pump(const Duration(seconds: 20));
      expect(voice.lines.where((l) => l.endsWith('!')), isEmpty);
      await leave(tester);
    });

    testWidgets('leaving the screen cuts off the calls', (tester) async {
      final voice = _RecordingVoice();
      await open(tester, session(), voice: voice, on: true);
      await skip(tester);
      await tester.pump(const Duration(seconds: 20));
      await leave(tester);
      voice.lines.clear();
      await tester.pump(const Duration(seconds: 60));
      expect(voice.lines, isEmpty);
    });
  });

  group('a recorded voice at stage changes', () {
    SelectableCoachVoice recorded(_RecordingVoice voice) =>
        SelectableCoachVoice(phone: voice, clips: (_) => voice);

    testWidgets('says get ready, time and rest with the clips', (tester) async {
      final voice = _RecordingVoice();
      final selectable = recorded(voice);
      expect(selectable.choice.usesClips, isTrue);
      await open(tester, session(), selectable: selectable);
      // The warm-up is 60 s: get ready comes with 3 s left, not before.
      await tester.pump(const Duration(seconds: 56));
      expect(voice.lines, isNot(contains(CoachLines.getReady)));
      await tester.pump(const Duration(seconds: 2));
      expect(voice.lines, [CoachLines.getReady]);

      // The round begins in silence: get ready already said it.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Drill round 1 of 2'), findsOneWidget);
      expect(voice.lines, [CoachLines.getReady]);

      // The end of the round: time, then rest.
      await skip(tester);
      expect(voice.lines, [
        CoachLines.getReady,
        CoachLines.time,
        CoachLines.rest,
      ]);
      await leave(tester);
    });

    testWidgets('a phone voice keeps the session\'s own lines', (tester) async {
      final voice = _RecordingVoice();
      final selectable =
          SelectableCoachVoice(phone: voice, clips: (_) => voice);
      await selectable.select(CoachVoiceChoice.phone);
      await open(tester, session(), selectable: selectable);
      await tester.pump(const Duration(seconds: 58));
      expect(voice.lines, isNot(contains(CoachLines.getReady)));
      await skip(tester);
      await skip(tester);
      expect(voice.lines, contains('Rest'));
      expect(voice.lines, isNot(contains(CoachLines.time)));
      await leave(tester);
    });

    testWidgets('calls and stage clips never talk over each other',
        (tester) async {
      final voice = _RecordingVoice();
      final selectable = recorded(voice);
      await open(tester, session(), selectable: selectable, on: true);
      await skip(tester);
      await tester.pump(const Duration(seconds: 70));
      // Whatever was called, the stage is over and time was said once the
      // round ended (the calls stop 2 s before it).
      final lines = voice.lines;
      final time = lines.indexOf(CoachLines.time);
      expect(time, isNonNegative);
      expect(lines.sublist(time + 1).where(jabCalls.contains), isEmpty);
      await leave(tester);
    });
  });
}
