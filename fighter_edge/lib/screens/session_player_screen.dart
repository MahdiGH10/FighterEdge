import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../billing/subscription.dart';
import '../controllers/auth_controller.dart';
import '../features/training_plan/domain/models/discipline.dart';
import '../features/training_plan/domain/models/experience_level.dart';
import '../features/training_plan/domain/models/planned_session.dart';
import '../features/training_plan/domain/models/session_template.dart';
import '../features/training_plan/presentation/plan_controller.dart';
import '../features/training_plan/presentation/plan_labels.dart';
import '../features/training_plan/presentation/session_cue_labels.dart';
import '../l10n/gen/app_localizations.dart';
import '../state/app_state.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import '../training/corner_cues.dart';
import '../training/drills/drill.dart';
import '../training/drills/drill_catalog.dart';
import '../training/reaction/coach_voice.dart';
import '../training/reaction/coach_voice_choice.dart';
import '../training/reaction/selectable_coach_voice.dart';
import '../training/session/session_player.dart';
import '../training/session/stage_callouts.dart';
import '../training/session/strike_caller.dart';
import '../widgets/poster_live.dart';
import '../widgets/poster_parts.dart';
import '../widgets/poster_type.dart';
import '../widgets/press_scale.dart';
import 'corner_cue_widgets.dart';
import 'drill_library_screen.dart';
import 'session_finish_sheet.dart';

/// Plays a planned session stage by stage, set like a fight poster that can be
/// read from two metres: one word for the phase, the clock as wide as the
/// sheet, a bar that runs out, and the one drill or cue of the stage.
///
/// Work is black on yellow, rest is yellow on black with the corner's note,
/// paused is grey, and everything keeps its place in all three ([LiveStage]).
/// In the last ten seconds of a round the clock is one large digit. The key
/// points, the call switch and what comes later are one swipe up. Every stage
/// change is felt, announced and, when a speech engine exists, called. Leaving
/// a session that is not over asks first.
///
/// The drills and cues come from the session's template; this screen never
/// invents any.
class SessionPlayerScreen extends StatefulWidget {
  const SessionPlayerScreen({super.key, required this.session});

  final PlannedSession session;

  @override
  State<SessionPlayerScreen> createState() => _SessionPlayerScreenState();
}

class _SessionPlayerScreenState extends State<SessionPlayerScreen> {
  late final SessionPlayer _player;
  Timer? _repaint;
  int _seenStage = 0;
  String _shownTime = '';

  /// The voice, kept so calls can be cut off when the screen goes.
  CoachVoice? _voice;

  /// The stage "Get ready!" was last said before (a recorded voice only).
  int _getReadyFor = -1;

  /// Calls: the caller of the current stage, if the switch is on and the
  /// stage takes calls, and which stage it belongs to.
  StrikeCaller? _caller;
  int _callerStage = -1;
  final _random = Random();

  /// Bumped to cut off a call in progress: a call that wakes up to a changed
  /// generation says nothing more.
  int _callGeneration = 0;
  bool _speaking = false;

  /// How often the clock is checked. The screen repaints when the second
  /// changes; stage changes and calls are caught within this.
  static const _tick = Duration(milliseconds: 250);

  @override
  void initState() {
    super.initState();
    _voice = _optional<CoachVoice>();
    _player = SessionPlayer(widget.session)..start();
    _repaint = Timer.periodic(_tick, (_) {
      if (!mounted) return;
      _checkStage();
      _sayGetReady();
      _callStrikes();
      final shown = _time(_player.snapshot().remaining);
      if (shown != _shownTime) setState(() {});
    });
    if (_optional<AppState>()?.calledStrikes ?? false) {
      unawaited(_voice?.prepare());
    }
    _keepAwake(true);
  }

  /// The phone lies on the floor: the screen must not lock mid-round. The same
  /// rule as the round timer, on while the clock runs.
  void _keepAwake(bool on) {
    // A plugin missing on a platform (or in tests) only costs the screen
    // staying on; never worth an error.
    unawaited((on ? WakelockPlus.enable() : WakelockPlus.disable())
        .catchError((Object _) {}));
  }

