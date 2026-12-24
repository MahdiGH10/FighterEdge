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
import '../widgets/poster_type.dart';
import '../widgets/primary_button.dart';
import '../widgets/press_scale.dart';
import 'corner_cue_widgets.dart';
import 'drill_library_screen.dart';
import 'session_finish_sheet.dart';

/// Plays a planned session stage by stage, set like a fight poster that can be
/// read from two metres: one word for the phase, the clock as wide as the
/// sheet, a bar that runs out, and the one drill or cue of the stage.
///
/// Work is black on yellow, rest is yellow on black with the corner's note,
/// paused is grey. The last ten seconds of a round are a single digit. The key
/// points, the call switch and what comes later are one swipe up. Every stage
/// change is felt, announced and, when a speech engine exists, called.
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
    AppHaptics.commit();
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

  void _skip() {
    _player.skipStage();
    _checkStage();
    setState(() {});
  }

  void _togglePause(bool running) {
    if (running) {
      _player.pause();
      _stopCalls();
    } else {
      _player.start();
      _resumeCalls();
    }
    _keepAwake(!running);
    AppHaptics.selection();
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

  /// The corner's place in a rest: its note for Pro, one quiet row otherwise.
  /// Null when the stage has no corner (a strength circuit, a work round).
  Widget? _corner(SessionStage stage, {required bool compact}) {
    final cornerStage = stage.isRest &&
        stage.round != null &&
        stage.rounds != null &&
        (stage.kind == BlockKind.drillRounds ||
            stage.kind == BlockKind.conditioning);
    if (!cornerStage) return null;
    return KeyedSubtree(
      key: ValueKey('session-corner-${stage.round}'),
      child: context.watch<AuthController>().allows(Feature.cornerCoach)
          ? CornerNote(
              cue: CornerCues.forRest(
                style: _cornerStyle(widget.session.discipline),
                upcomingRound: stage.round! + 1,
                rounds: stage.rounds!,
              ),
              compact: compact,
            )
          : const CornerCueTeaser(),
    );
  }

  /// The one thing to look at in this stage fills the first view of the cue
  /// area; everything else about it follows below, one swipe away.
  Widget _cueArea(L l, SessionPlayerSnapshot snapshot, SessionStage stage,
      {required bool compact}) {
    final next = _nextOf(snapshot);
    final shown = next ?? stage;
    final drill = _drillOf(shown);
    final cues = <SessionCueText>[
      for (final key in shown.cueKeys)
        if (SessionCueLabels.text(l, key) case final text?)
          SessionCueText.parse(text),
    ];
    final corner = _corner(stage, compact: compact);
    final largeText = AppAccessibility.isLargeText(context);
    final gap = SizedBox(height: compact ? Insets.md : Insets.lg);
    final ink = _inkFor(snapshot);
    final size = compact ? PosterTokens.drillCompact : PosterTokens.drill;
    return LayoutBuilder(
      builder: (context, constraints) {
        final view = constraints.maxHeight;
        return SingleChildScrollView(
          // A new stage starts at its first line, not where the last was left.
          key: ValueKey('session-cue-${snapshot.stageIndex}'),
          padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
          child: FoldColumn(
            fold: view,
            children: [
              // In a rest the corner comes first: it is short, and the minute
              // is short.
              if (corner != null) ...[corner, gap],
              if (next != null && largeText) ...[
                _NextUp(l.sessionPlayerNextUp(_stageSummary(l, next))),
                gap,
              ],
              if (drill != null) ...[
                _DrillTitle(drill: drill, size: size, maxHeight: view),
                for (final point in drill.keyPoints.take(keyPointCount))
                  _Line(point, style: PosterType.cue(color: ink.text)),
              ],
              if (cues.firstOrNull case final cue?) ...[
                FitTitle(cue.title,
                    size: size, grow: 1, maxHeight: view, header: false),
                if (cue.body.isNotEmpty)
                  _Line(cue.body, style: PosterType.cue(color: ink.text)),
              ],
              for (final cue in cues.skip(1))
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: Insets.md),
                    _Line(cue.title, style: PosterType.count(color: ink.text)),
                    if (cue.body.isNotEmpty)
                      Text(cue.body, style: PosterType.cue(color: ink.text)),
                  ],
                ),
              if (_offersCalls(shown))
                _CallStrikesSwitch(
                  value: context.watch<AppState>().calledStrikes,
                  onChanged: _toggleCalledStrikes,
                ),
              _comingUp(l, snapshot, ink),
            ],
          ),
        );
      },
    );
  }

  /// How many of a drill's key points the player shows.
  static const int keyPointCount = 3;

  /// The next few work stages. Rests are left out, and so is the stage a
  /// rest has just announced.
  Widget _comingUp(L l, SessionPlayerSnapshot snapshot, PosterInk ink) {
    final stages = _player.stages;
    final first =
        snapshot.stageIndex + (snapshot.stage?.isRest ?? false ? 2 : 1);
    final upcoming = [
      for (var index = first; index < stages.length; index++)
        if (!stages[index].isRest) stages[index],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PosterRule(),
          const SizedBox(height: Insets.md),
          Text(l.sessionPlayerComingUp,
              style: PosterType.count(color: ink.text)),
          const SizedBox(height: Insets.xs),
          for (final upcomingStage in upcoming.take(maxComingUp))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.xs),
              child: Text(
                _stageSummary(l, upcomingStage),
                style: PosterType.body(color: ink.text),
              ),
            ),
          if (upcoming.isEmpty)
            Text(
              l.sessionPlayerFinishHint,
              style: PosterType.body(color: ink.text),
            ),
        ],
      ),
    );
  }

  /// How many stages "Coming up" lists. A circuit has dozens.
  static const int maxComingUp = 3;

  static PosterInk _inkFor(SessionPlayerSnapshot snapshot) {
    if (snapshot.isDone) return PosterInk.wall;
    if (!snapshot.isRunning) return PosterInk.paused;
    return snapshot.stage!.isRest ? PosterInk.rest : PosterInk.work;
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _player.snapshot();
    _shownTime = _time(snapshot.remaining);
    final sheet = _inkFor(snapshot);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sheet.overlay,
      child: Scaffold(
        backgroundColor: sheet.ground,
        body: PosterWipe(
          ink: sheet,
          child: Builder(builder: (context) => _page(context, snapshot)),
        ),
      ),
    );
  }

  Widget _page(BuildContext context, SessionPlayerSnapshot snapshot) {
    final l = L.of(context);
    final media = MediaQuery.of(context);
    final ink = PosterInk.of(context);
    final stage = snapshot.stage;
    final compact = media.size.height < PosterTokens.compactHeight;
    final total = _player.totalLength.inMicroseconds;
    final progress = total == 0
        ? 0.0
        : (snapshot.elapsed.inMicroseconds / total).clamp(0.0, 1.0);
    final last = _lastSeconds(snapshot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: media.padding.top),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
          child: Row(
            children: [
              _HeaderAction(
                label: l.sessionPlayerClose,
                alignment: AlignmentDirectional.centerStart,
                onTap: () => Navigator.pop(context),
                child: Icon(AppIcons.x,
                    size: IconSizes.statusGlyph, color: ink.text),
              ),
              const Spacer(),
              // The finished session has its Finish at the foot instead.
              if (!snapshot.isDone)
                _HeaderAction(
                  label: l.sessionPlayerFinish,
                  alignment: AlignmentDirectional.centerEnd,
                  onTap: _finish,
                  child: Text(l.sessionPlayerFinish,
                      style: PosterType.button(color: ink.text)),
                ),
            ],
          ),
        ),
        _ProgressStrip(progress: progress, label: l.sessionPlayerProgress),
        SizedBox(height: compact ? Insets.sm : Insets.lg),
        Expanded(
          child: stage == null
              ? _Done(
                  time: _time(_player.activeElapsed),
                  rounds: _roundsDone(),
                  compact: compact,
                )
              : last
                  ? _LastSeconds(
                      seconds: _seconds(snapshot.remaining),
                      label: [
                        l.timerWork,
                        _stageSummary(l, stage),
                        l.sessionPlayerTimeLeft(_shownTime),
                      ].join('. '),
                      compact: compact,
                    )
                  : _live(l, snapshot, stage, compact: compact),
        ),
        if (stage != null)
          Padding(
            padding: EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg,
                compact ? Insets.md : Insets.xl),
            child: _SkipRow(
              next: AppAccessibility.isLargeText(context)
                  ? null
                  : switch (_nextOf(snapshot)) {
                      final next? =>
                        l.sessionPlayerNextUp(_stageSummary(l, next)),
                      null => null,
                    },
              label: l.sessionPlayerSkip,
              onSkip: _skip,
            ),
          ),
        PrimaryButton(
          snapshot.isDone
              ? l.sessionPlayerFinish
              : snapshot.isRunning
                  ? l.sessionPlayerPause
                  : l.sessionPlayerResume,
          scale: ButtonScale.foot,
          expand: true,
          bottomInset: media.padding.bottom,
          onPressed: snapshot.isDone
              ? _finish
              : () => _togglePause(snapshot.isRunning),
        ),
      ],
    );
  }

  /// Phase, clock and bar, then the cue area in what is left.
  Widget _live(L l, SessionPlayerSnapshot snapshot, SessionStage stage,
      {required bool compact}) {
    final counted = stage.round != null && !stage.isRest;
    final paused = !snapshot.isRunning;
    final phase = paused
        ? l.sessionPlayerStatusPaused
        : counted
            ? l.timerWork
            : _stageLabel(l, stage);
    // While paused the big word is "Paused", so the line under it says what
    // was paused.
    final round = counted || paused ? _stageLabel(l, stage) : null;
    final media = MediaQuery.of(context);
    final usable = media.size.height - media.padding.vertical;
    var tallest = usable * PosterTokens.clockShare;
    if (stage.isRest && !paused) {
      tallest = compact
          ? tallest.clamp(0, PosterTokens.restClockCompact)
          : usable * PosterTokens.restClockShare;
    }
    final phaseSize = !compact
        ? PosterTokens.phase
        : stage.isRest && !paused
            ? PosterTokens.phaseRestCompact
            : PosterTokens.phaseCompact;
    final seconds = _seconds(snapshot.remaining);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FitLine(phase,
                  size: phaseSize,
                  grow: round != null
                      ? 1.1
                      : compact
                          ? 1.65
                          : 1.25,
                  // With a round line below, the clock keeps its place
                  // whether the word is "WORK" or "Paused".
                  slot: round == null
                      ? null
                      : phaseSize * 1.1 * PosterType.capHeight),
              SizedBox(height: compact ? Insets.md : Insets.lg),
              if (round != null) ...[
                FitLine(round,
                    size: compact
                        ? PosterTokens.roundCompact
                        : PosterTokens.round,
                    weight: 800,
                    grow: 1.2),
                SizedBox(height: compact ? Insets.md : Insets.lg),
              ],
              Semantics(
                label: l.sessionPlayerTimeLeft(_shownTime),
                excludeSemantics: true,
                child: PosterClock(
                  time: _shownTime,
                  longest: _time(stage.length),
                  tallest: tallest,
                ),
              ),
              SizedBox(height: compact ? Insets.md : Insets.lg),
              _TimeBar(
                left: seconds / _seconds(stage.length),
                compact: compact,
              ),
              SizedBox(height: compact ? Insets.md : Insets.lg),
            ],
          ),
        ),
        Expanded(child: _cueArea(l, snapshot, stage, compact: compact)),
      ],
    );
  }
}

