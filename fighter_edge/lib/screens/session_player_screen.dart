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
import '../features/training_plan/presentation/plan_labels.dart';
import '../features/training_plan/presentation/session_cue_labels.dart';
import '../l10n/gen/app_localizations.dart';
import '../state/app_state.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/bout_sheet.dart';
import '../training/corner_cues.dart';
import '../training/drills/drill.dart';
import '../training/drills/drill_catalog.dart';
import '../training/reaction/coach_voice.dart';
import '../training/reaction/coach_voice_choice.dart';
import '../training/reaction/selectable_coach_voice.dart';
import '../training/session/session_player.dart';
import '../training/session/stage_callouts.dart';
import '../training/session/strike_caller.dart';
import '../widgets/bout_sheet.dart';
import '../widgets/fit_text.dart';
import '../widgets/press_scale.dart';
import '../widgets/primary_button.dart';
import 'corner_cue_widgets.dart';
import 'drill_library_screen.dart';
import 'session_finish_sheet.dart';
import 'session_player_parts.dart';

/// Plays a planned session stage by stage: the clock, what the stage is, and
/// what to do in it (the round's drill with its key points, or the cue). In a
/// rest it says what is next, and for Pro it adds the corner's note. Every
/// stage change is felt, announced and, when a speech engine exists, called.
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

  bool _awake = false;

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
    AppHaptics.commit();
  }

  @override
  void dispose() {
    _repaint?.cancel();
    _stopCalls();
    _keepAwake(false);
    super.dispose();
  }

  /// Whole seconds left, counting the one that is running.
  static int _seconds(Duration value) =>
      (value.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;

  /// "2:59", and "10:00" from ten minutes up.
  static String _time(Duration value) {
    final seconds = _seconds(value);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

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

  /// The screen stays on while the clock runs: nobody unlocks a phone in
  /// gloves. The same as the round timer.
  void _keepAwake(bool on) {
    if (_awake == on) return;
    _awake = on;
    // A plugin missing on a platform (or in tests) only costs the screen
    // staying on; never worth an error.
    unawaited((on ? WakelockPlus.enable() : WakelockPlus.disable())
        .catchError((Object _) {}));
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

  /// Whether the switch for called strikes shows: the stage (or, in a rest,
  /// the round coming) takes calls, and there is a voice to hear them.
  bool _offersCalls(SessionStage stage) =>
      (_voice?.isAvailable ?? false) && _strikePlan(stage) != null;

  void _togglePause() {
    if (_player.snapshot().isRunning) {
      _player.pause();
      _keepAwake(false);
      _stopCalls();
    } else {
      _player.start();
      _keepAwake(true);
      _resumeCalls();
    }
    AppHaptics.selection();
    setState(() {});
  }

  void _skip() {
    _player.skipStage();
    _checkStage();
    setState(() {});
  }

  List<SessionCueText> _cues(L l, SessionStage stage) => [
        for (final key in stage.cueKeys)
          if (SessionCueLabels.text(l, key) case final text?)
            SessionCueText.parse(text),
      ];

  /// Whether the corner has a note for this rest.
  static bool _isCornerRest(SessionStage stage) =>
      stage.isRest &&
      stage.round != null &&
      stage.rounds != null &&
      (stage.kind == BlockKind.drillRounds ||
          stage.kind == BlockKind.conditioning);

  /// The part that scrolls. What is needed now fills the first view: one cue
  /// in a round, the corner and what is next in a rest. Key points, the
  /// strike caller and the stages to come are a swipe away.
  Widget _cueRegion(
    L l,
    SessionPlayerSnapshot snapshot,
    SessionStage stage,
    BoutGround ground,
    PlayerMetrics m,
  ) {
    final next = stage.isRest && snapshot.stageIndex + 1 < _player.stages.length
        ? _player.stages[snapshot.stageIndex + 1]
        : null;
    final shown = next ?? stage;
    final drill = _drillOf(shown);
    final cues = _cues(l, shown);
    // A timed block has room to say how; a round shows its cue's name only.
    final timed = !stage.isRest && stage.round == null;
    final drillTitle = drill == null
        ? null
        : DrillTitle(
            drill: drill,
            color: ground.text,
            compact: m.compact || stage.isRest,
            alone: !stage.isRest,
            onTap: () => unawaited(showDrillDetailSheet(context, drill)),
          );
    final now = <Widget>[
      if (stage.isRest) ...[
        if (_isCornerRest(stage)) _corner(l, stage, ground, m),
        if (next != null)
          Text(
            l.sessionPlayerNextUp(_stageSummary(l, next)),
            key: const ValueKey('session-next-up'),
            style: BoutType.rowStrong(color: ground.text),
          ),
      ] else if (drillTitle != null)
        drillTitle
      else if (cues.isNotEmpty)
        timed
            ? CueBlock(
                cue: cues.first, ground: ground, compact: m.compact, lead: true)
            : CueTitle(cues.first.title,
                color: ground.text, compact: m.compact, alone: true),
    ];
    final later = <Widget>[
      if (stage.isRest && drillTitle != null) ...[
        drillTitle,
        const SizedBox(height: BoutSizes.md),
      ],
      if (drill != null) KeyPoints(drill: drill, ground: ground),
      for (final (i, cue) in cues.indexed)
        if (stage.isRest || i > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: BoutSizes.lg),
            child: CueBlock(cue: cue, ground: ground, compact: m.compact),
          )
        else if (!timed && cue.body.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: BoutSizes.lg),
            child: Text(cue.body, style: BoutType.body(color: ground.text)),
          ),
      if (_offersCalls(shown))
        CallStrikesSwitch(
          value: context.watch<AppState>().calledStrikes,
          onChanged: _toggleCalledStrikes,
          ground: ground,
        ),
      ..._comingUp(l, snapshot, ground),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        // A new stage starts at its cue, wherever the last one was left.
        key: ValueKey('session-cues-${snapshot.stageIndex}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight.clamp(0, _firstView),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: now,
              ),
            ),
            const SizedBox(height: BoutSizes.lg),
            ...later,
            const SizedBox(height: BoutSizes.lg),
          ],
        ),
      ),
    );
  }

  /// The tallest first view of the cue region. A tablet shows the points
  /// under the cue instead of an empty field.
  static const double _firstView = 320;

  Widget _corner(
    L l,
    SessionStage stage,
    BoutGround ground,
    PlayerMetrics m,
  ) {
    if (!context.watch<AuthController>().allows(Feature.cornerCoach)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: BoutSizes.lg),
        child: CornerTeaserRow(
          color: ground.text,
          onTap: () => openCornerPaywall(context),
        ),
      );
    }
    final cue = CornerCues.forRest(
      style: _cornerStyle(widget.session.discipline),
      upcomingRound: stage.round! + 1,
      rounds: stage.rounds!,
    );
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.timerYourCorner, style: BoutType.body(color: ground.text)),
          const SizedBox(height: BoutSizes.xs),
          Text(cue.tactical,
              style: BoutType.note(color: ground.text, compact: m.compact)),
          const SizedBox(height: BoutSizes.md),
          Text(cue.recovery, style: BoutType.body(color: ground.text)),
          const SizedBox(height: BoutSizes.lg),
        ],
      ),
    );
  }

  /// The next few work stages. Rests are left out, and so is the stage a
  /// rest has just announced.
  List<Widget> _comingUp(
      L l, SessionPlayerSnapshot snapshot, BoutGround ground) {
    final stages = _player.stages;
    final first =
        snapshot.stageIndex + (snapshot.stage?.isRest ?? false ? 2 : 1);
    final upcoming = [
      for (var index = first; index < stages.length; index++)
        if (!stages[index].isRest) stages[index],
    ];
    return [
      BoutRule.hair(color: ground.line),
      const SizedBox(height: BoutSizes.lg),
      Text(l.sessionPlayerComingUp, style: BoutType.figure(color: ground.text)),
      const SizedBox(height: BoutSizes.sm),
      for (final upcomingStage in upcoming.take(maxComingUp))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: BoutSizes.xs),
          child: Text(
            _stageSummary(l, upcomingStage),
            style: BoutType.body(color: ground.text),
          ),
        ),
      if (upcoming.isEmpty)
        Text(
          l.sessionPlayerFinishHint,
          style: BoutType.body(color: ground.text),
        ),
    ];
  }

  /// How many stages "Coming up" lists. A circuit has dozens.
  static const int maxComingUp = 3;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final m = PlayerMetrics.of(context);
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    _shownTime = _time(snapshot.remaining);
    final total = _player.totalLength.inMicroseconds;
    final progress = total == 0
        ? 0.0
        : (snapshot.elapsed.inMicroseconds / total).clamp(0.0, 1.0);
    final ground = stage == null || !snapshot.isRunning
        ? BoutGround.paper
        : stage.isRest
            ? BoutGround.blue
            : BoutGround.red;
    final onBlue = ground == BoutGround.blue;
    final headerColor = onBlue ? BoutColors.white : BoutColors.ink;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: onBlue ? BoutColors.barsOnBlue : BoutColors.barsOnPaper,
      child: Scaffold(
        backgroundColor: onBlue ? BoutColors.blue : BoutColors.paper,
        body: Stack(
          children: [
            Positioned.fill(
              child: PlayerGround(
                ground: ground,
                stage: snapshot.stageIndex,
                metrics: m,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: m.top),
                SizedBox(
                  height: AppAccessibility.minTouchTarget,
                  child: Row(
                    children: [
                      const SizedBox(width: BoutSizes.xs),
                      _CloseButton(color: headerColor),
                      const Spacer(),
                      // Once it is done, Finish is the one big button below.
                      if (stage != null)
                        BoutTextAction(
                          l.sessionPlayerFinish,
                          onTap: _finish,
                          color: headerColor,
                          underline: false,
                          padding: const EdgeInsets.symmetric(
                              horizontal: BoutSizes.margin),
                        ),
                    ],
                  ),
                ),
                SessionStrip(
                  progress: progress,
                  label: l.sessionPlayerProgress,
                  ground: ground,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(BoutSizes.margin, m.blockPad,
                        BoutSizes.margin, BoutSizes.lg),
                    child: stage == null
                        ? _done(l, m)
                        : _live(l, snapshot, stage, ground, m),
                  ),
                ),
                _controls(l, snapshot, ground, m),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The word that says what is happening now, the clock, the cue and the
  /// bar. Work, rest and pause differ in ground, word and layout.
  Widget _live(
    L l,
    SessionPlayerSnapshot snapshot,
    SessionStage stage,
    BoutGround ground,
    PlayerMetrics m,
  ) {
    final paused = !snapshot.isRunning;
    final round = stage.round != null && !stage.isRest;
    final label = _stageLabel(l, stage);
    final phase = paused
        ? l.sessionPlayerStatusPaused
        : round
            ? l.timerWork
            : label;
    // Paused hides the phase word, so the line under it says which stage.
    final under = round || paused ? label : null;
    final seconds = _seconds(snapshot.remaining);
    final last = round && !paused && seconds < 10;
    final spoken = l.sessionPlayerTimeLeft(_time(snapshot.remaining));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FitText(
          phase,
          maxLines: 1,
          capHeight: BoutType.capHeight,
          scaler: TextScaler.noScaling,
          style: BoutType.phase(color: ground.text, compact: m.compact),
        ),
        if (under != null) ...[
          SizedBox(height: m.compact ? 10 : 14),
          FitText(
            under,
            maxLines: 1,
            style: BoutType.round(color: ground.text, compact: m.compact),
          ),
        ],
        SizedBox(height: m.compact ? 14 : (under == null ? 24 : 18)),
        if (last) ...[
          Expanded(child: LastSeconds(seconds: seconds, label: spoken)),
        ] else ...[
          StageClock(
            time: _time(snapshot.remaining),
            size:
                m.clockSize(long: stage.length >= const Duration(minutes: 10)),
            color: ground.text,
            label: spoken,
          ),
          SizedBox(height: m.compact ? 16 : 24),
          Expanded(child: _cueRegion(l, snapshot, stage, ground, m)),
        ],
        const SizedBox(height: BoutSizes.lg),
        StageBar(
          left: last ? Duration(seconds: seconds) : snapshot.remaining,
          length: last ? const Duration(seconds: 10) : stage.length,
          height: stage.isRest ? m.restBar : m.workBar,
          ground: ground,
        ),
      ],
    );
  }

  /// What was trained, in the place of the clock.
  Widget _done(L l, PlayerMetrics m) {
    final rounds = _roundsDone();
    final minutes = _player.activeElapsed.inMinutes;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitText(
            l.sessionPlayerDone,
            maxLines: 1,
            capHeight: BoutType.capHeight,
            scaler: TextScaler.noScaling,
            style: BoutType.phase(compact: m.compact),
          ),
          const SizedBox(height: BoutSizes.lg),
          Text(PlanLabels.title(l, widget.session),
              style: BoutType.round(compact: m.compact)),
          if (minutes > 0) ...[
            const SizedBox(height: BoutSizes.xl),
            FitText(
              l.planSessionMinutes(minutes),
              maxLines: 1,
              capHeight: BoutType.digitHeight,
              scaler: TextScaler.noScaling,
              style: BoutType.clock(m.clockSize(long: false)),
            ),
          ],
          if (rounds != null && rounds > 0) ...[
            const SizedBox(height: BoutSizes.xl),
            CueTitle(l.sessionFinishRounds(rounds),
                color: BoutColors.ink, compact: m.compact),
          ],
        ],
      ),
    );
  }

  /// Sized for gloves: Pause is the easy one to hit, Skip is smaller and well
  /// away from it. Red only when it starts something.
  Widget _controls(
    L l,
    SessionPlayerSnapshot snapshot,
    BoutGround ground,
    PlayerMetrics m,
  ) {
    final height = m.pauseHeight;
    final Widget main = snapshot.isDone
        ? PrimaryButton(
            l.sessionPlayerFinish,
            bout: BoutButtonStyle.main(height: height, large: true),
            expand: true,
            onPressed: _finish,
          )
        : PrimaryButton(
            snapshot.isRunning ? l.sessionPlayerPause : l.sessionPlayerResume,
            bout: !snapshot.isRunning
                ? BoutButtonStyle.main(height: height, large: true)
                : ground == BoutGround.blue
                    ? BoutButtonStyle.white(height: height)
                    : BoutButtonStyle.ink(height: height),
            expand: true,
            onPressed: _togglePause,
          );
    final skip = l.sessionPlayerSkip;
    final skipWidth =
        (FitText.widthOf(context, skip, BoutType.buttonOutline()) + 40)
            .clamp(112.0, m.textWidth * .42);
    return Padding(
      padding: EdgeInsets.fromLTRB(BoutSizes.margin, m.controlsPad,
          BoutSizes.margin, m.controlsPad + m.bottom),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Expanded(child: main),
            if (!snapshot.isDone) ...[
              const SizedBox(width: BoutSizes.xl),
              SizedBox(
                width: skipWidth,
                child: GhostButton(
                  skip,
                  bout: BoutButtonStyle.outline(
                    ground: ground == BoutGround.blue
                        ? BoutGround.blue
                        : BoutGround.paper,
                    height: m.skipHeight,
                  ),
                  expand: true,
                  onPressed: _skip,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = L.of(context).sessionPlayerClose;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        label: label,
        child: PressScale(
          onTap: () => Navigator.pop(context),
          focusBorderRadius: BorderRadius.zero,
          child: SizedBox.square(
            dimension: AppAccessibility.minTouchTarget,
            child: Icon(AppIcons.x, size: BoutSizes.navIcon, color: color),
          ),
        ),
      ),
    );
  }
}