  @override
  void dispose() {
    _repaint?.cancel();
    _keepAwake(false);
    _stopCalls();
    super.dispose();
  }

  static int _seconds(Duration value) =>
      (value.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;

  /// "2:59", and "10:00" only when there are that many minutes.
  static String _time(Duration value) {
    final seconds = _seconds(value);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  /// The end of a work round, shown as one digit. Not for a warm-up, a
  /// cool-down or a rest: nobody has to finish those strong.
  static bool _lastSeconds(SessionPlayerSnapshot snapshot) {
    final stage = snapshot.stage;
    return stage != null &&
        stage.round != null &&
        !stage.isRest &&
        _seconds(snapshot.remaining) < 10;
  }

  String _stageLabel(L l, SessionStage stage) {
    if (stage.isRest) return l.sessionPlayerRest;
    return _roundLabel(l, stage);
  }

  /// "Drill round 3 of 8", also for the rest after it.
  String _roundLabel(L l, SessionStage stage) {
    final round = stage.round;
    final rounds = stage.rounds;
    final counted = round != null && rounds != null;
    return switch (stage.kind) {
      BlockKind.warmUp => l.sessionPlayerWarmUp,
      BlockKind.drillRounds => counted
          ? l.sessionPlayerDrillRoundOf(round, rounds)
          : l.sessionPlayerRoundOf(1, 1),
      BlockKind.conditioning => counted
          ? l.sessionPlayerConditioningRoundOf(round, rounds)
          : l.sessionPlayerConditioning,
      BlockKind.strength => counted
          ? l.sessionPlayerStrengthRoundOf(round, rounds)
          : l.sessionPlayerStrength,
      BlockKind.main => l.sessionPlayerMain,
      BlockKind.coolDown => l.sessionPlayerCoolDown,
      BlockKind.easyCardio => l.sessionPlayerEasyCardio,
      BlockKind.mobility => l.sessionPlayerMobility,
      BlockKind.breathing => l.sessionPlayerBreathing,
    };
  }

  /// The stage's label and what it asks for: "Drill round 3 of 8 · The Jab".
  String _stageSummary(L l, SessionStage stage) {
    final label = _stageLabel(l, stage);
    final what = _stageWhat(l, stage);
    return what == null ? label : '$label · $what';
  }

  /// The drill's title, or the title of the first cue.
  String? _stageWhat(L l, SessionStage stage) {
    final drill = _drillOf(stage);
    if (drill != null) return drill.title;
    final key = stage.cueKey;
    final text = key == null ? null : SessionCueLabels.text(l, key);
    return text == null ? null : SessionCueText.parse(text).title;
  }

  static Drill? _drillOf(SessionStage stage) {
    final id = stage.drillId;
    return id == null ? null : DrillCatalog.byId(id);
  }

  /// The corner's tone for a discipline: the nearest of the timer's styles.
  /// With no discipline the skill template is the MMA mix, so this is too.
  static String _cornerStyle(Discipline? discipline) => switch (discipline) {
        Discipline.boxing ||
        Discipline.kickboxing ||
        Discipline.muayThai =>
          'Boxing',
        Discipline.bjj => 'BJJ',
        Discipline.mma || Discipline.wrestling || null => 'MMA',
      };

  /// Felt, announced and called the moment the stage changes (the round
  /// timer's haptic switch and coach voice, and a screen reader message).
  /// A recorded voice says "Time!" and "Rest" with its own clips.
  void _checkStage() {
    final snapshot = _player.snapshot();
    if (snapshot.stageIndex == _seenStage) return;
    final stages = _player.stages;
    final from = _seenStage < stages.length ? stages[_seenStage] : null;
    _seenStage = snapshot.stageIndex;
    _stopCalls();
    final l = L.of(context);
    final stage = snapshot.stage;
    final haptics = _optional<AppState>()?.timerHaptics ?? true;
    final clips = _recordedVoice;
    final lines = clips
        ? StageCallouts.atChange(
            from: from,
            to: stage,
            gotReady: _getReadyFor == snapshot.stageIndex,
          )
        : null;
    if (stage == null) {
      _keepAwake(false);
      if (haptics) AppHaptics.success();
      _sayAll(lines ?? [l.timerCallTime]);
      _announce(l.timerAnnounceDone);
      return;
    }
    if (haptics) AppHaptics.commit();
    final round = stage.round;
    _sayAll(
      lines ??
          [
            stage.isRest
                ? l.timerCallRest
                : round != null
                    ? l.timerNextRound(round)
                    : _stageLabel(l, stage),
          ],
    );
    _announce(_stageSummary(l, stage));
  }

  /// Whether the chosen voice is one of the recorded ones.
  bool get _recordedVoice =>
      _optional<SelectableCoachVoice>()?.choice.usesClips ?? false;

  /// "Get ready!" a few seconds before work, in a recorded voice.
  void _sayGetReady() {
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    final stages = _player.stages;
    final nextIndex = snapshot.stageIndex + 1;
    if (stage == null || !snapshot.isRunning || nextIndex >= stages.length) {
      return;
    }
    if (_getReadyFor == nextIndex || !_recordedVoice) return;
    if (!StageCallouts.getReadyDue(
      stage: stage,
      next: stages[nextIndex],
      remaining: snapshot.remaining,
    )) {
      return;
    }
    _getReadyFor = nextIndex;
    _sayAll(const [CoachLines.getReady]);
  }

  /// Says [lines] one after the other, unless something cuts them off.
  void _sayAll(List<String> lines) {
    final voice = _voice;
    if (voice == null || !voice.isAvailable || lines.isEmpty) return;
    unawaited(_speak(voice, lines));
  }

  Future<void> _speak(CoachVoice voice, List<String> lines) async {
    final generation = ++_callGeneration;
    _speaking = false;
    for (final line in lines) {
      if (generation != _callGeneration) return;
      await voice.say(line);
    }
  }

  // -- Called strikes --------------------------------------------------------

  /// The calls the stage takes, or null: this stage's drill (or the
  /// conditioning mix), cut down to what the discipline does.
  StrikePlan? _strikePlan(SessionStage stage) => StrikePlan.forStage(
        stage,
        discipline: widget.session.discipline,
        level: _optional<PlanController>()?.inputs?.level ??
            ExperienceLevel.intermediate,
        intensity: widget.session.intensity,
      );

  /// Calls what is due: one move or a short run of them, in the chosen voice.
  void _callStrikes() {
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    final voice = _voice;
    final on = _optional<AppState>()?.calledStrikes ?? false;
    if (!on || stage == null || voice == null || !voice.isAvailable) {
      _caller = null;
      _callerStage = -1;
      return;
    }
    if (!snapshot.isRunning) return;
    final into = stage.length - snapshot.remaining;
    if (_callerStage != snapshot.stageIndex) {
      _callerStage = snapshot.stageIndex;
      final plan = _strikePlan(stage);
      _caller = plan == null
          ? null
          : StrikeCaller(plan, random: _random, elapsed: into);
    }
    final call = _caller?.poll(
      elapsed: into,
      length: stage.length,
      busy: _speaking,
    );
    if (call != null) unawaited(_call(voice, call));
  }

  Future<void> _call(CoachVoice voice, StrikeCall call) async {
    final generation = ++_callGeneration;
    _speaking = true;
    try {
      for (final line in call.lines) {
        if (generation != _callGeneration) return;
        await voice.say(line);
      }
    } finally {
      if (generation == _callGeneration) _speaking = false;
    }
  }

  /// Cuts off a call in progress and any still due. Safe to call at any time.
  void _stopCalls() {
    _callGeneration++;
    if (_speaking) unawaited(_voice?.stop());
    _speaking = false;
  }

  /// Put the athlete back in the round after a pause.
  void _resumeCalls() {
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    if (stage == null) return;
    _caller?.resume(stage.length - snapshot.remaining);
  }

  void _toggleCalledStrikes(bool on) {
    unawaited(_optional<AppState>()?.setCalledStrikes(on));
    if (on) {
      unawaited(_voice?.prepare());
    } else {
      _stopCalls();
      _caller = null;
      _callerStage = -1;
    }
  }

  void _announce(String message) {
    unawaited(SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ));
  }

  /// A missing provider (a test, a preview) only means that cue is skipped.
  T? _optional<T>() {
    try {
      return Provider.of<T>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Work rounds that ran in full, from the time actually spent (a skipped
  /// stage is not counted). Null when the session has no rounds.
  int? _roundsDone() {
    final spent = _player.activeElapsed;
    var end = Duration.zero;
    var done = 0;
    var any = false;
    for (final stage in _player.stages) {
      end += stage.length;
      if (stage.round == null || stage.isRest) continue;
      any = true;
      if (end <= spent) done++;
    }
    return any ? done : null;
  }

  Future<void> _finish() async {
    _player.pause();
    _keepAwake(false);
    _stopCalls();
    setState(() {});
    final spent = _player.activeElapsed;
    final saved = await showSessionFinishSheet(
      context,
      session: widget.session,
      elapsed: spent >= const Duration(minutes: 1) ? spent : null,
      rounds: _roundsDone(),
    );
    if (!mounted || !saved) return;
    Navigator.pop(context);
  }

  /// A glove on the X or a sweaty swipe must not throw the session away: the
  /// clock stops and the player asks. Staying puts it back as it was.
  Future<void> _confirmLeave() async {
    final running = _player.isRunning;
    if (running) _setRunning(false);
    final l = L.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.sessionPlayerLeaveTitle),
        content: Text(l.sessionPlayerLeaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.reactionLeaveStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.reactionLeaveConfirm),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (leave ?? false) {
      Navigator.of(context).pop();
    } else if (running) {
      _setRunning(true);
    }
  }

  void _skip() {
    _player.skipStage();
    _checkStage();
    setState(() {});
  }

  void _setRunning(bool run) {
    if (run) {
      _player.start();
      _resumeCalls();
    } else {
      _player.pause();
      _stopCalls();
    }
    _keepAwake(run);
    setState(() {});
  }

  /// Whether the switch for called strikes shows: the stage (or, in a rest,
  /// the round coming) takes calls, and there is a voice to hear them.
  bool _offersCalls(SessionStage stage) =>
      (_voice?.isAvailable ?? false) && _strikePlan(stage) != null;

  /// The stage after a rest, the one to get ready for.
  SessionStage? _nextOf(SessionPlayerSnapshot snapshot) {
    final index = snapshot.stageIndex + 1;
    return (snapshot.stage?.isRest ?? false) && index < _player.stages.length
        ? _player.stages[index]
        : null;
  }

  /// Whether a corner speaks in this rest. Not in a strength circuit.
  static bool _hasCorner(SessionStage stage) =>
      stage.isRest &&
      stage.round != null &&
      stage.rounds != null &&
      (stage.kind == BlockKind.drillRounds ||
          stage.kind == BlockKind.conditioning);

  /// What to do in [stage]: a name and the lines that say how. The drill and
  /// its key points, or the cues of the template; a stage with neither is
  /// named by its session.
  _Task _taskOf(L l, SessionStage stage) {
    if (_drillOf(stage) case final drill?) {
      return _Task(drill.title, drill.keyPoints.take(keyPointCount).toList(),
          drill: drill);
    }
    for (final key in stage.cueKeys) {
      if (SessionCueLabels.text(l, key) case final text?) {
        final cue = SessionCueText.parse(text);
        // "Easy cardio" is already the word at the top.
        return _Task(cue.title == _roundLabel(l, stage) ? null : cue.title,
            [if (cue.body.isNotEmpty) cue.body]);
      }
    }
    return _Task(PlanLabels.title(l, widget.session), const []);
  }

  /// The part of the sheet under the time bar.
  LiveBody _body(BuildContext context, L l, SessionPlayerSnapshot snapshot,
      SessionStage stage, double width, double room) {
    final next = _nextOf(snapshot);
    final shown = next ?? stage;
    final task = _taskOf(l, shown);
    const gap = SizedBox(height: Insets.lg);
    final others = _otherCues(l, shown);
    final comingUp = _upcoming(l, snapshot);
    final below = [
      for (final line in task.lines.skip(1)) _Line(line, above: Insets.md),
      for (final cue in others) _OtherCue(cue),
      if (_offersCalls(shown))
        _CallStrikesSwitch(
          value: context.watch<AppState>().calledStrikes,
          onChanged: _toggleCalledStrikes,
        ),
      _ComingUp(comingUp.first),
      for (final line in comingUp.skip(1)) _Quiet(line),
      const SizedBox(height: Insets.lg),
    ];

    if (next == null) {
      final head = _TaskHead.fit(context, task, width, room);
      var end = head.stops.last;
      return LiveBody(
        stops: head.stops,
        extras: [
          for (final line in task.lines.skip(1))
            end += _Line(line, above: Insets.md).heightOf(context, width),
          for (final cue in others)
            end += _OtherCue(cue).heightOf(context, width),
          if (_offersCalls(shown))
            end += _CallStrikesSwitch.heightOf(context, width),
          end + _ComingUp.heightOf(context, width, comingUp.first),
        ],
        children: [head, ...below],
      );
    }

    // From 140% text on, what is next scrolls right under the note.
    final nextUp = AppAccessibility.isLargeText(context)
        ? LiveNextUp(l.sessionPlayerNextUp(_stageSummary(l, next)),
            key: _nextUpKey)
        : null;
    final preview = _TaskNote(task);
    if (_hasCorner(stage) &&
        context.watch<AuthController>().allows(Feature.cornerCoach)) {
      final cue = CornerCues.forRest(
        style: _cornerStyle(widget.session.discipline),
        upcomingRound: stage.round! + 1,
        rounds: stage.rounds!,
      );
      return LiveBody(
        stops: CornerNote.stopsOf(context, cue, width),
        children: [
          CornerNote(cue: cue),
          if (nextUp != null) ...[gap, nextUp],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Insets.lg),
            child: PosterRule(),
          ),
          preview,
          ...below,
        ],
      );
    }
    final stops = preview.stopsOf(context, width);
    return LiveBody(
      stops: stops,
      extras: [
        if (_hasCorner(stage) && nextUp == null)
          stops.last + Insets.md + CornerCueTeaser.heightOf(context, width),
      ],
      children: [
        preview,
        if (nextUp != null) ...[gap, nextUp],
        if (_hasCorner(stage)) ...[
          const SizedBox(height: Insets.md),
          const CornerCueTeaser(),
        ],
        ...below,
      ],
    );
  }

  /// A timed block has a few things to do one after the other.
  static List<SessionCueText> _otherCues(L l, SessionStage stage) => [
        if (stage.drillId == null)
          for (final key in stage.cueKeys.skip(1))
            if (SessionCueLabels.text(l, key) case final text?)
              SessionCueText.parse(text),
      ];

  /// How many of a drill's key points the player shows.
  static const int keyPointCount = 3;

  static const _nextUpKey = ValueKey('session-next-up');

  /// The next few work stages. Rests are left out, and so is the stage a
  /// rest has just announced.
  List<String> _upcoming(L l, SessionPlayerSnapshot snapshot) {
    final stages = _player.stages;
    final first =
        snapshot.stageIndex + (snapshot.stage?.isRest ?? false ? 2 : 1);
    final lines = [
      for (var index = first; index < stages.length; index++)
        if (!stages[index].isRest) _stageSummary(l, stages[index]),
    ];
    return lines.isEmpty
        ? [l.sessionPlayerFinishHint]
        : lines.take(maxComingUp).toList();
  }

  /// How many stages "Coming up" lists. A circuit has dozens.
  static const int maxComingUp = 3;

  /// The rounds of each drill, once the whole session ran: with a stage
  /// skipped the player cannot say.
  Map<String, int> _trained(L l) {
    final rounds = <String, int>{};
    if (_player.activeElapsed < _player.totalLength) return rounds;
    for (final stage in _player.stages) {
      if (stage.round == null || stage.isRest) continue;
      final name = _stageWhat(l, stage);
      if (name != null) rounds[name] = (rounds[name] ?? 0) + 1;
    }
    return rounds;
  }

  static PosterInk _inkFor(SessionPlayerSnapshot snapshot) {
    if (snapshot.isDone) return PosterInk.wall;
    if (!snapshot.isRunning) return PosterInk.paused;
    return snapshot.stage!.isRest ? PosterInk.rest : PosterInk.work;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final snapshot = _player.snapshot();
    _shownTime = _time(snapshot.remaining);
    final stage = snapshot.stage;
    final total = _player.totalLength.inMicroseconds;
    final progress = total == 0
        ? 0.0
        : (snapshot.elapsed.inMicroseconds / total).clamp(0.0, 1.0);
    final compact = PosterMetrics.of(context).compact;
    return PopScope(
      canPop: snapshot.isDone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: LiveSheet(
        ink: _inkFor(snapshot),
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LiveHeader(
              closeLabel: l.sessionPlayerClose,
              onClose: () => unawaited(Navigator.maybePop(context)),
              // The finished session has its Finish at the foot instead.
              actionLabel: snapshot.isDone ? null : l.sessionPlayerFinish,
              onAction: _finish,
            ),
            LiveStrip(
              key: const ValueKey('session-progress'),
              progress: progress,
              label: l.sessionPlayerProgress,
            ),
            SizedBox(height: compact ? Insets.sm : Insets.lg),
          ],
        ),
        footLabel: snapshot.isDone
            ? l.sessionPlayerFinish
            : snapshot.isRunning
                ? l.sessionPlayerPause
                : l.sessionPlayerResume,
        onFoot:
            snapshot.isDone ? _finish : () => _setRunning(!snapshot.isRunning),
        child: stage == null
            ? _Done(
                time: _time(_player.activeElapsed),
                rounds: _roundsDone() ?? 0,
                trained: _trained(l),
              )
            : _live(l, snapshot, stage),
      ),
    );
  }

  Widget _live(L l, SessionPlayerSnapshot snapshot, SessionStage stage) {
    final paused = !snapshot.isRunning;
    final seconds = _seconds(snapshot.remaining);
    final last = _lastSeconds(snapshot);
    final timeLeft = l.sessionPlayerTimeLeft(_shownTime);
    final next = _nextOf(snapshot);
    final haptics = _optional<AppState>()?.timerHaptics ?? true;
    return LiveStage(
      id: snapshot.stageIndex,
      phase: paused
          ? l.sessionPlayerStatusPaused
          : stage.round != null && !stage.isRest
              ? l.timerWork
              : _stageLabel(l, stage),
      // While paused the big word is "Paused", so this line says what was.
      round: paused
          ? _stageLabel(l, stage)
          : stage.round != null
              ? _roundLabel(l, stage)
              : l.planSessionMinutes(stage.length.inMinutes),
      skipLabel: l.sessionPlayerSkip,
      onSkip: _skip,
      // The change of stage is felt; with that switched off, the tap is.
      skipHaptic: haptics ? null : AppHaptics.tap,
      time: _shownTime,
      longest: _time(stage.length),
      timeLabel: last
          ? [
              if (!paused) l.timerWork,
              _stageSummary(l, stage),
              timeLeft,
            ].join('. ')
          : timeLeft,
      left: seconds / (last ? 10 : _seconds(stage.length)),
      lastDigit: last ? seconds : null,
      isRest: stage.isRest,
      nextUp: next == null || AppAccessibility.isLargeText(context)
          ? null
          : l.sessionPlayerNextUp(_stageSummary(l, next)),
      nextUpKey: _nextUpKey,
      body: (context, width, room) =>
          _body(context, l, snapshot, stage, width, room),
    );
  }
}

