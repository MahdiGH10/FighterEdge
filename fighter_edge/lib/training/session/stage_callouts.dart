/// What a recorded corner voice says as a planned session changes stage:
/// "Get ready!" a moment before work, "Time!" when work ends and "Rest" when
/// the rest starts, the same clips as the Reaction drill.
///
/// Pure Dart. A phone voice keeps the session's own spoken lines; these are
/// only for the recorded voices.
library;

import '../reaction/coach_voice_choice.dart';
import 'session_player.dart';

abstract final class StageCallouts {
  /// "Get ready!" comes this long before a work stage.
  static const getReadyLead = Duration(seconds: 3);

  /// A work stage is one round of work: a drill, conditioning, or a circuit.
  static bool isWork(SessionStage? stage) =>
      stage != null && !stage.isRest && stage.round != null;

  /// Whether "Get ready!" is due: [stage] is a rest or a timed block that is
  /// about to give way to a work stage, with [remaining] at the lead. A
  /// work stage never says it (that would talk over its own last calls), and
  /// a stage too short to fit it is skipped.
  static bool getReadyDue({
    required SessionStage stage,
    required SessionStage? next,
    required Duration remaining,
  }) =>
      isWork(next) &&
      !isWork(stage) &&
      stage.length >= getReadyLead * 2 &&
      remaining > Duration.zero &&
      remaining <= getReadyLead;

  /// The lines to say when the session goes from [from] to [to], or null to
  /// leave it to the session's usual spoken line. [gotReady] says "Get
  /// ready!" already came before [to].
  static List<String>? atChange({
    required SessionStage? from,
    required SessionStage? to,
    required bool gotReady,
  }) {
    if (isWork(from)) {
      return [CoachLines.time, if (to?.isRest ?? false) CoachLines.rest];
    }
    if (to == null) return [CoachLines.time];
    if (to.isRest) return [CoachLines.rest];
    if (isWork(to) && gotReady) return const [];
    return null;
  }
}
