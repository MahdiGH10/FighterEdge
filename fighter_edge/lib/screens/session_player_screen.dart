import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../billing/subscription.dart';
import '../controllers/auth_controller.dart';
import '../features/training_plan/domain/models/discipline.dart';
import '../features/training_plan/domain/models/experience_level.dart';
import '../features/training_plan/domain/models/planned_session.dart';
import '../features/training_plan/domain/models/session_template.dart';
import '../features/training_plan/presentation/plan_controller.dart';
import '../features/training_plan/presentation/session_cue_labels.dart';
import '../l10n/gen/app_localizations.dart';
import '../state/app_state.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/mat_theme.dart';
import '../training/corner_cues.dart';
import '../training/drills/drill.dart';
import '../training/drills/drill_catalog.dart';
import '../training/reaction/coach_voice.dart';
import '../training/reaction/coach_voice_choice.dart';
import '../training/reaction/selectable_coach_voice.dart';
import '../training/session/session_player.dart';
import '../training/session/stage_callouts.dart';
import '../training/session/strike_caller.dart';
import '../widgets/mat_clock.dart';
import '../widgets/mat_floor.dart';
import '../widgets/primary_button.dart';
import '../widgets/press_scale.dart';
import 'corner_cue_widgets.dart';
import 'drill_library_screen.dart';
import 'session_finish_sheet.dart';