/// What to do in a stage: its name and the lines that say how.
@immutable
class _Task {
  const _Task(this.title, this.lines, {this.drill});

  /// Null when the phase word says it already.
  final String? title;
  final List<String> lines;

  /// Set when the title opens a drill of the library.
  final Drill? drill;
}

/// The title of a stage and its first how-to line, set for reading from two
/// metres. A drill's title opens the drill, as in the library.
class _TaskHead extends StatelessWidget {
  const _TaskHead._(this.task, this.squeeze, this.stops);

  /// The title gives way in size before a line of the how-to has to scroll.
  factory _TaskHead.fit(
      BuildContext context, _Task task, double width, double room) {
    final opens = task.drill != null;
    final line = task.lines.firstOrNull;
    final name = task.title;
    if (name == null) {
      final note =
          PosterText.of(context, line ?? '', _alone(context, null), width);
      return _TaskHead._(task, 0, note.stops(0));
    }
    final text = line == null
        ? null
        : PosterText.of(context, line, PosterType.cue(), width);
    final squeeze = room - Insets.md - (text?.height ?? 0);
    final title = PosterTitle.fit(context, name, opens ? width - _caret : width,
            squeeze: squeeze)
        .height;
    const gap = Insets.md;
    return _TaskHead._(
        task, squeeze, text == null ? [title] : text.stops(title + gap));
  }