/// A header control: a 48 pt target with its mark on the sheet's margin.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.label,
    required this.alignment,
    required this.onTap,
    required this.child,
  });

  final String label;
  final AlignmentGeometry alignment;
  final VoidCallback onTap;
  final Widget child;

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
          child: Align(
            alignment: alignment,
            widthFactor: 1,
            heightFactor: 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A thin strip across the sheet for the whole session. It stays where the
/// athlete left it while paused.
class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('session-progress'),
        height: PosterTokens.strip,
        child: ColoredBox(
          color: ink.track,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: progress,
              heightFactor: 1,
              child: ColoredBox(color: ink.display),
            ),
          ),
        ),
      ),
    );
  }
}

/// The stage as a rule that gets shorter, one step a second.
class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.left, required this.compact});

  final double left;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    return ExcludeSemantics(
      child: Container(
        height: compact ? PosterTokens.barCompact : PosterTokens.bar,
        // Over the fill, so no seam shows between the two.
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: color, width: PosterTokens.outline),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: left.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}

/// The last seconds of a round: one digit as tall as the sheet allows. The
/// words it replaces are still there for a screen reader.
class _LastSeconds extends StatelessWidget {
  const _LastSeconds({
    required this.seconds,
    required this.label,
    required this.compact,
  });

  final int seconds;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final painter = TextPainter(
                    text: TextSpan(text: '0', style: PosterType.digit(100)),
                    textDirection: TextDirection.ltr,
                  )..layout();
                  final byWidth =
                      100 * constraints.maxWidth / painter.width * .94;
                  painter.dispose();
                  final byHeight =
                      constraints.maxHeight / PosterType.digitHeight;
                  return Center(
                    child: PosterDigits(
                      '$seconds',
                      style: PosterType.digit(
                          byWidth < byHeight ? byWidth : byHeight,
                          color: color),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: compact ? Insets.md : Insets.xl),
            _TimeBar(left: seconds / 10, compact: compact),
            SizedBox(height: compact ? Insets.sm : Insets.xl),
          ],
        ),
      ),
    );
  }
}