/// Plays a planned session stage by stage. The stage lies on the screen as a
/// floor of mats that go dark as its time runs out; under it the phase word,
/// the clock and one cue, all readable from the floor two metres away. Work is
/// green ground, a rest is pale ground with the corner's note, and the last
/// ten seconds of a round are the red edge of the mat. Every stage change is
/// felt, announced and, when a speech engine exists, called.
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
  int _shownSeconds = -1;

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
      final shown = _seconds(_player.snapshot().remaining);
      if (shown != _shownSeconds) setState(() {});
    });
    if (_optional<AppState>()?.calledStrikes ?? false) {
      unawaited(_voice?.prepare());
    }
    _keepAwake(true);
    AppHaptics.commit();
  }

  @override
  void dispose() {
    _repaint?.cancel();
    _keepAwake(false);
    _stopCalls();
    super.dispose();
  }

  /// Whole seconds, counting the one that has begun.
  static int _seconds(Duration value) =>
      (value.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;

  static String _time(Duration value) => MatClock.format(_seconds(value));

  String _stageLabel(L l, SessionStage stage) {
    if (stage.isRest) return l.sessionPlayerRest;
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
    _stopCalls();
    _keepAwake(false);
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

  // -- The screen ------------------------------------------------------------

  void _togglePlay(SessionPlayerSnapshot snapshot) {
    if (snapshot.isRunning) {
      _player.pause();
      _stopCalls();
      _keepAwake(false);
    } else {
      _player.start();
      _resumeCalls();
      _keepAwake(true);
    }
    AppHaptics.selection();
    setState(() {});
  }

  void _skip() {
    _player.skipStage();
    _checkStage();
    setState(() {});
  }

  void _keepAwake(bool on) {
    // As in the round timer: a plugin missing on a platform (or in tests)
    // only costs the screen staying on; never worth an error.
    unawaited((on ? WakelockPlus.enable() : WakelockPlus.disable())
        .catchError((Object _) {}));
  }

  /// The stage in one or two words, and which round it is.
  ({String word, String? line}) _phase(L l, SessionPlayerSnapshot snapshot) {
    final stage = snapshot.stage;
    if (stage == null) return (word: l.sessionPlayerDone, line: null);
    final label = _stageLabel(l, stage);
    if (!snapshot.isRunning) {
      return (word: l.sessionPlayerStatusPaused, line: label);
    }
    if (stage.isRest || stage.round == null) return (word: label, line: null);
    return (word: l.sessionPlayerWork, line: label);
  }

  /// How many stages "Coming up" lists. A circuit has dozens.
  static const int maxComingUp = 3;

  /// What scrolls under the clock. Its first screenful is the one thing to
  /// know now: the drill, the cue, or in a rest the corner's note and what is
  /// next. The key points and the stages to come follow below it.
  Widget _cues(
    L l,
    SessionPlayerSnapshot snapshot,
    SessionStage stage,
    MatField field, {
    required double fold,
    required bool small,
  }) {
    final next = stage.isRest && snapshot.stageIndex + 1 < _player.stages.length
        ? _player.stages[snapshot.stageIndex + 1]
        : null;
    final shown = next ?? stage;
    final drill = _drillOf(shown);
    final cues = <SessionCueText>[
      for (final key in shown.cueKeys)
        if (SessionCueLabels.text(l, key) case final text?)
          SessionCueText.parse(text),
    ];
    final cornerStage = stage.isRest &&
        stage.round != null &&
        stage.rounds != null &&
        (stage.kind == BlockKind.drillRounds ||
            stage.kind == BlockKind.conditioning);
    return SingleChildScrollView(
      // Every stage starts at its own cue, not where the last one was left.
      key: ValueKey('session-cues-${snapshot.stageIndex}'),
      padding: const EdgeInsets.symmetric(horizontal: MatSizes.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (next != null) ...[
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: fold),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cornerStage) ...[
                    if (context
                        .watch<AuthController>()
                        .allows(Feature.cornerCoach))
                      CornerNote(
                        key: ValueKey('session-corner-${stage.round}'),
                        cue: CornerCues.forRest(
                          style: _cornerStyle(widget.session.discipline),
                          upcomingRound: stage.round! + 1,
                          rounds: stage.rounds!,
                        ),
                        small: small,
                      )
                    else
                      const CornerNoteTeaser(),
                    const SizedBox(height: Insets.sm),
                  ],
                  Text(
                    l.sessionPlayerNextUp(_stageSummary(l, next)),
                    key: const ValueKey('session-next-up'),
                    style: MatType.body(color: field.soft, strong: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.xl),
          ],
          if (drill != null)
            _DrillCue(drill: drill, fold: next == null ? fold : 0),
          for (final (index, cue) in cues.indexed)
            _CueBlock(
              cue: cue,
              // The first cue fills the first screenful.
              fold: next == null && index == 0 ? fold : 0,
              // Exercises of a round are named; a block is also explained.
              titleOnly: stage.round != null,
            ),
          if (_offersCalls(shown)) ...[
            const SizedBox(height: Insets.md),
            _CallStrikesSwitch(
              value: context.watch<AppState>().calledStrikes,
              onChanged: _toggleCalledStrikes,
            ),
          ],
          if (drill == null && cues.isEmpty) SizedBox(height: fold),
          ..._comingUp(l, snapshot, field),
          const SizedBox(height: Insets.xl),
        ],
      ),
    );
  }

  /// Whether the switch for called strikes shows: the stage (or, in a rest,
  /// the round coming) takes calls, and there is a voice to hear them.
  bool _offersCalls(SessionStage stage) =>
      (_voice?.isAvailable ?? false) && _strikePlan(stage) != null;

  /// The next few work stages. Rests are left out, and so is the stage a
  /// rest has just announced.
  List<Widget> _comingUp(L l, SessionPlayerSnapshot snapshot, MatField field) {
    final stages = _player.stages;
    final first =
        snapshot.stageIndex + (snapshot.stage?.isRest ?? false ? 2 : 1);
    final upcoming = [
      for (var index = first; index < stages.length; index++)
        if (!stages[index].isRest) stages[index],
    ];
    return [
      const SizedBox(height: Insets.xl),
      Text(l.sessionPlayerComingUp, style: MatType.section(color: field.ink)),
      const SizedBox(height: Insets.xs),
      for (final upcomingStage in upcoming.take(maxComingUp))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Insets.xs),
          child: Text(
            _stageSummary(l, upcomingStage),
            style: MatType.body(color: field.soft),
          ),
        ),
      if (upcoming.isEmpty)
        Text(
          l.sessionPlayerFinishHint,
          style: MatType.body(color: field.soft),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    _shownSeconds = _seconds(snapshot.remaining);
    final field = stage != null && !snapshot.isRunning
        ? MatField.paused
        : stage != null && stage.isRest
            ? MatField.rest
            : MatField.floor;
    // The danger zone: a work round has less than ten seconds left.
    final lastTen = stage != null &&
        stage.round != null &&
        !stage.isRest &&
        _shownSeconds < StageMats.lastTen.count;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: field.overlay,
      child: Scaffold(
        backgroundColor: field.ground,
        body: MatGround(
          field: field,
          child: Stack(
            children: [
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) => stage == null
                      ? _doneBody(context, box, snapshot)
                      : _stageBody(context, box, snapshot, stage, field,
                          lastTen: lastTen),
                ),
              ),
              if (lastTen && snapshot.isRunning)
                const Positioned.fill(child: _DangerZone()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(L l, MatField field, {bool finish = true}) => Row(
        children: [
          const SizedBox(width: MatSizes.margin - Insets.md),
          _CloseAction(
            label: l.sessionPlayerClose,
            color: field.ink,
            onTap: () => Navigator.pop(context),
          ),
          const Spacer(),
          if (finish)
            _QuietAction(
              label: l.sessionPlayerFinish,
              color: field.ink,
              onTap: _finish,
            ),
        ],
      );

  Widget _strip(L l, SessionPlayerSnapshot snapshot, MatField field) {
    final total = _player.totalLength.inMicroseconds;
    return _SessionStrip(
      progress: total == 0
          ? 0.0
          : (snapshot.elapsed.inMicroseconds / total).clamp(0.0, 1.0),
      label: l.sessionPlayerProgress,
      field: field,
    );
  }

  /// Everything but the cues stands still, so the clock is always in the same
  /// place. The floor gives way first when text is large or the phone small.
  Widget _stageBody(
    BuildContext context,
    BoxConstraints box,
    SessionPlayerSnapshot snapshot,
    SessionStage stage,
    MatField field, {
    required bool lastTen,
  }) {
    final l = L.of(context);
    final small = MediaQuery.sizeOf(context).height < MatSizes.smallScreen;
    final metrics = small ? _PlayerMetrics.small : _PlayerMetrics.regular;
    // Inside the danger zone everything moves in a little, clear of the line.
    final margin = lastTen && snapshot.isRunning
        ? MatSizes.margin + Insets.sm
        : MatSizes.margin;
    final width = box.maxWidth - 2 * margin;
    final phase = _phase(l, snapshot);

    final skipStyle = MatType.row(strong: true);
    final skipWidth = max(
      _PlayerMetrics.skipWidth,
      MatMeasure.width(context, l.sessionPlayerSkip, skipStyle) + 2 * Insets.md,
    );
    final wordWidth = width - skipWidth - Insets.md;
    final large = AppAccessibility.isLargeText(context);
    final head = _PhaseHead.measure(
      context,
      word: phase.word,
      line: phase.line,
      wordSize: metrics.phaseSize,
      wordWidth: wordWidth,
      // Large text: the round goes under the word and Skip, on the full width.
      lineWidth: large ? width : wordWidth,
      lineBelow: large,
    );

    // The clock takes the width it is given; the size belongs to the stage's
    // full length, so it never changes while the stage runs.
    final long = _seconds(stage.length) >= 600;
    final digits = long ? 4 : 3;
    final byWidth = width /
        (digits * MatType.digitWidth +
            MatType.colonWidth -
            2 * MatType.digitBearing) *
        _PlayerMetrics.clockFill;
    final around = _PlayerMetrics.header +
        MatSizes.strip +
        MatSizes.seam +
        metrics.floorGap +
        head.height +
        metrics.clockGap +
        metrics.cueGap(rest: stage.isRest) +
        metrics.pauseGap +
        metrics.pause +
        metrics.bottom;
    // The last seconds leave room for their ten mats, however large the text.
    final clockSize = lastTen
        ? min(
            metrics.lastTenSize,
            (box.maxHeight - around - _PlayerMetrics.restFloorLarge) /
                MatType.digitHeight)
        : min(byWidth, long ? metrics.longClockMax : metrics.clockMax);
    // A label at 200% keeps Pause at its full height; the floor pays for it.
    final fixed = around +
        clockSize * MatType.digitHeight +
        (lastTen && large ? Insets.md : 0);
    final wanted = large
        ? (stage.isRest
            ? _PlayerMetrics.restFloorLarge
            : _PlayerMetrics.workFloorLarge)
        : box.maxWidth * (stage.isRest ? metrics.restFloor : metrics.workFloor);
    final room = box.maxHeight -
        fixed -
        (lastTen ? 0 : (stage.isRest ? metrics.restCues : metrics.workCues));
    final floor = room.clamp(0.0, wanted);
    // The danger zone narrows the floor instead of covering its outer mats.
    final inset = lastTen && snapshot.isRunning
        ? MatSizes.dangerFrame + MatSizes.dangerLine
        : 0.0;
    // On a phone without a home indicator Pause gives up its lowest edge to
    // the frame; its top stays where the thumb knows it.
    final lift = inset == 0
        ? 0.0
        : max(
            0.0,
            inset +
                Insets.sm -
                metrics.bottom -
                MediaQuery.paddingOf(this.context).bottom);
    final gone = lastTen
        ? StageMats.lastTen.count - _shownSeconds
        : _seconds(stage.length) - _shownSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin - MatSizes.margin),
          child:
              SizedBox(height: _PlayerMetrics.header, child: _header(l, field)),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Column(
            children: [
              _strip(l, snapshot, field),
              const SizedBox(height: MatSizes.seam),
              StageFloor(
                key: ValueKey('session-floor-${snapshot.stageIndex}-$lastTen'),
                mats: lastTen ? StageMats.lastTen : StageMats.of(stage.length),
                gone: gone,
                field: field,
                // The mats of a timed block keep the colour they have on Home.
                left: field == MatField.floor && stage.round == null
                    ? MatColors.light
                    : null,
                height: floor,
              ),
            ],
          ),
        ),
        SizedBox(height: metrics.floorGap),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: _PhaseHead(
            word: phase.word,
            line: phase.line,
            layout: head,
            color: field.ink,
            skip: SizedBox(
              width: skipWidth,
              height: _PlayerMetrics.skipHeight,
              child: GhostButton(
                l.sessionPlayerSkip,
                minHeight: _PlayerMetrics.skipHeight,
                labelStyle: skipStyle,
                onPressed: _skip,
              ),
            ),
          ),
        ),
        SizedBox(height: metrics.clockGap),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: MatClock(
            seconds: _shownSeconds,
            size: clockSize,
            maxWidth: width,
            color: field.ink,
            secondsOnly: lastTen,
            label: l.sessionPlayerTimeLeft(_time(snapshot.remaining)),
          ),
        ),
        SizedBox(height: metrics.cueGap(rest: stage.isRest)),
        Expanded(
          child: lastTen
              ? const SizedBox.shrink()
              : LayoutBuilder(
                  builder: (context, region) => _cues(
                    l,
                    snapshot,
                    stage,
                    field,
                    fold: min(region.maxHeight, _PlayerMetrics.foldMax),
                    small: small,
                  ),
                ),
        ),
        SizedBox(height: metrics.pauseGap),
        Padding(
          padding:
              EdgeInsets.fromLTRB(margin, 0, margin, metrics.bottom + lift),
          child: PrimaryButton(
            snapshot.isRunning ? l.sessionPlayerPause : l.sessionPlayerResume,
            expand: true,
            minHeight: metrics.pause - lift,
            labelStyle: MatType.playerButton(),
            // Running, the button stays back; only Resume is lit.
            color: snapshot.isRunning ? MatColors.deep : MatColors.pale,
            border: snapshot.isRunning && field == MatField.floor
                ? const BorderSide(
                    color: MatColors.pale, width: MatSizes.heavyOutline)
                : BorderSide.none,
            onPressed: () => _togglePlay(snapshot),
          ),
        ),
      ],
    );
  }

  /// The whole floor is lit, and one thing is left to do.
  Widget _doneBody(
    BuildContext context,
    BoxConstraints box,
    SessionPlayerSnapshot snapshot,
  ) {
    final l = L.of(context);
    const field = MatField.floor;
    final small = MediaQuery.sizeOf(context).height < MatSizes.smallScreen;
    final metrics = small ? _PlayerMetrics.small : _PlayerMetrics.regular;
    final spent = _player.activeElapsed;
    final rounds = _roundsDone();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _PlayerMetrics.header,
          child: _header(l, field, finish: false),
        ),
        _strip(l, snapshot, field),
        const SizedBox(height: MatSizes.seam),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SessionFloor(
                blocks: widget.session.blocks,
                look: FloorLook.done,
                maxHeight: small ? MatSizes.floorMaxSmall : MatSizes.floorMax,
              ),
              SizedBox(height: metrics.floorGap),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: MatSizes.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.sessionPlayerDone,
                      style: MatType.phase(metrics.phaseSize, field.ink),
                      textScaler: AppAccessibility.heroNumeralScaler(context),
                    ),
                    const SizedBox(height: Insets.md),
                    if (spent >= const Duration(minutes: 1))
                      Text(
                        l.planSessionMinutes(spent.inMinutes),
                        style: MatType.drill(metrics.phaseSize, field.ink),
                        textScaler: AppAccessibility.heroNumeralScaler(context),
                      ),
                    if (rounds != null)
                      Text(
                        l.sessionFinishRounds(rounds),
                        style: MatType.drill(metrics.phaseSize, field.ink),
                        textScaler: AppAccessibility.heroNumeralScaler(context),
                      ),
                    const SizedBox(height: Insets.md),
                    Text(l.sessionPlayerFinishHint,
                        style: MatType.body(color: field.soft)),
                    const SizedBox(height: Insets.xl),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(MatSizes.margin, metrics.pauseGap,
              MatSizes.margin, metrics.bottom),
          child: PrimaryButton(
            l.sessionPlayerFinish,
            expand: true,
            minHeight: metrics.pause,
            labelStyle: MatType.playerButton(),
            onPressed: _finish,
          ),
        ),
      ],
    );
  }
}