  final _Task task;
  final double squeeze;

  /// See [LiveBody.stops].
  final List<double> stops;

  static const double _caret = IconSizes.statusGlyph + Insets.sm;

  /// The empty right edge of the caret in its glyph box.
  static const double _caretEdge = .27;

  /// A how-to with no title over it takes the title's place.
  static TextStyle _alone(BuildContext context, Color? color) =>
      PosterType.corner(
          color: color, compact: PosterMetrics.of(context).compact);

  @override
  Widget build(BuildContext context) {
    final name = task.title;
    if (name == null) {
      return Text(task.lines.firstOrNull ?? '',
          style: _alone(context, PosterInk.of(context).text));
    }
    final title = PosterTitle(name, squeeze: squeeze, header: false);
    final drill = task.drill;
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (drill == null)
          title
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: title),
              const SizedBox(width: Insets.sm),
              Transform.translate(
                offset: const Offset(IconSizes.statusGlyph * _caretEdge, 0),
                child: Icon(AppIcons.caretRight,
                    size: IconSizes.statusGlyph,
                    color: PosterInk.of(context).display),
              ),
            ],
          ),
        if (task.lines.firstOrNull case final line?)
          _Line(line, above: Insets.md),
      ],
    );
    return drill == null ? head : _DrillButton(drill: drill, child: head);
  }
}

