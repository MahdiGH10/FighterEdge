/// The corner calling the work in a planned session: what to call in a round,
/// and when.
///
/// Pure Dart on purpose (no Flutter, no platform, no clock). Time comes from
/// the [SessionPlayer] (its wall-time-anchored clock), passed in as the time
/// into the stage, so the calls cannot drift from the round timer, a pause
/// stops them for free, and a test drives them with plain durations. Every
/// random draw comes from the [Random] given, so a seed gives the same round
/// every time.
///
/// The words are the Reaction drill's: the same commands, the same recorded
/// clips, the same timing model ([ReactionTiming]): how long a move takes at
/// the athlete's level, and the reaction time on top.
library;

import 'dart:math';

import '../../features/training_plan/domain/models/discipline.dart';
import '../../features/training_plan/domain/models/experience_level.dart';
import '../../features/training_plan/domain/models/intensity.dart';
import '../../features/training_plan/domain/models/session_template.dart';
import '../reaction/reaction_drill.dart';
import '../reaction/reaction_timing.dart';
import 'session_player.dart';

/// What a round may call: the commands that fit its drill (or, in
/// conditioning, its discipline), and how hard the round is.
class StrikePlan {
  const StrikePlan({
    required this.pool,
    required this.level,
    this.hard = false,
  });

  /// The commands this round draws its calls from. Never empty.
  final List<ReactionCommand> pool;
  final ExperienceLevel level;

  /// A hard interval: calls come faster.
  final bool hard;

  /// The plan for [stage], or null when the stage gets no calls: a rest, a
  /// timed block (warm-up, cool-down, finisher), strength, recovery, a drill
  /// round of a sport the corner has no calls for (BJJ, the clinch), or a
  /// discipline with nothing to call.
  static StrikePlan? forStage(
    SessionStage stage, {
    required Discipline? discipline,
    required ExperienceLevel level,
    Intensity intensity = Intensity.moderate,
  }) {
    if (stage.isRest || stage.round == null) return null;
    final allowed = _allowed(discipline);
    final ids = switch (stage.kind) {
      BlockKind.drillRounds => _drillPool(stage.drillId),
      BlockKind.conditioning => _conditioningPool(discipline),
      _ => const <String>[],
    };
    final pool = [
      for (final id in ids)
        if (allowed.contains(id)) _command(id),
    ];
    if (pool.isEmpty) return null;
    return StrikePlan(
      pool: List.unmodifiable(pool),
      level: level,
      hard: stage.kind == BlockKind.conditioning && intensity == Intensity.hard,
    );
  }

  // -- The vocabulary --------------------------------------------------------

  static const _punches = {
    'jab',
    'cross',
    'hook',
    'back_hook',
    'uppercut',
    'lead_uppercut',
  };
  static const _defence = {'slip_left', 'slip_right'};
  static const _footwork = {
    'step_in',
    'step_back',
    'pivot_left',
    'pivot_right'
  };
  static const _kicks = {
    'teep',
    'low_kick',
    'middle_kick',
    'high_kick',
    'kick_check',
  };
  static const _wrestling = {'sprawl', 'shoot', 'level_change'};

  /// Every command a discipline may ever hear. A drill's calls are cut down
  /// to this, so a boxer is never called a kick and a wrestler never a jab.
  static Set<String> _allowed(Discipline? discipline) => switch (discipline) {
        null || Discipline.boxing => {..._punches, ..._defence, ..._footwork},
        Discipline.kickboxing || Discipline.muayThai => {
            ..._punches,
            ..._defence,
            ..._footwork,
            ..._kicks
          },
        Discipline.mma => {
            ..._punches,
            ..._defence,
            ..._footwork,
            ..._kicks,
            ..._wrestling,
          },
        Discipline.wrestling => _wrestling,
        Discipline.bjj => const {},
      };

  /// The calls that fit each drill of the catalog. A drill that is not here
  /// (grappling and the clinch) is not called.
  static const Map<String, List<String>> drillCalls = {
    'jab': ['jab', 'step_in', 'step_back'],
    'one_two': ['jab', 'cross', 'slip_left', 'slip_right'],
    'lead_hook': ['jab', 'cross', 'hook'],
    'slip_counter': ['slip_left', 'slip_right', 'cross', 'hook'],
    'pivot_angle': ['pivot_left', 'pivot_right', 'jab', 'cross'],
    'teep': ['teep', 'step_back', 'jab'],
    'round_kick': ['middle_kick', 'low_kick', 'high_kick', 'cross'],
    'low_kick_check': ['kick_check', 'low_kick', 'cross'],
    'stance_level_change': ['level_change', 'jab', 'cross'],
    'double_leg': ['level_change', 'shoot'],
    'sprawl': ['sprawl', 'jab', 'cross'],
  };