/// The session is over: the time that was trained and the rounds that were
/// finished, in place of the clock.
class _Done extends StatelessWidget {
  const _Done({
    required this.time,
    required this.rounds,
    required this.compact,
  });

  final String time;
  final int? rounds;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    final media = MediaQuery.of(context);
    final gap = SizedBox(height: compact ? Insets.md : Insets.lg);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitLine(l.sessionPlayerDone,
              size: compact ? PosterTokens.phaseCompact : PosterTokens.phase,
              grow: 1.25),
          gap,
          PosterClock(
            time: time,
            longest: time,
            tallest: (media.size.height - media.padding.vertical) *
                PosterTokens.clockShare,
          ),
          gap,
          const PosterRule.heavy(),
          gap,
          if (rounds != null && rounds! > 0) ...[
            FitLine(l.dashboardRounds(rounds!),
                size: compact ? PosterTokens.roundCompact : PosterTokens.round,
                weight: 800),
            gap,
          ],
          Text(l.sessionPlayerFinishHint,
              style: PosterType.statement(color: ink.text)),
        ],
      ),
    );
  }
}

/// What comes after the rest. Exactly one text: tests and screen readers
/// take it whole.
class _NextUp extends StatelessWidget {
  const _NextUp(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        key: const ValueKey('session-next-up'),
        style: PosterType.strong(color: PosterInk.of(context).display),
      );
}