/// Opens the drill as in the library. The name and its how-to are one target.
class _DrillButton extends StatelessWidget {
  const _DrillButton({required this.drill, required this.child});

  final Drill drill;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        hint: L.of(context).sessionPlayerOpenDrill(drill.title),
        child: PressScale(
          key: const ValueKey('session-drill-card'),
          onTap: () => unawaited(showDrillDetailSheet(context, drill)),
          focusBorderRadius: BorderRadius.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget),
            child: child,
          ),
        ),
      );
}

/// The coming round in a rest, for whoever has no corner: its name and the
/// first thing to get right.
class _TaskNote extends StatelessWidget {
  const _TaskNote(this.task);

  final _Task task;

  List<double> stopsOf(BuildContext context, double width) =>
      LiveNote.stopsOf(context, width,
          label: _label(context), note: task.lines.firstOrNull ?? '');

  String _label(BuildContext context) =>
      task.title ?? L.of(context).sessionPlayerComingUp;

  @override
  Widget build(BuildContext context) {
    final drill = task.drill;
    final note = LiveNote(
      label: _label(context),
      note: task.lines.firstOrNull ?? '',
      opens: drill != null,
    );
    return drill == null ? note : _DrillButton(drill: drill, child: note);
  }
}

/// The session is over: the time that was trained and the rounds that were
/// finished, in place of the clock.
class _Done extends StatelessWidget {
  const _Done({
    required this.time,
    required this.rounds,
    required this.trained,
  });