/// Where things stand on the player, for a normal phone and for a small one.
class _PlayerMetrics {
  const _PlayerMetrics({
    required this.workFloor,
    required this.restFloor,
    required this.floorGap,
    required this.phaseSize,
    required this.clockGap,
    required this.clockMax,
    required this.longClockMax,
    required this.lastTenSize,
    required this.workCueGap,
    required this.restCueGap,
    required this.workCues,
    required this.restCues,
    required this.pauseGap,
    required this.pause,
    required this.bottom,
  });

  static const regular = _PlayerMetrics(
    workFloor: .592,
    restFloor: .315,
    floorGap: 14,
    phaseSize: 40,
    clockGap: 21,
    clockMax: 212,
    longClockMax: 164,
    lastTenSize: 300,
    workCueGap: 22,
    restCueGap: 14,
    workCues: 104,
    restCues: 200,
    pauseGap: 12,
    pause: 96,
    bottom: 8,
  );

  static const small = _PlayerMetrics(
    workFloor: .297,
    restFloor: .147,
    floorGap: 8,
    phaseSize: 32,
    clockGap: 9,
    clockMax: 172,
    longClockMax: 133,
    lastTenSize: 240,
    workCueGap: 19,
    restCueGap: 10,
    workCues: 88,
    restCues: 176,
    pauseGap: 8,
    pause: 72,
    bottom: 16,
  );

