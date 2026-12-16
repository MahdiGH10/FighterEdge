import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fighter_edge/features/training_plan/domain/models/discipline.dart';
import 'package:fighter_edge/features/training_plan/domain/models/experience_level.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/training_plan/domain/templates/generic_template_set.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:fighter_edge/training/reaction/coach_voice_choice.dart';
import 'package:fighter_edge/training/session/session_player.dart';
import 'package:fighter_edge/training/session/strike_caller.dart';
import 'package:flutter_test/flutter_test.dart';

SessionStage drillRound(String? drillId, {int length = 180}) => SessionStage(
      BlockKind.drillRounds,
      Duration(seconds: length),
      round: 1,
      rounds: 3,
      drillId: drillId,
    );

SessionStage conditioningRound({int length = 180}) => SessionStage(
      BlockKind.conditioning,
      Duration(seconds: length),
      round: 1,
      rounds: 3,
    );

StrikePlan? planFor(
  SessionStage stage, {
  Discipline? discipline = Discipline.boxing,
  ExperienceLevel level = ExperienceLevel.intermediate,
  Intensity intensity = Intensity.moderate,
}) =>
    StrikePlan.forStage(
      stage,
      discipline: discipline,
      level: level,
      intensity: intensity,
    );

Set<String> ids(StrikePlan plan) => {for (final c in plan.pool) c.id};

/// Every call a caller makes over one full stage, stepping 100 ms at a time.
List<(Duration, StrikeCall)> playRound(
  StrikeCaller caller,
  Duration length, {
  Duration step = const Duration(milliseconds: 100),
}) {
  final calls = <(Duration, StrikeCall)>[];
  for (var at = Duration.zero; at <= length; at += step) {
    final call = caller.poll(elapsed: at, length: length);
    if (call != null) calls.add((at, call));
  }
  return calls;
}

