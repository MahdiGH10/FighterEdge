import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/training/reaction/coach_voice_choice.dart';
import 'package:fighter_edge/training/session/session_player.dart';
import 'package:fighter_edge/training/session/stage_callouts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const work = SessionStage(
    BlockKind.drillRounds,
    Duration(minutes: 3),
    round: 1,
    rounds: 3,
  );
  const rest = SessionStage(
    BlockKind.drillRounds,
    Duration(minutes: 1),
    round: 1,
    rounds: 3,
    isRest: true,
  );
  const warmUp = SessionStage(BlockKind.warmUp, Duration(minutes: 8));
  const coolDown = SessionStage(BlockKind.coolDown, Duration(minutes: 5));

  group('get ready', () {
    test('comes 3 s before a work stage, from a rest or a timed block', () {
      for (final stage in [rest, warmUp]) {
        expect(
            StageCallouts.getReadyDue(
                stage: stage,
                next: work,
                remaining: const Duration(seconds: 3)),
            isTrue);
        expect(
            StageCallouts.getReadyDue(
                stage: stage,
                next: work,
                remaining: const Duration(milliseconds: 3100)),
            isFalse);
      }
    });

    test('not before a rest or the cool-down, and not from a work stage', () {
      const soon = Duration(seconds: 2);
      expect(
          StageCallouts.getReadyDue(stage: work, next: rest, remaining: soon),
          isFalse);
      expect(
          StageCallouts.getReadyDue(stage: work, next: work, remaining: soon),
          isFalse);
      expect(
          StageCallouts.getReadyDue(
              stage: warmUp, next: coolDown, remaining: soon),
          isFalse);
      expect(
          StageCallouts.getReadyDue(stage: rest, next: null, remaining: soon),
          isFalse);
    });

    test('a stage too short to hold it is skipped', () {
      const tiny = SessionStage(
        BlockKind.drillRounds,
        Duration(seconds: 5),
        round: 1,
        rounds: 3,
        isRest: true,
      );
      expect(
          StageCallouts.getReadyDue(
              stage: tiny, next: work, remaining: const Duration(seconds: 2)),
          isFalse);
    });
  });

  group('at a change', () {
    test('time at the end of work, then rest when a rest follows', () {
      expect(StageCallouts.atChange(from: work, to: rest, gotReady: false),
          [CoachLines.time, CoachLines.rest]);
      expect(StageCallouts.atChange(from: work, to: work, gotReady: false),
          [CoachLines.time]);
      expect(StageCallouts.atChange(from: work, to: coolDown, gotReady: false),
          [CoachLines.time]);
      expect(StageCallouts.atChange(from: work, to: null, gotReady: false),
          [CoachLines.time]);
    });

    test('a work stage already announced is silent, otherwise the usual line',
        () {
      expect(StageCallouts.atChange(from: rest, to: work, gotReady: true),
          isEmpty);
      expect(StageCallouts.atChange(from: rest, to: work, gotReady: false),
          isNull);
      expect(StageCallouts.atChange(from: warmUp, to: work, gotReady: true),
          isEmpty);
    });

    test('the end of the session says time', () {
      expect(StageCallouts.atChange(from: coolDown, to: null, gotReady: false),
          [CoachLines.time]);
    });

    test('every line is one of the recorded clips', () {
      for (final line in [
        CoachLines.time,
        CoachLines.rest,
        CoachLines.getReady,
      ]) {
        expect(CoachLines.all, contains(line));
      }
    });
  });
}