  static const double header = 48;
  static const double skipWidth = 96;
  static const double skipHeight = 72;

  /// The floors at large text.
  static const double workFloorLarge = 78;
  static const double restFloorLarge = 40;

  /// The clock leaves a hair of the width free.
  static const double clockFill = .988;

  /// On a tall screen more than one thing fits above the fold.
  static const double foldMax = 240;

  /// Floor heights, as a share of the width: the mats stay square.
  final double workFloor;
  final double restFloor;
  final double floorGap;
  final double phaseSize;
  final double clockGap;
  final double clockMax;
  final double longClockMax;
  final double lastTenSize;
  final double workCueGap;
  final double restCueGap;

  /// The least room the cues get before the floor stops shrinking.
  final double workCues;
  final double restCues;
  final double pauseGap;
  final double pause;
  final double bottom;

  double cueGap({required bool rest}) => rest ? restCueGap : workCueGap;
}

/// The phase word, the round under it, and Skip on the right.
class _PhaseHead extends StatelessWidget {
  const _PhaseHead({
    required this.word,
    required this.line,
    required this.layout,
    required this.color,
    required this.skip,
  });

  final String word;
  final String? line;
  final _PhaseLayout layout;
  final Color color;
  final Widget skip;

  /// Words too long for one line even at the smallest size take two.
  static const _narrower = [34.0, 30.0, 26.0];
  static const _roundSizes = [24.0, 20.0];