  final String time;
  final int rounds;

  /// How many of them went to each drill.
  final Map<String, int> trained;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    final media = MediaQuery.of(context);
    final metrics = PosterMetrics.of(context);
    final gap = SizedBox(height: metrics.compact ? Insets.md : Insets.lg);
    final hint = Padding(
      padding: const EdgeInsets.only(bottom: Insets.lg),
      child: Text(l.sessionPlayerFinishHint,
          style: PosterType.next(color: ink.text)),
    );
    final large = AppAccessibility.isLargeText(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: FitLine(l.sessionPlayerDone,
                        size: metrics.title, grow: 1),
                  ),
                  gap,
                  const PosterRule.heavy(),
                  gap,
                  Text(l.sessionPlayerTimeTrained,
                      style: PosterType.strong(color: ink.text)),
                  const SizedBox(height: Insets.sm),
                  PosterClock(
                    time: time,
                    longest: time,
                    tallest: (media.size.height - media.padding.vertical) *
                        PosterTokens.clockShare,
                  ),
                  gap,
                  const PosterRule.heavy(),
                  gap,
                  if (rounds > 0) ...[
                    PosterTitle(l.dashboardRounds(rounds), header: false),
                    const SizedBox(height: Insets.sm),
                    MinutesTable(entries: [
                      for (final MapEntry(:key, :value) in trained.entries)
                        MinutesEntry(l.dashboardRounds(value), key),
                    ]),
                    gap,
                  ],
                  if (large) hint,
                ],
              ),
            ),
          ),
          if (!large) hint,
        ],
      ),
    );
  }
}

