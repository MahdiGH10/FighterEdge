import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/screens/reaction_drill_picker.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/widgets/glass_surface.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/observability/telemetry.dart';
import 'package:fighter_edge/screens/reaction_drill_screen.dart';
import 'package:fighter_edge/screens/training_camp_screen.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/training/reaction/coach_voice_choice.dart';
import 'package:fighter_edge/training/reaction/selectable_coach_voice.dart';
import 'package:fighter_edge/training/reaction/reaction_cue_generator.dart';
import 'package:fighter_edge/training/reaction/reaction_drill.dart';

import '../helpers/test_harness.dart';

/// Longer than the call cross-fade, so the previous call has fully left.
const _callSettle = Duration(milliseconds: 400);

/// The picker is a list, so the command chips can sit below the fold.
Future<void> _scrollToMix(WidgetTester tester) async {
  final scrollable = find
      .descendant(
          of: find.byType(ReactionDrillPicker),
          matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(find.textContaining('IN THE MIX'), 200,
      scrollable: scrollable);
  await tester.pumpAndSettle();
}

/// Back to the top, where the stats are.
Future<void> _scrollToTop(WidgetTester tester) async {
  await tester.drag(
      find
          .descendant(
              of: find.byType(ReactionDrillPicker),
              matching: find.byType(Scrollable))
          .first,
      const Offset(0, 3000));
  await tester.pumpAndSettle();
}

/// Opens the setup sheet from the summary line's "Change" link.
Future<void> _openSetup(WidgetTester tester) async {
  await tester.tap(find.text('Change'));
  await tester.pumpAndSettle();
}

/// Closes the setup sheet with its "Done" button.
Future<void> _closeSetup(WidgetTester tester) async {
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Train > Reaction picks a drill and shows what it asks',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(const TrainingCampScreen(), repo: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reaction'));
    await tester.pumpAndSettle();
    expect(find.byType(ReactionDrillPicker), findsOneWidget);
    expect(find.text('THE COACH CALLS IT. YOU REACT.'), findsOneWidget);
    // MMA beginner by default: 3 rounds of a minute, 27 commands.
    expect(find.text('3 × 1:00'), findsOneWidget);
    await _scrollToMix(tester);
    expect(find.text('IN THE MIX · 27'), findsOneWidget);
    await _scrollToTop(tester);

    await _openSetup(tester);
    await tester.tap(find.text('Wrestling'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await _closeSetup(tester);
    expect(find.text('2 × 3:00'), findsOneWidget);
    await _scrollToMix(tester);
    expect(find.text('IN THE MIX · 7'), findsOneWidget);
    expect(find.textContaining('Cartwheel'), findsOneWidget);

    // Start is pinned: no scrolling to reach it.
    await tester.tap(find.text('Start drill'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ReactionDrillScreen), findsOneWidget);
    expect(find.text('GET IN STANCE'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(ReactionDrillScreen),
            matching: find.text('Wrestling · Advanced')),
        findsOneWidget);

    // Leaving mid-drill stops it cleanly.
    Navigator.of(tester.element(find.byType(ReactionDrillScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ReactionDrillScreen), findsNothing);
  });

  testWidgets('Sprint tightens the reaction time and names itself in the drill',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(const TrainingCampScreen(), repo: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reaction'));
    await tester.pumpAndSettle();

    // MMA beginner, steady by default: 1.5 s nominal, 25% either way.
    expect(find.text('1.1–1.9 s'), findsOneWidget);
    await _openSetup(tester);
    await tester.tap(find.text('Sprint'));
    await tester.pumpAndSettle();
    await _closeSetup(tester);
    expect(find.text('0.9–1.5 s'), findsOneWidget);
    expect(find.text('1.1–1.9 s'), findsNothing);

    await tester.tap(find.text('Start drill'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // In the drill itself: the setup row behind it says the same words.
    expect(
        find.descendant(
            of: find.byType(ReactionDrillScreen),
            matching: find.text('MMA · Beginner · Sprint')),
        findsOneWidget);

    Navigator.of(tester.element(find.byType(ReactionDrillScreen))).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('the drill screen shows each call as it is made, then the result',
      (tester) async {
    final spec = ReactionDrillSpec.of(
        ReactionDiscipline.striking, ReactionLevel.beginner);
    final expected = ReactionCueGenerator(spec, random: Random(3));
    final repo = await makeRepo(signedIn: true);
    final telemetry = MemoryTelemetry();
    await tester.pumpWidget(wrapApp(
      ReactionDrillScreen(spec: spec, randomFactory: () => Random(3)),
      repo: repo,
      telemetry: telemetry,
    ));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('ROUND 1 OF 3'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('No voice on this device. Follow the calls on screen.'),
        findsOneWidget,
        reason: 'the test harness has no speech engine, and says so');

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(_callSettle);
    final first = expected.next();
    expect(findDrillMove(first.command.label), findsOneWidget);
    // One move on screen, and no other move name beside it.
    final others = [
      for (final c in spec.discipline.commands)
        if (c != first.command) c,
    ];
    for (final c in others) {
      expect(findDrillMove(c.label), findsNothing, reason: c.label);
    }

    // Round 1 ends on the minute; the rest comes next.
    await tester.pump(const Duration(seconds: 60));
    await tester.pump(_callSettle);
    expect(find.text('REST'), findsOneWidget);
    expect(find.text('ROUND 2 OF 3'), findsOneWidget);

    // Two more rounds and one more rest, to the last bell at 5:03.
    await tester.pump(const Duration(seconds: 241));
    await tester.pump(_callSettle);
    expect(find.text('TIME'), findsOneWidget);
    expect(find.text('Go again'), findsOneWidget);
    expect(telemetry.records, hasLength(1));
    expect(
        telemetry.records.single.event, TelemetryEvent.reactionDrillFinished);
    expect(telemetry.records.single.parameters,
        {'discipline': 'striking', 'level': 'beginner'});

    await tester.tap(find.text('Go again'));
    await tester.pump();
    expect(find.text('GET IN STANCE'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Start drill'), findsOneWidget);
    expect(telemetry.records, hasLength(1),
        reason: 'stopping a restarted drill does not count as a finish');
  });

  final grapplingBeginner = ReactionDrillSpec.of(
      ReactionDiscipline.grappling, ReactionLevel.beginner); // 2 x 1 min

  Future<void> openDrill(WidgetTester tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ReactionDrillScreen(
                spec: grapplingBeginner,
                randomFactory: () => Random(1),
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ),
      repo: repo,
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('pause and resume from the drill screen', (tester) async {
    await openDrill(tester);
    await tester.pump(const Duration(seconds: 3 + 10));
    await tester.tap(find.text('Pause'));
    await tester.pump(_callSettle);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('0:50 left'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    await tester.pump(const Duration(minutes: 1));
    expect(find.text('PAUSED'), findsOneWidget, reason: 'it waits');

    await tester.tap(find.text('Resume'));
    await tester.pump(_callSettle);
    expect(find.text('GET IN STANCE'), findsOneWidget);
    // After a pause the way back into stance is two seconds, not three.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(_callSettle);
    expect(find.text('GET IN STANCE'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(_callSettle);
    expect(find.text('GET IN STANCE'), findsNothing);
    expect(find.text('CALL 1'), findsNothing,
        reason: 'the call count carries on from before the pause');
    // The 50 s left of round 1, then the rest.
    await tester.pump(const Duration(seconds: 50));
    await tester.pump(_callSettle);
    expect(find.text('REST'), findsOneWidget);
    // The rest (60 s), round 2 (60 s), to the last bell.
    await tester.pump(const Duration(seconds: 60 + 60));
    await tester.pump(_callSettle);
    expect(find.text('TIME'), findsOneWidget);
  });

  testWidgets('leaving the app pauses the drill', (tester) async {
    await openDrill(tester);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(_callSettle);
    expect(find.text('PAUSED'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('PAUSED'), findsOneWidget,
        reason: 'coming back does not restart the drill behind the athlete');
    await tester.tap(find.text('Stop'));
    await tester.pump(_callSettle);
  });

  testWidgets('back mid-drill asks first, and "keep going" carries on',
      (tester) async {
    await openDrill(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave the drill?'), findsOneWidget);
    expect(find.byType(ReactionDrillScreen), findsOneWidget);

    await tester.tap(find.text('Keep going'));
    await tester.pump(_callSettle);
    expect(find.text('GET IN STANCE'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byType(ReactionDrillScreen), findsNothing);
  });

  testWidgets('stopping says how far the run got; finishing says what next',
      (tester) async {
    await openDrill(tester);
    await tester.pump(const Duration(seconds: 3 + 12));
    await tester.tap(find.text('Stop'));
    await tester.pump(_callSettle);
    expect(find.textContaining('Stopped at 0:12'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget, reason: 'ready for a full run');

    await tester.tap(find.text('Start drill'));
    await tester.pump(const Duration(seconds: 3 + 60 + 60 + 60 + 1));
    await tester.pump(_callSettle);
    expect(find.textContaining(' in 2:00'), findsOneWidget);
    expect(find.text('Ready for Intermediate?'), findsOneWidget);

    // Nothing asks before leaving a finished drill.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReactionDrillScreen), findsNothing);
  });

  group('picker setup', () {
    Future<void> pumpPicker(WidgetTester tester) async {
      final repo = await makeRepo(signedIn: true);
      await tester.pumpWidget(wrapApp(
        const Scaffold(body: ReactionDrillPicker()),
        repo: repo,
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('one summary line shows the current setup', (tester) async {
      await pumpPicker(tester);
      expect(find.text('MMA · Beginner · Steady'), findsOneWidget);
      // The choices themselves are not on the page.
      expect(find.text('Wrestling'), findsNothing);
      expect(find.text('Advanced+'), findsNothing);
      expect(find.text('Test voice'), findsNothing);
    });

    testWidgets('Change opens a glass sheet; a choice updates the summary',
        (tester) async {
      await pumpPicker(tester);
      bool glassSheet() => find
          .byWidgetPredicate(
              (w) => w is GlassSurface && w.kind == GlassKind.sheet)
          .evaluate()
          .isNotEmpty;
      expect(glassSheet(), isFalse);

      await _openSetup(tester);
      expect(glassSheet(), isTrue);
      for (final label in [
        'Wrestling',
        'Striking',
        'MMA',
        'Beginner',
        'Intermediate',
        'Advanced',
        'Advanced+',
        'Steady',
        'Sprint',
        'Test voice',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }

      await tester.tap(find.text('Intermediate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sprint'));
      await tester.pumpAndSettle();
      await _closeSetup(tester);
      expect(glassSheet(), isFalse);
      expect(find.text('MMA · Intermediate · Sprint'), findsOneWidget);
    });

    testWidgets('a choice made in the sheet is remembered', (tester) async {
      final repo = await makeRepo(signedIn: true);
      Future<void> open() async {
        await tester.pumpWidget(wrapApp(
          const Scaffold(body: ReactionDrillPicker()),
          repo: repo,
        ));
        await tester.pumpAndSettle();
      }

      await open();
      await _openSetup(tester);
      await tester.tap(find.text('Wrestling'));
      await tester.pumpAndSettle();
      await _closeSetup(tester);

      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.text('Wrestling · Beginner · Steady'), findsOneWidget);
    });

    testWidgets('Start is pinned at the bottom and is the only primary',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await pumpPicker(tester);

      expect(find.byType(PrimaryButton), findsOneWidget);
      final start = find.byKey(const ValueKey('reaction-start'));
      expect(start, findsOneWidget);
      // In the bottom third of the screen, without scrolling.
      expect(tester.getCenter(start).dy, greaterThan(844 * 2 / 3));
      // The moves list scrolls above it, not under it.
      final scroll = find
          .descendant(
              of: find.byType(ReactionDrillPicker),
              matching: find.byType(Scrollable))
          .first;
      await tester.drag(scroll, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.getCenter(start).dy, greaterThan(844 * 2 / 3));
    });
  });

  group('live controls', () {
    testWidgets('Pause is the large primary control and Stop is quiet',
        (tester) async {
      await openDrill(tester);
      await tester.pump(const Duration(seconds: 3 + 2));

      final pause = find.byKey(const ValueKey('reaction-pause'));
      expect(pause, findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, 'Pause'), findsOneWidget);
      expect(find.byType(GhostButton), findsNothing);
      // Stop is a text control, smaller than the primary.
      final stop = find.widgetWithText(TextButton, 'Stop');
      expect(stop, findsOneWidget);
      expect(tester.getSize(pause).height,
          greaterThan(tester.getSize(stop).height));
      expect(tester.getSize(pause).height, greaterThanOrEqualTo(56));
    });

    testWidgets('paused: Resume is primary and Stop stays quiet',
        (tester) async {
      await openDrill(tester);
      await tester.pump(const Duration(seconds: 3 + 2));
      await tester.tap(find.text('Pause'));
      await tester.pump(_callSettle);

      expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Stop'), findsOneWidget);
    });

    testWidgets('finished: Go again is primary and Done is quiet',
        (tester) async {
      await openDrill(tester);
      await tester.pump(const Duration(seconds: 3 + 60 + 60 + 60 + 1));
      await tester.pump(_callSettle);

      expect(find.widgetWithText(PrimaryButton, 'Go again'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Done'), findsOneWidget);
    });
  });

  testWidgets('"test voice" speaks a real call from the chosen level',
      (tester) async {
    final voice = _SpyVoice();
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      const Scaffold(body: ReactionDrillPicker()),
      repo: repo,
      coachVoice: voice,
    ));
    await tester.pumpAndSettle();
    await _openSetup(tester);
    await tester.tap(find.text('Wrestling'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test voice'));
    await tester.pumpAndSettle();
    expect(voice.lines, hasLength(1));
    final wrestling = {
      for (final c in ReactionDiscipline.grappling.commands) '${c.spoken}!'
    };
    expect(wrestling, contains(voice.lines.single));
  });

  testWidgets('the coach voice can be picked, and plays as soon as it is',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final clips = <CoachVoiceChoice, _SpyVoice>{};
    final phone = _SpyVoice();
    final voices = SelectableCoachVoice(
      phone: phone,
      clips: (choice) => clips.putIfAbsent(choice, _SpyVoice.new),
    );
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      MultiProvider(
        providers: [
          Provider<CoachVoice>.value(value: voices),
          Provider<SelectableCoachVoice>.value(value: voices),
        ],
        child: const Scaffold(body: ReactionDrillPicker()),
      ),
      repo: repo,
    ));
    await tester.pumpAndSettle();

    // The voice is part of the one-line setup, and its choices sit in the
    // sheet, not on the page.
    expect(find.text('COACH VOICE'), findsNothing);
    expect(find.textContaining('US male'), findsOneWidget);
    await _openSetup(tester);
    expect(find.text('COACH VOICE'), findsOneWidget);
    for (final label in ['US male', 'UK male', 'US female', 'Phone voice']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('UK male'));
    await tester.pumpAndSettle();
    expect(voices.choice, CoachVoiceChoice.ukMale);
    await _closeSetup(tester);
    expect(find.textContaining('UK male'), findsOneWidget,
        reason: 'the summary line shows the new voice');
    await _openSetup(tester);
    expect(clips[CoachVoiceChoice.ukMale]!.lines, hasLength(1),
        reason: 'picking a voice plays a sample of it');

    await tester.tap(find.text('Phone voice'));
    await tester.pumpAndSettle();
    expect(phone.lines, hasLength(1));
  });

  testWidgets('without a selectable voice the picker shows no voice choice',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      const Scaffold(body: ReactionDrillPicker()),
      repo: repo,
    ));
    await tester.pumpAndSettle();
    expect(find.text('COACH VOICE'), findsNothing);
    await _openSetup(tester);
    expect(find.text('COACH VOICE'), findsNothing);
    expect(find.text('Test voice'), findsOneWidget);
  });

  testWidgets('"test voice" says so when the phone has no voice',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(wrapApp(
      const Scaffold(body: ReactionDrillPicker()),
      repo: repo,
    ));
    await tester.pumpAndSettle();
    await _openSetup(tester);
    await tester.tap(find.text('Test voice'));
    await tester.pump();
    expect(find.text('No voice on this device. Follow the calls on screen.'),
        findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the picker remembers the last drill chosen', (tester) async {
    final repo = await makeRepo(signedIn: true);
    Future<void> open() async {
      await tester.pumpWidget(wrapApp(
        const Scaffold(body: ReactionDrillPicker()),
        repo: repo,
      ));
      await tester.pumpAndSettle();
    }

    await open();
    await _openSetup(tester);
    await tester.tap(find.text('Striking'));
    await tester.tap(find.text('Advanced+'));
    await tester.pumpAndSettle();
    await _closeSetup(tester);

    await tester.pumpWidget(const SizedBox());
    await open();
    expect(find.text('3 × 3:00'), findsOneWidget, reason: 'striking advanced+');
    expect(find.text('Striking · Advanced+ · Steady'), findsOneWidget,
        reason: 'the summary line names the remembered setup');
    await _scrollToMix(tester);
    expect(find.text('IN THE MIX · 22'), findsOneWidget);
  });
}

class _SpyVoice implements CoachVoice {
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