  static _PhaseLayout measure(
    BuildContext context, {
    required String word,
    required String? line,
    required double wordSize,
    required double wordWidth,
    required double lineWidth,
    required bool lineBelow,
  }) {
    final hero = AppAccessibility.heroNumeralScaler(context).scale(1);
    TextStyle style(double size) => MatType.phase(size, MatColors.pale);
    final size = MatMeasure.fit(
      context,
      word,
      [
        for (final s in [wordSize, ..._narrower])
          if (s <= wordSize) s * hero,
        for (final s in _narrower)
          if (s <= wordSize) s,
      ],
      style,
      wordWidth,
    );
    final wordHeight = MatMeasure.wrapped(context, word, style(size), wordWidth,
            scaler: TextScaler.noScaling)
        .height;
    if (line == null) {
      return _PhaseLayout(
          size, 0, lineBelow, max(_PlayerMetrics.skipHeight, wordHeight));
    }
    var lineSize = _roundSizes.last;
    var lineHeight = 0.0;
    for (final candidate in _roundSizes) {
      final box = MatMeasure.wrapped(
          context, line, MatType.round(candidate, MatColors.pale), lineWidth);
      lineSize = candidate;
      lineHeight = box.height;
      if (box.lines == 1) break;
    }
    return _PhaseLayout(
      size,
      lineSize,
      lineBelow,
      lineBelow
          ? max(_PlayerMetrics.skipHeight, wordHeight) + lineHeight
          : max(_PlayerMetrics.skipHeight, wordHeight + lineHeight),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wordText = Semantics(
      header: true,
      child: Text(
        word,
        style: MatType.phase(layout.wordSize, color),
        textScaler: TextScaler.noScaling,
      ),
    );
    final roundText = line == null
        ? null
        : Text(line!, style: MatType.round(layout.lineSize, color));
    return SizedBox(
      height: layout.height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    wordText,
                    if (roundText != null && !layout.lineBelow) roundText,
                  ],
                ),
              ),
              const SizedBox(width: Insets.md),
              skip,
            ],
          ),
          if (roundText != null && layout.lineBelow) roundText,
        ],
      ),
    );
  }
}