  static List<String> _drillPool(String? drillId) =>
      drillCalls[drillId] ?? const [];

  /// A conditioning round has no drill: a mix of what the discipline does.
  static List<String> _conditioningPool(Discipline? discipline) =>
      switch (discipline) {
        null || Discipline.boxing => const [
            'jab',
            'cross',
            'hook',
            'uppercut',
            'slip_left',
            'slip_right',
          ],
        Discipline.kickboxing || Discipline.muayThai => const [
            'jab',
            'cross',
            'hook',
            'uppercut',
            'slip_left',
            'slip_right',
            'low_kick',
            'middle_kick',
            'teep',
          ],
        Discipline.mma => const [
            'jab',
            'cross',
            'hook',
            'uppercut',
            'slip_left',
            'slip_right',
            'low_kick',
            'middle_kick',
            'teep',
            'sprawl',
          ],
        Discipline.wrestling => const ['sprawl', 'level_change', 'shoot'],
        Discipline.bjj => const [],
      };

  static final Map<String, ReactionCommand> _byId = {
    for (final c in ReactionDiscipline.mma.commands) c.id: c,
  };

  static ReactionCommand _command(String id) => _byId[id]!;

  /// The reaction timing level for an athlete's experience.
  static ReactionLevel reactionLevel(ExperienceLevel level) => switch (level) {
        ExperienceLevel.beginner => ReactionLevel.beginner,
        ExperienceLevel.intermediate => ReactionLevel.intermediate,
        ExperienceLevel.advanced => ReactionLevel.advanced,
        ExperienceLevel.competitor => ReactionLevel.advancedPlus,
      };
}

/// One call: one to three moves, said one after the other.
class StrikeCall {
  const StrikeCall(this.commands);

  final List<ReactionCommand> commands;

  /// The lines the voice says, in order ("Jab!", "Cross!").
  List<String> get lines => [for (final c in commands) '${c.spoken}!'];

  /// About how long the voice takes to say all of it.
  Duration get speech => commands.fold(
        Duration.zero,
        (sum, c) => sum + SpeechEstimate.expected('${c.spoken}!'),
      );

  @override
  String toString() => commands.join(' ');
}

/// Calls one round: [poll] it as often as is handy and it says when to call.
class StrikeCaller {
  /// [elapsed] is how far into the stage the caller starts: the athlete
  /// switched the calls on mid-round, so the first one waits a moment.
  StrikeCaller(this.plan, {Random? random, Duration elapsed = Duration.zero})
      : _random = random ?? Random() {
    final first = leadIn + Duration(milliseconds: _random.nextInt(800));
    final later = elapsed > Duration.zero ? elapsed + resumeDelay : first;
    _nextAt = later > first ? later : first;
  }

  final StrikePlan plan;
  final Random _random;

  /// Nothing is called in the first moments of a round: the athlete is still
  /// getting into stance.
  static const leadIn = Duration(seconds: 3);

  /// Nothing is called in the last moments: the round is about to end and
  /// "Time!" is coming.
  static const tail = Duration(seconds: 2);

  /// After a pause, or when the calls are switched on mid-round, the next
  /// call waits this long so it does not land on the athlete at once.
  static const resumeDelay = Duration(milliseconds: 1500);

  /// A call this far overdue (the app was away) is dropped, not blurted.
  static const maxLate = Duration(seconds: 2);

  /// The most moves in one call: calls are short on purpose.
  static const maxMoves = 3;

  /// The share of a draw a high kick gets: it is called sparingly.
  static const _rarity = {'high_kick': 0.3};

  late Duration _nextAt;
  bool _done = false;
  List<String> _last = const [];

  /// When the next call is due, as time into the stage.
  Duration get nextAt => _nextAt;

  /// Whether the round has no more calls in it.
  bool get isDone => _done;

  /// The athlete came back from a pause at [elapsed] into the stage.
  void resume(Duration elapsed) {
    final earliest = elapsed + resumeDelay;
    if (_nextAt < earliest) _nextAt = earliest;
  }

