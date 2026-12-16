import 'package:clock/clock.dart';

import '../../features/training_plan/domain/models/planned_session.dart';
import '../../features/training_plan/domain/models/session_template.dart';
import '../round_timer/round_timer_engine.dart';

/// A stage in a planned session: one timed block, or one work or rest period
/// of a rounds block. Drill ids and cue keys come from the template only; the
/// player never generates coaching content.
class SessionStage {
  const SessionStage(
    this.kind,
    this.length, {
    this.round,
    this.rounds,
    this.isRest = false,
    this.drillId,
    this.cueKeys = const [],
  });

  final BlockKind kind;
  final Duration length;
  final int? round;
  final int? rounds;
  final bool isRest;

  /// The drill of this work round (a drill catalog id), cycled through the
  /// block's drills. Null for rests, timed blocks and blocks without drills.
  final String? drillId;

  /// l10n keys of what to do. A round of a rounds block has at most one (the
  /// block's cues cycled like its drills); a timed block has all of its
  /// block's cues. Empty for rests.
  final List<String> cueKeys;

  /// The one cue of a round, or the first of a timed block.
  String? get cueKey => cueKeys.isEmpty ? null : cueKeys.first;
}

class SessionPlayerSnapshot {
  const SessionPlayerSnapshot({
    required this.stage,
    required this.stageIndex,
    required this.stageCount,
    required this.remaining,
    required this.elapsed,
    required this.isRunning,
    required this.isDone,
  });

  final SessionStage? stage;
  final int stageIndex;
  final int stageCount;
  final Duration remaining;
  final Duration elapsed;
  final bool isRunning;
  final bool isDone;
}

/// Runs the plan's blocks on the wall-time-anchored [RoundTimerEngine]: a
/// stage for each timed block and a work and a rest stage for each round.
/// A session with no blocks is one plain timer.
class SessionPlayer {
  SessionPlayer(PlannedSession session, {Clock? clock})
      : stages = List.unmodifiable(_stages(session)),
        _engine = RoundTimerEngine(
          rounds: 1,
          work: _length(_stages(session)),
          rest: Duration.zero,
          clock: clock,
        );

  final List<SessionStage> stages;
  final RoundTimerEngine _engine;
  Duration _skipped = Duration.zero;

  static List<SessionStage> _stages(PlannedSession session) {
    final result = <SessionStage>[];
    for (final block in session.blocks) {
      final rounds = block.rounds;
      if (rounds != null && rounds > 0 && (block.workSec ?? 0) > 0) {
        for (var round = 1; round <= rounds; round++) {
          result.add(
            SessionStage(
              block.kind,
              Duration(seconds: block.workSec!),
              round: round,
              rounds: rounds,
              drillId: _cycled(block.drillIds, round),
              cueKeys: [
                if (_cycled(block.cueKeys, round) case final cue?) cue,
              ],
            ),
          );
          if (round < rounds && (block.restSec ?? 0) > 0) {
            result.add(
              SessionStage(
                block.kind,
                Duration(seconds: block.restSec!),
                round: round,
                rounds: rounds,
                isRest: true,
              ),
            );
          }
        }
      } else if ((block.minutes ?? 0) > 0) {
        result.add(
          SessionStage(
            block.kind,
            Duration(minutes: block.minutes!),
            cueKeys: block.cueKeys,
          ),
        );
      }
    }
    if (result.isEmpty) {
      result.add(
        SessionStage(
          BlockKind.main,
          Duration(
            minutes:
                session.estimatedMinutes > 0 ? session.estimatedMinutes : 1,
          ),
        ),
      );
    }
    return result;
  }

  /// Round [round] (from 1) of [items], going round again when the rounds
  /// outnumber the items.
  static String? _cycled(List<String> items, int round) =>
      items.isEmpty ? null : items[(round - 1) % items.length];

  static Duration _length(List<SessionStage> stages) =>
      stages.fold(Duration.zero, (sum, stage) => sum + stage.length);

  Duration get totalLength => _engine.totalLength;
  Duration get elapsed {
    final value = _engine.elapsed + _skipped;
    return value > totalLength ? totalLength : value;
  }

  /// Time actually spent running, without any skipped stage.
  Duration get activeElapsed {
    final value = _engine.elapsed;
    return value > totalLength ? totalLength : value;
  }

  bool get isDone => elapsed >= totalLength;
  bool get isRunning => _engine.isRunning && !isDone;

  void start() => _engine.start();
  void pause() => _engine.pause();
  void finish() {
    _engine.pause();
    _skipped = totalLength - _engine.elapsed;
  }

  void skipStage() {
    if (isDone) return;
    final current = snapshot();
    _skipped += current.remaining;
    if (isDone) _engine.pause();
  }

  SessionPlayerSnapshot snapshot() {
    final at = elapsed;
    var start = Duration.zero;
    for (var index = 0; index < stages.length; index++) {
      final end = start + stages[index].length;
      if (at < end) {
        return SessionPlayerSnapshot(
          stage: stages[index],
          stageIndex: index,
          stageCount: stages.length,
          remaining: end - at,
          elapsed: at,
          isRunning: isRunning,
          isDone: false,
        );
      }
      start = end;
    }
    return SessionPlayerSnapshot(
      stage: null,
      stageIndex: stages.length,
      stageCount: stages.length,
      remaining: Duration.zero,
      elapsed: at,
      isRunning: false,
      isDone: true,
    );
  }
}