class _PhaseLayout {
  const _PhaseLayout(this.wordSize, this.lineSize, this.lineBelow, this.height);

  final double wordSize;
  final double lineSize;
  final bool lineBelow;
  final double height;
}

/// The red edge of the mat: ten seconds left. The pale line inside it carries
/// the shape for eyes that do not see the red.
class _DangerZone extends StatelessWidget {
  const _DangerZone();

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: MatColors.danger,
              width: MatSizes.dangerFrame,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(MatSizes.dangerFrame),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: MatColors.pale,
                  width: MatSizes.dangerLine,
                ),
              ),
            ),
          ),
        ),
      );
}

class _CloseAction extends StatelessWidget {
  const _CloseAction({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          container: true,
          button: true,
          label: label,
          child: PressScale(
            onTap: onTap,
            child: SizedBox.square(
              dimension: AppAccessibility.minTouchTarget,
              child: Icon(AppIcons.x, color: color),
            ),
          ),
        ),
      );
}

/// A quiet text action in the header: a 48 pt target, no fill.
class _QuietAction extends StatelessWidget {
  const _QuietAction({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppAccessibility.minTouchTarget,
            minHeight: AppAccessibility.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: MatSizes.margin),
              child:
                  Text(label, style: MatType.body(color: color, strong: true)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin strip across every stage of the session. It stays where the athlete
/// left it while paused.
class _SessionStrip extends StatelessWidget {
  const _SessionStrip({
    required this.progress,
    required this.label,
    required this.field,
  });

  final double progress;
  final String label;
  final MatField field;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('session-progress'),
        height: MatSizes.strip,
        child: ColoredBox(
          color: field.matGone,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: progress,
              heightFactor: 1,
              child: ColoredBox(color: field.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one big title under the clock, as large as it fits on two lines.
class _CueTitle extends StatelessWidget {
  const _CueTitle(this.text, {required this.maxHeight});

  static const _sizes = [48.0, 40.0, 32.0, 28.0];

  final String text;
  final double maxHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final hero = AppAccessibility.heroNumeralScaler(context).scale(1);
          final color = MatField.of(context).ink;
          final size = MatMeasure.fit(
            context,
            text,
            [
              if (hero > 1)
                for (final s in _sizes) s * hero,
              ..._sizes
            ],
            (size) => MatType.drill(size, color),
            box.maxWidth,
            maxLines: 2,
            maxHeight: maxHeight,
          );
          return Text(
            text,
            style: MatType.drill(size, color),
            textScaler: TextScaler.noScaling,
          );
        },
      );
}

/// The round's drill: its title now, its key points below the fold. Tap for
/// the full drill, as in the library.
class _DrillCue extends StatelessWidget {
  const _DrillCue({required this.drill, required this.fold});

  /// How many key points the player shows.
  static const int keyPointCount = 3;

  final Drill drill;

  /// Height of the first screenful, or 0 when something else already fills it.
  final double fold;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final color = MatField.of(context).ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          hint: l.sessionPlayerOpenDrill(drill.title),
          child: PressScale(
            key: const ValueKey('session-drill-card'),
            onTap: () => unawaited(showDrillDetailSheet(context, drill)),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: max(fold, AppAccessibility.minTouchTarget)),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: _CueTitle(drill.title,
                    maxHeight: fold > 0 ? fold : double.infinity),
              ),
            ),
          ),
        ),
        const SizedBox(height: Insets.sm),
        for (final point in drill.keyPoints.take(keyPointCount))
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.sm),
            child: Text(point, style: MatType.body(color: color)),
          ),
      ],
    );
  }
}