  /// The call due at [elapsed] into a stage that is [length] long, or null.
  /// With [busy] (the last call is still being said) nothing is called, so
  /// calls never overlap.
  StrikeCall? poll({
    required Duration elapsed,
    required Duration length,
    bool busy = false,
  }) {
    if (_done || busy || elapsed < _nextAt) return null;
    if (elapsed - _nextAt > maxLate) {
      _nextAt = elapsed + resumeDelay;
      return null;
    }
    var call = _draw();
    final latest = length - tail;
    if (elapsed + call.speech > latest) {
      // A long call does not fit; a single move might.
      call = StrikeCall([_single(call.commands.first)]);
      if (elapsed + call.speech > latest) {
        _done = true;
        return null;
      }
    }
    _last = [for (final c in call.commands) c.id];
    _nextAt = elapsed + call.speech + gap(call.commands);
    return call;
  }

  // -- Choosing --------------------------------------------------------------

  /// How many moves a call has, as chances out of 100 for one, two and three,
  /// by level: beginners hear short calls, competitors longer ones.
  static List<int> _lengthOdds(ExperienceLevel level) => switch (level) {
        ExperienceLevel.beginner => const [60, 40, 0],
        ExperienceLevel.intermediate => const [35, 45, 20],
        ExperienceLevel.advanced => const [20, 45, 35],
        ExperienceLevel.competitor => const [15, 40, 45],
      };

  StrikeCall _draw() {
    List<ReactionCommand> combo = const [];
    // Never the same call twice in a row (when there is any choice).
    for (var tries = 0; tries < 6; tries++) {
      combo = _combo();
      final ids = [for (final c in combo) c.id];
      if (plan.pool.length < 2 || ids.join(' ') != _last.join(' ')) break;
    }
    return StrikeCall(combo);
  }

  /// [first] as a call of its own, unless that repeats the last call.
  ReactionCommand _single(ReactionCommand first) {
    if (_last.length != 1 || _last.first != first.id) return first;
    return plan.pool.firstWhere((c) => c.id != first.id, orElse: () => first);
  }

  List<ReactionCommand> _combo() {
    final odds = _lengthOdds(plan.level);
    final roll = _random.nextInt(100);
    var size = roll < odds[0]
        ? 1
        : roll < odds[0] + odds[1]
            ? 2
            : maxMoves;
    size = min(size, plan.pool.length);
    final left = [...plan.pool];
    final combo = <ReactionCommand>[];
    while (combo.length < size) {
      final pick = _pickWeighted(left);
      left.remove(pick);
      combo.add(pick);
    }
    return combo;
  }

  ReactionCommand _pickWeighted(List<ReactionCommand> from) {
    double weight(ReactionCommand c) => _rarity[c.id] ?? 1;
    var roll = _random.nextDouble() * from.fold(0.0, (s, c) => s + weight(c));
    for (final c in from) {
      roll -= weight(c);
      if (roll < 0) return c;
    }
    return from.last;
  }

  // -- Pace ------------------------------------------------------------------

  /// The silence after [combo] has been said: the time the moves take at the
  /// athlete's level, plus a jittered reaction margin, as in the Reaction
  /// drill. Slower for beginners, faster for advanced athletes and in hard
  /// intervals (the sprint pace).
  int gapMs(List<ReactionCommand> combo) {
    final level = StrikePlan.reactionLevel(plan.level);
    final pace = plan.hard ? ReactionPace.sprint : ReactionPace.steady;
    final timing = ReactionTiming.forPace(level, pace);
    final cost = combo.fold(0, (sum, c) => sum + ReactionTiming.moveCostMs(c)) +
        ReactionTiming.finishCostMs(combo.last);
    final movement = (timing.speed * cost).round();
    final skewed = pow(_random.nextDouble(), ReactionTiming.jitterSkew);
    final fraction = -timing.jitter + 2 * timing.jitter * skewed;
    final extra = _random.nextDouble() < ReactionTiming.longGapChance
        ? ReactionTiming.longGapMinMs +
            _random.nextInt(
                ReactionTiming.longGapMaxMs - ReactionTiming.longGapMinMs + 1)
        : 0;
    final gap = movement + (timing.marginMs * (1 + fraction)).round() + extra;
    return max(gap, movement + ReactionTiming.floorMarginMs);
  }

  Duration gap(List<ReactionCommand> combo) =>
      Duration(milliseconds: gapMs(combo));
}