/// How to do it, in words large enough to read standing up.
class _Line extends StatelessWidget {
  const _Line(this.text, {this.above = Insets.none});

  final String text;
  final double above;

  double heightOf(BuildContext context, double width) =>
      above + PosterText.of(context, text, PosterType.cue(), width).height;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: above),
        child: Text(text,
            style: PosterType.cue(color: PosterInk.of(context).text)),
      );
}

/// The second and later things to do in a timed block.
class _OtherCue extends StatelessWidget {
  const _OtherCue(this.cue);

  final SessionCueText cue;

  double heightOf(BuildContext context, double width) =>
      Insets.lg +
      PosterText.of(context, cue.title, PosterType.next(), width).height +
      (cue.body.isEmpty ? 0 : _Line(cue.body).heightOf(context, width));

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(cue.title),
            if (cue.body.isNotEmpty) _Line(cue.body),
          ],
        ),
      );
}

/// "Coming up" and its first line.
class _ComingUp extends StatelessWidget {
  const _ComingUp(this.first);

  final String first;

  static double heightOf(BuildContext context, double width, String first) =>
      Insets.lg +
      PosterTokens.rule +
      Insets.md +
      PosterText.of(context, L.of(context).sessionPlayerComingUp,
              PosterType.next(), width)
          .height +
      2 * Insets.xs +
      PosterText.of(context, first, PosterType.body(), width).height;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PosterRule(),
            const SizedBox(height: Insets.md),
            _Heading(L.of(context).sessionPlayerComingUp),
            _Quiet(first),
          ],
        ),
      );
}