/// The opt-in for called strikes: a row with a switch, off until chosen.
class _CallStrikesSwitch extends StatelessWidget {
  const _CallStrikesSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final field = MatField.of(context);
    return Row(
      key: const ValueKey('session-call-strikes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.sessionPlayerCallStrikes,
                  style: MatType.body(color: field.ink, strong: true)),
              const SizedBox(height: Insets.xxs),
              Text(l.sessionPlayerCallStrikesHint,
                  style: MatType.secondary(color: field.soft)),
            ],
          ),
        ),
        const SizedBox(width: Insets.md),
        Semantics(
          label: l.sessionPlayerCallStrikes,
          child: Switch(
            value: value,
            activeTrackColor: field.ink,
            activeThumbColor: field.ground,
            inactiveTrackColor: field.ground,
            inactiveThumbColor: field.ink,
            trackOutlineColor: WidgetStatePropertyAll(field.ink),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// One cue: what it is, then how to do it.
class _CueBlock extends StatelessWidget {
  const _CueBlock({
    required this.cue,
    required this.fold,
    required this.titleOnly,
  });

  final SessionCueText cue;

  /// Height of the first screenful, or 0 when something else already fills it.
  final double fold;

  /// Whether the first screenful holds the title alone.
  final bool titleOnly;

  @override
  Widget build(BuildContext context) {
    final field = MatField.of(context);
    final body = cue.body.isEmpty
        ? null
        : Text(cue.body, style: MatType.body(color: field.soft));
    if (fold <= 0) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(cue.title, style: MatType.section(color: field.ink)),
            if (body != null) ...[const SizedBox(height: Insets.xs), body],
          ],
        ),
      );
    }
    return LayoutBuilder(builder: (context, box) {
      // A timed block runs for minutes: how to do it stands under the title
      // when both fit. A round's exercise is its name alone, and what is
      // below the fold always starts there, never cut in half.
      final under = body == null || titleOnly
          ? 0.0
          : MatMeasure.wrapped(context, cue.body,
                      MatType.body(color: field.soft), box.maxWidth)
                  .height +
              Insets.xs;
      final title = _CueTitle(cue.title, maxHeight: max(0, fold - under));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: fold),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                if (body != null && !titleOnly) ...[
                  const SizedBox(height: Insets.xs),
                  body,
                ],
              ],
            ),
          ),
          if (body != null && titleOnly) ...[
            const SizedBox(height: Insets.sm),
            body,
          ],
          const SizedBox(height: Insets.xl),
        ],
      );
    });
  }
}