/// Skip on the right, well clear of Pause, and what is next on its left.
class _SkipRow extends StatelessWidget {
  const _SkipRow({
    required this.next,
    required this.label,
    required this.onSkip,
  });

  final String? next;
  final String label;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: next == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(right: Insets.lg),
                  child: _NextUp(next!),
                ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: PosterTokens.skipWidth,
            maxWidth: MediaQuery.sizeOf(context).width / 2,
          ),
          child:
              GhostButton(label, scale: ButtonScale.large, onPressed: onSkip),
        ),
      ],
    );
  }
}

/// The round's drill, as large as the sheet allows. Tap for the full drill, as
/// in the library.
class _DrillTitle extends StatelessWidget {
  const _DrillTitle({
    required this.drill,
    required this.size,
    required this.maxHeight,
  });

  final Drill drill;
  final double size;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: L.of(context).sessionPlayerOpenDrill(drill.title),
      child: PressScale(
        key: const ValueKey('session-drill-card'),
        onTap: () => unawaited(showDrillDetailSheet(context, drill)),
        focusBorderRadius: BorderRadius.zero,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: FitTitle(drill.title,
              size: size, grow: 1, maxHeight: maxHeight, header: false),
        ),
      ),
    );
  }
}

/// A paragraph of the cue area with its space above.
class _Line extends StatelessWidget {
  const _Line(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Insets.lg),
        child: Text(text, style: style),
      );
}

/// The opt-in for called strikes, off until chosen.
class _CallStrikesSwitch extends StatelessWidget {
  const _CallStrikesSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    return Column(
      key: const ValueKey('session-call-strikes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.xl),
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
            Semantics(
              label: l.sessionPlayerCallStrikes,
              child: Switch(
                value: value,
                activeTrackColor: ink.text,
                activeThumbColor: ink.ground,
                inactiveTrackColor: ink.ground,
                inactiveThumbColor: ink.text,
                trackOutlineColor: WidgetStatePropertyAll(ink.text),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
