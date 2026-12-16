import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/training_plan/domain/templates/generic_template_set.dart';
import 'package:fighter_edge/training/session/session_player.dart';

void main() {
  var now = DateTime(2026, 10, 23);
  setUp(() => now = DateTime(2026, 10, 23));

  PlannedSession session(List<PlannedBlock> blocks) => PlannedSession(
        id: '2026-10-23.skill',
        date: now,
        kind: SessionKind.skill,
        intensity: Intensity.moderate,
        titleKey: 'skill',
        estimatedMinutes: 45,
        blocks: blocks,
      );

  test('placeholder session remains one neutral block', () {
    final player = SessionPlayer(
        session(const [
          PlannedBlock(kind: BlockKind.main, minutes: 45),
        ]),
        clock: Clock(() => now));
    expect(player.stages, hasLength(1));
    expect(player.stages.single.kind, BlockKind.main);
    expect(player.totalLength, const Duration(minutes: 45));
  });

  test('wall time crosses stages after suspension, including rests', () {
    final player = SessionPlayer(
        session(const [
          PlannedBlock(kind: BlockKind.warmUp, minutes: 2),
          PlannedBlock(
              kind: BlockKind.drillRounds, rounds: 2, workSec: 60, restSec: 30),
          PlannedBlock(kind: BlockKind.coolDown, minutes: 1),
        ]),
        clock: Clock(() => now));
    player.start();
    now = now.add(const Duration(minutes: 3, seconds: 10));
    final duringRest = player.snapshot();
    expect(duringRest.stage!.isRest, isTrue);
    expect(duringRest.remaining, const Duration(seconds: 20));
    now = now.add(const Duration(minutes: 2, seconds: 20));
    expect(player.snapshot().isDone, isTrue);
  });

  test('pause banks elapsed time and skip advances one stage', () {
    final player = SessionPlayer(
        session(const [
          PlannedBlock(kind: BlockKind.warmUp, minutes: 2),
          PlannedBlock(kind: BlockKind.main, minutes: 5),
        ]),
        clock: Clock(() => now));
    player.start();
    now = now.add(const Duration(seconds: 30));
    player.pause();
    now = now.add(const Duration(minutes: 10));
    expect(player.snapshot().remaining, const Duration(seconds: 90));
    player.skipStage();
    expect(player.snapshot().stage!.kind, BlockKind.main);
    expect(player.snapshot().remaining, const Duration(minutes: 5));
    player.start();
    now = now.add(const Duration(minutes: 5));
    expect(player.snapshot().isDone, isTrue);
  });

  group('what each stage asks for', () {
    test('drill rounds cycle through the drills, rests carry none', () {
      final player = SessionPlayer(session(const [
        PlannedBlock(
          kind: BlockKind.drillRounds,
          rounds: 5,
          workSec: 180,
          restSec: 60,
          drillIds: ['jab', 'one_two', 'lead_hook'],
        ),
      ]));
      final work = [
        for (final stage in player.stages)
          if (!stage.isRest) stage,
      ];
      expect([for (final stage in work) stage.drillId],
          ['jab', 'one_two', 'lead_hook', 'jab', 'one_two']);
      expect([for (final stage in work) stage.round], [1, 2, 3, 4, 5]);
      expect(work.every((stage) => stage.rounds == 5), isTrue);
      final rests = player.stages.where((stage) => stage.isRest);
      expect(rests, hasLength(4));
      for (final rest in rests) {
        expect(rest.drillId, isNull);
        expect(rest.cueKeys, isEmpty);
        expect(rest.length, const Duration(seconds: 60));
      }
      // Work and rest alternate, ending on a work round.
      expect([for (final stage in player.stages) stage.isRest],
          [false, true, false, true, false, true, false, true, false]);
    });

    test('a round gets one cue, cycled like the drills', () {
      final player = SessionPlayer(session(const [
        PlannedBlock(
          kind: BlockKind.strength,
          rounds: 4,
          workSec: 40,
          restSec: 20,
          cueKeys: ['cueA', 'cueB', 'cueC'],
        ),
      ]));
      final work = player.stages.where((stage) => !stage.isRest);
      expect([for (final stage in work) stage.cueKey],
          ['cueA', 'cueB', 'cueC', 'cueA']);
      for (final stage in work) {
        expect(stage.cueKeys, hasLength(1));
        expect(stage.drillId, isNull);
      }
    });

    test('a timed block carries all of its cues and no drill', () {
      final player = SessionPlayer(session(const [
        PlannedBlock(
          kind: BlockKind.warmUp,
          minutes: 10,
          cueKeys: ['cueA', 'cueB'],
        ),
      ]));
      expect(player.stages.single.cueKeys, ['cueA', 'cueB']);
      expect(player.stages.single.cueKey, 'cueA');
      expect(player.stages.single.drillId, isNull);
    });

    test('drills and cues each cycle on their own length', () {
      final player = SessionPlayer(session(const [
        PlannedBlock(
          kind: BlockKind.drillRounds,
          rounds: 3,
          workSec: 60,
          restSec: 0,
          drillIds: ['jab', 'one_two'],
          cueKeys: ['cueA'],
        ),
      ]));
      expect([for (final stage in player.stages) stage.drillId],
          ['jab', 'one_two', 'jab']);
      expect([for (final stage in player.stages) stage.cueKey],
          ['cueA', 'cueA', 'cueA']);
    });

    test('a session without blocks is still one plain timer', () {
      final player = SessionPlayer(session(const []));
      expect(player.stages.single.cueKeys, isEmpty);
      expect(player.stages.single.drillId, isNull);
    });

    test('every bundled template plays for about its planned length', () {
      for (final t in GenericTemplateSet.instance.templates) {
        final planned = PlannedSession(
          id: '2026-10-23.${t.kind.name}',
          date: now,
          kind: t.kind,
          intensity: t.intensity,
          titleKey: t.titleKey,
          estimatedMinutes: t.estimatedMinutes,
          blocks: [
            for (final b in t.blocks)
              PlannedBlock(
                kind: b.kind,
                minutes: b.minutes,
                rounds: b.rounds,
                workSec: b.workSec,
                restSec: b.restSec,
                drillIds: b.drillIds,
                cueKeys: b.cueKeys,
              ),
          ],
        );
        final minutes = SessionPlayer(planned).totalLength.inSeconds / 60;
        // The player does not wait after the last round, which a template
        // counts, so it runs up to a minute short.
        expect(minutes, closeTo(t.estimatedMinutes, 2), reason: t.id);
      }
    });
  });
}