void main() {
  group('what is called', () {
    test('a drill round calls only the commands of its drill', () {
      expect(ids(planFor(drillRound('jab'))!), {'jab', 'step_in', 'step_back'});
      expect(ids(planFor(drillRound('one_two'))!),
          {'jab', 'cross', 'slip_left', 'slip_right'});
      expect(ids(planFor(drillRound('lead_hook'))!), {'jab', 'cross', 'hook'});
      expect(ids(planFor(drillRound('slip_counter'))!),
          {'slip_left', 'slip_right', 'cross', 'hook'});
      expect(ids(planFor(drillRound('pivot_angle'))!),
          {'pivot_left', 'pivot_right', 'jab', 'cross'});
    });

    test('kick drills call kicks for the kicking sports', () {
      const kicking = Discipline.kickboxing;
      expect(ids(planFor(drillRound('teep'), discipline: kicking)!),
          {'teep', 'step_back', 'jab'});
      expect(ids(planFor(drillRound('round_kick'), discipline: kicking)!),
          {'middle_kick', 'low_kick', 'high_kick', 'cross'});
      expect(ids(planFor(drillRound('low_kick_check'), discipline: kicking)!),
          {'kick_check', 'low_kick', 'cross'});
    });

    test('a boxer is never called a kick', () {
      final plan = planFor(drillRound('round_kick'));
      expect(ids(plan!), {'cross'});
      expect(planFor(drillRound('teep')), isNotNull);
      expect(ids(planFor(drillRound('teep'))!), {'step_back', 'jab'});
    });

    test('the clinch and every grappling drill are not called', () {
      for (final drill in [
        'plum_knees',
        'shrimp',
        'closed_guard_posture',
        'mount_escape',
        'technical_standup',
        'pummeling',
      ]) {
        for (final discipline in Discipline.values) {
          expect(planFor(drillRound(drill), discipline: discipline), isNull,
              reason: '$drill / $discipline');
        }
      }
    });

    test('BJJ is never called', () {
      for (final drill in ['jab', 'sprawl', 'stance_level_change']) {
        expect(planFor(drillRound(drill), discipline: Discipline.bjj), isNull);
      }
      expect(planFor(conditioningRound(), discipline: Discipline.bjj), isNull);
    });

    test('level change, shoot and sprawl are called for MMA and wrestling', () {
      expect(
          ids(planFor(drillRound('stance_level_change'),
              discipline: Discipline.mma)!),
          {'level_change', 'jab', 'cross'});
      expect(
          ids(planFor(drillRound('double_leg'), discipline: Discipline.mma)!),
          {'level_change', 'shoot'});
      expect(ids(planFor(drillRound('sprawl'), discipline: Discipline.mma)!),
          {'sprawl', 'jab', 'cross'});
      // A wrestler hears only the wrestling calls of the drill.
      expect(
          ids(planFor(drillRound('stance_level_change'),
              discipline: Discipline.wrestling)!),
          {'level_change'});
      expect(
          ids(planFor(drillRound('double_leg'),
              discipline: Discipline.wrestling)!),
          {'level_change', 'shoot'});
      expect(
          ids(planFor(drillRound('sprawl'), discipline: Discipline.wrestling)!),
          {'sprawl'});
    });

    test('a striking-only discipline never hears a takedown', () {
      for (final discipline in [
        Discipline.boxing,
        Discipline.kickboxing,
        Discipline.muayThai,
      ]) {
        expect(
            planFor(drillRound('double_leg'), discipline: discipline), isNull);
        expect(ids(planFor(drillRound('sprawl'), discipline: discipline)!),
            isNot(contains('sprawl')));
      }
    });

    test('conditioning is a mix that fits the discipline', () {
      final boxing = ids(planFor(conditioningRound())!);
      expect(boxing, containsAll(['jab', 'cross', 'hook', 'slip_left']));
      expect(boxing, isNot(contains('low_kick')));
      expect(boxing, isNot(contains('sprawl')));

      final kicking =
          ids(planFor(conditioningRound(), discipline: Discipline.muayThai)!);
      expect(kicking, containsAll(['jab', 'low_kick', 'middle_kick', 'teep']));
      expect(kicking, isNot(contains('sprawl')));

      final mma =
          ids(planFor(conditioningRound(), discipline: Discipline.mma)!);
      expect(mma, containsAll(['jab', 'low_kick', 'sprawl']));

      // No discipline: the boxing mix.
      expect(ids(planFor(conditioningRound(), discipline: null)!), boxing);
    });

    test('rests, timed blocks, strength and recovery get no calls', () {
      expect(
          planFor(const SessionStage(
              BlockKind.drillRounds, Duration(seconds: 60),
              round: 1, rounds: 3, isRest: true)),
          isNull);
      for (final kind in [
        BlockKind.warmUp,
        BlockKind.coolDown,
        BlockKind.easyCardio,
        BlockKind.mobility,
        BlockKind.breathing,
        BlockKind.main,
      ]) {
        expect(planFor(SessionStage(kind, const Duration(minutes: 5))), isNull);
      }
      expect(
          planFor(const SessionStage(BlockKind.strength, Duration(seconds: 40),
              round: 1, rounds: 8)),
          isNull);
      // A timed conditioning finisher has no rounds.
      expect(
          planFor(
              const SessionStage(BlockKind.conditioning, Duration(minutes: 5))),
          isNull);
      // A drill round with no drill has nothing to call.
      expect(planFor(drillRound(null)), isNull);
    });

    test('every drill of the starter set calls only its sport\'s commands', () {
      const kicks = {
        'teep',
        'low_kick',
        'middle_kick',
        'high_kick',
        'kick_check'
      };
      const takedowns = {'sprawl', 'shoot', 'level_change'};
      for (final entry in GenericTemplateSet.drillsByDiscipline.entries) {
        for (final id in entry.value) {
          expect(DrillCatalog.byId(id), isNotNull);
          final plan = planFor(drillRound(id), discipline: entry.key);
          if (plan == null) continue;
          final called = ids(plan);
          switch (entry.key) {
            case Discipline.boxing:
              expect(called.intersection({...kicks, ...takedowns}), isEmpty);
            case Discipline.kickboxing || Discipline.muayThai:
              expect(called.intersection(takedowns), isEmpty);
            case Discipline.wrestling:
              expect(called.difference(takedowns), isEmpty);
            case Discipline.mma:
              break;
            case Discipline.bjj:
              fail('BJJ is never called');
          }
        }
      }
    });
  });

  group('when it is called', () {
    final plan = planFor(drillRound('one_two'))!;
    const length = Duration(seconds: 180);

    test('nothing in the first 3 s or the last 2 s of a round', () {
      for (var seed = 0; seed < 25; seed++) {
        final caller = StrikeCaller(plan, random: Random(seed));
        final calls = playRound(caller, length);
        expect(calls, isNotEmpty);
        for (final (at, call) in calls) {
          expect(at, greaterThanOrEqualTo(const Duration(seconds: 3)));
          expect(at + call.speech,
              lessThanOrEqualTo(length - const Duration(seconds: 2)));
        }
      }
    });

    test('a short round still calls nothing in its lead-in or tail', () {
      const short = Duration(seconds: 20);
      final caller = StrikeCaller(plan, random: Random(4));
      final calls = playRound(caller, short);
      for (final (at, call) in calls) {
        expect(at, greaterThanOrEqualTo(const Duration(seconds: 3)));
        expect(at + call.speech,
            lessThanOrEqualTo(short - const Duration(seconds: 2)));
      }
      // A round too short for anything gets nothing.
      expect(
          playRound(StrikeCaller(plan, random: Random(4)),
              const Duration(seconds: 4)),
          isEmpty);
    });

    test('the same seed gives the same round, another seed another', () {
      List<String> run(int seed) => [
            for (final (at, call)
                in playRound(StrikeCaller(plan, random: Random(seed)), length))
              '${at.inMilliseconds} ${call.lines.join(' ')}',
          ];
      expect(run(7), run(7));
      expect(run(7), isNot(run(8)));
    });

    test('every call is one to three commands from the plan, no repeats', () {
      for (var seed = 0; seed < 20; seed++) {
        final calls =
            playRound(StrikeCaller(plan, random: Random(seed)), length);
        String? last;
        for (final (_, call) in calls) {
          expect(call.commands.length, inInclusiveRange(1, 3));
          final names = [for (final c in call.commands) c.id];
          expect(names.toSet().length, names.length);
          expect(ids(plan), containsAll(names));
          expect(names.join(' '), isNot(last));
          last = names.join(' ');
        }
      }
    });

    test('calls are spoken as the recorded lines', () {
      final caller = StrikeCaller(plan, random: Random(1));
      final call = caller.poll(elapsed: caller.nextAt, length: length);
      expect(call, isNotNull);
      for (final line in call!.lines) {
        expect(line, matches(RegExp(r'^[A-Z][a-z ]+!$')));
        expect(CoachLines.all, contains(line));
      }
    });

    test('calls never overlap while the voice is still busy', () {
      final caller = StrikeCaller(plan, random: Random(2));
      final due = caller.nextAt;
      expect(caller.poll(elapsed: due, length: length, busy: true), isNull);
      // Once free, the call that was due comes (it is not lost).
      expect(
          caller.poll(
              elapsed: due + const Duration(milliseconds: 100), length: length),
          isNotNull);
    });

    test('the gap after a call leaves room for the move and the speech', () {
      final calls = playRound(StrikeCaller(plan, random: Random(3)), length);
      for (var i = 1; i < calls.length; i++) {
        final (prevAt, prev) = calls[i - 1];
        final (at, _) = calls[i];
        expect(at - prevAt, greaterThan(prev.speech));
      }
    });

    test('a call long overdue is dropped, not blurted', () {
      final caller = StrikeCaller(plan, random: Random(5));
      // The app was away for a minute: nothing is called at once.
      expect(caller.poll(elapsed: const Duration(seconds: 60), length: length),
          isNull);
      expect(caller.nextAt, greaterThan(const Duration(seconds: 60)));
    });

    test('switching on mid-round waits a moment, and so does a resume', () {
      final mid = StrikeCaller(plan,
          random: Random(1), elapsed: const Duration(seconds: 90));
      expect(
          mid.nextAt, const Duration(seconds: 90) + StrikeCaller.resumeDelay);

      final caller = StrikeCaller(plan, random: Random(1));
      caller.resume(const Duration(seconds: 50));
      expect(caller.nextAt,
          const Duration(seconds: 50) + StrikeCaller.resumeDelay);
      // A resume never pulls a later call forward.
      final far = StrikeCaller(plan, random: Random(1))
        ..poll(elapsed: const Duration(seconds: 5), length: length);
      final due = far.nextAt;
      far.resume(Duration.zero);
      expect(far.nextAt, due);
    });
  });

  group('pace', () {
    Duration average(ExperienceLevel level, {Intensity? intensity}) {
      final stage =
          intensity == null ? drillRound('one_two') : conditioningRound();
      final plan = planFor(stage,
          level: level, intensity: intensity ?? Intensity.moderate)!;
      var total = 0;
      var count = 0;
      for (var seed = 0; seed < 40; seed++) {
        final calls = playRound(StrikeCaller(plan, random: Random(seed)),
            const Duration(seconds: 180));
        total += calls.length;
        count++;
      }
      return Duration(milliseconds: 180000 * count ~/ total);
    }

    test('beginners are called slower than advanced athletes', () {
      final beginner = average(ExperienceLevel.beginner);
      final intermediate = average(ExperienceLevel.intermediate);
      final advanced = average(ExperienceLevel.advanced);
      final competitor = average(ExperienceLevel.competitor);
      expect(beginner, greaterThan(intermediate));
      expect(intermediate, greaterThan(advanced));
      expect(advanced, greaterThan(competitor));
    });

    test('a hard interval is called faster than the same level steady', () {
      final steady =
          average(ExperienceLevel.intermediate, intensity: Intensity.moderate);
      final hard =
          average(ExperienceLevel.intermediate, intensity: Intensity.hard);
      expect(hard, lessThan(steady));
    });

    test('only conditioning counts as a hard interval', () {
      expect(
          planFor(drillRound('jab'), intensity: Intensity.hard)!.hard, isFalse);
      expect(planFor(conditioningRound(), intensity: Intensity.hard)!.hard,
          isTrue);
    });

    test('high kicks are called sparingly', () {
      final plan = planFor(drillRound('round_kick'),
          discipline: Discipline.muayThai, level: ExperienceLevel.advanced)!;
      var high = 0, other = 0;
      for (var seed = 0; seed < 40; seed++) {
        for (final (_, call) in playRound(
            StrikeCaller(plan, random: Random(seed)),
            const Duration(seconds: 180))) {
          for (final c in call.commands) {
            c.id == 'high_kick' ? high++ : other++;
          }
        }
      }
      expect(high, greaterThan(0));
      expect(high / (high + other), lessThan(0.15));
    });
  });

  group('driven by the session player', () {
    test('calls follow the wall-time clock, stop on pause and at stage end',
        () {
      var now = DateTime(2026, 10, 23);
      final player = SessionPlayer(
        PlannedSession(
          id: 's',
          date: now,
          kind: SessionKind.skill,
          discipline: Discipline.boxing,
          intensity: Intensity.moderate,
          titleKey: 'skill',
          estimatedMinutes: 8,
          blocks: const [
            PlannedBlock(
              kind: BlockKind.drillRounds,
              rounds: 2,
              workSec: 60,
              restSec: 30,
              drillIds: ['jab', 'one_two'],
            ),
          ],
        ),
        clock: Clock(() => now),
      )..start();
      final stage = player.stages.first;
      final caller = StrikeCaller(planFor(stage)!, random: Random(9));

      final times = <Duration>[];
      for (var s = 0; s < 200; s++) {
        final snap = player.snapshot();
        if (snap.stageIndex != 0) break;
        final into = stage.length - snap.remaining;
        if (caller.poll(elapsed: into, length: stage.length) != null) {
          times.add(into);
        }
        now = now.add(const Duration(milliseconds: 250));
      }
      expect(times, isNotEmpty);
      expect(times.last, lessThanOrEqualTo(const Duration(seconds: 58)));

      // Paused: the player's time stops, so nothing falls due.
      player.pause();
      final frozen = player.snapshot().remaining;
      now = now.add(const Duration(minutes: 5));
      expect(player.snapshot().remaining, frozen);
    });
  });
}