/// A line of "Coming up".
class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.xs),
        child: Text(text,
            style: PosterType.body(color: PosterInk.of(context).text)),
      );
}

/// The name of a part below the first view.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: PosterType.next(color: PosterInk.of(context).display));
}

/// The opt-in for called strikes, off until chosen.
class _CallStrikesSwitch extends StatelessWidget {
  const _CallStrikesSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  static double heightOf(BuildContext context, double width) {
    final l = L.of(context);
    // The switch with its gap; the words get the rest.
    final room = width - _switchWidth - Insets.md;
    final words = PosterText.of(
                context, l.sessionPlayerCallStrikes, PosterType.strong(), room)
            .height +
        PosterText.of(context, l.sessionPlayerCallStrikesHint,
                PosterType.secondary(), room)
            .height;
    return 2 * Insets.lg +
        PosterTokens.rule +
        Insets.md +
        (words < AppAccessibility.minTouchTarget
            ? AppAccessibility.minTouchTarget
            : words);
  }

  static const double _switchWidth = 60;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    return Column(
      key: const ValueKey('session-call-strikes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.lg),
        const PosterRule(),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.sessionPlayerCallStrikes,
                      style: PosterType.strong(color: ink.text)),
                  Text(l.sessionPlayerCallStrikesHint,
                      style: PosterType.secondary(color: ink.soft)),
                ],
              ),
            ),
            const SizedBox(width: Insets.md),
            PosterSwitch(
              label: l.sessionPlayerCallStrikes,
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
        // Never within reach of a glove that goes for Pause.
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}
