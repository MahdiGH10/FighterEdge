import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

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
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../training/corner_cues.dart';
import '../training/drills/drill.dart';
import '../training/drills/drill_catalog.dart';
import '../training/reaction/coach_voice.dart';
import '../training/reaction/coach_voice_choice.dart';
import '../training/reaction/selectable_coach_voice.dart';
import '../training/session/session_player.dart';
import '../training/session/stage_callouts.dart';
import '../training/session/strike_caller.dart';
import '../widgets/glass_surface.dart';
import '../widgets/grouped_list.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/premium_effects.dart';
import '../widgets/primary_button.dart';
import '../widgets/press_scale.dart';
import '../widgets/stat_card.dart';
import 'corner_cue_widgets.dart';
import 'drill_library_screen.dart';
import 'session_finish_sheet.dart';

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
  }

  @override
  void dispose() {
    _repaint?.cancel();
    _stopCalls();
    super.dispose();
  }

  static String _time(Duration value) {
    final seconds =
        (value.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
            Duration.microsecondsPerSecond;
    final minutes = seconds ~/ 60;
    return '${minutes.toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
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

  /// What to do now: the round's drill and key points, or the cue. In a
  /// rest it is the next stage's, headed "Next up", with the corner's note.
  List<Widget> _guide(L l, SessionPlayerSnapshot snapshot, SessionStage stage) {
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
    return [
      const SizedBox(height: Insets.xl),
      if (next != null) ...[
        Text(
          l.sessionPlayerNextUp(_stageSummary(l, next)),
          key: const ValueKey('session-next-up'),
          style: AppType.title2(),
        ),
        const SizedBox(height: Insets.md),
      ],
      // In a rest the corner comes first: it is short, and the minute is
      // short. The drill to get ready for follows.
      if (cornerStage) ...[
        PremiumReveal(
          key: ValueKey('session-corner-${stage.round}'),
          child: context.watch<AuthController>().allows(Feature.cornerCoach)
              ? CornerCueCard(
                  cue: CornerCues.forRest(
                    style: _cornerStyle(widget.session.discipline),
                    upcomingRound: stage.round! + 1,
                    rounds: stage.rounds!,
                  ),
                )
              : const CornerCueTeaser(),
        ),
        const SizedBox(height: Insets.lg),
      ],
      if (drill != null) _DrillCard(drill: drill),
      for (final cue in cues) _CueBlock(cue: cue),
      if (_offersCalls(shown)) ...[
        const SizedBox(height: Insets.md),
        _CallStrikesSwitch(
          value: context.watch<AppState>().calledStrikes,
          onChanged: _toggleCalledStrikes,
        ),
      ],
    ];
  }

  /// Whether the switch for called strikes shows: the stage (or, in a rest,
  /// the round coming) takes calls, and there is a voice to hear them.
  bool _offersCalls(SessionStage stage) =>
      (_voice?.isAvailable ?? false) && _strikePlan(stage) != null;

  /// The next few work stages. Rests are left out, and so is the stage a
  /// rest has just announced.
  List<Widget> _comingUp(L l, SessionPlayerSnapshot snapshot) {
    final stages = _player.stages;
    final first =
        snapshot.stageIndex + (snapshot.stage?.isRest ?? false ? 2 : 1);
    final upcoming = [
      for (var index = first; index < stages.length; index++)
        if (!stages[index].isRest) stages[index],
    ];
    return [
      const SizedBox(height: Insets.xxl),
      Text(l.sessionPlayerComingUp, style: AppType.title2()),
      const SizedBox(height: Insets.sm),
      for (final upcomingStage in upcoming.take(maxComingUp))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Insets.sm),
          child: Text(
            _stageSummary(l, upcomingStage),
            style: AppType.callout(color: AppColors.textSecondary),
          ),
        ),
      if (upcoming.isEmpty)
        Text(
          l.sessionPlayerFinishHint,
          style: AppType.callout(color: AppColors.textSecondary),
        ),
    ];
  }

  /// How many stages "Coming up" lists. A circuit has dozens.
  static const int maxComingUp = 3;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    final title = PlanLabels.title(l, widget.session);
    _shownTime = _time(snapshot.remaining);
    final total = _player.totalLength.inMicroseconds;
    final progress = total == 0
        ? 0.0
        : (snapshot.elapsed.inMicroseconds / total).clamp(0.0, 1.0);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackdropGroup(
        child: AppBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                  child: Row(
                    children: [
                      Tooltip(
                        message: l.sessionPlayerClose,
                        excludeFromSemantics: true,
                        child: HeaderIcon(
                          AppIcons.x,
                          label: l.sessionPlayerClose,
                          onTap: () => Navigator.pop(context),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppType.micro(color: AppColors.textSecondary),
                        ),
                      ),
                      _QuietAction(
                        label: l.sessionPlayerFinish,
                        onTap: _finish,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.xl),
                  child: _ProgressBar(
                    progress: progress,
                    label: l.sessionPlayerProgress,
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(Insets.xl),
                    children: [
                      Text(
                        stage == null
                            ? l.sessionPlayerDone
                            : _stageLabel(l, stage),
                        style: AppType.largeTitle(),
                      ),
                      const SizedBox(height: Insets.xl),
                      Center(
                        child: Semantics(
                          label: l.sessionPlayerTimeLeft(
                            _time(snapshot.remaining),
                          ),
                          child: Text(
                            _time(snapshot.remaining),
                            style: AppType.heroNumeral(),
                            textScaler: AppAccessibility.heroNumeralScaler(
                              context,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: Insets.xl),
                      Text(
                        snapshot.isDone
                            ? l.sessionPlayerStatusDone
                            : snapshot.isRunning
                                ? l.sessionPlayerStatusRunning
                                : l.sessionPlayerStatusPaused,
                        textAlign: TextAlign.center,
                        style: AppType.micro(color: AppColors.emberSoft),
                      ),
                      if (stage != null) ..._guide(l, snapshot, stage),
                      ..._comingUp(l, snapshot),
                    ],
                  ),
                ),
                GlassSurface(
                  kind: GlassKind.nav,
                  child: Padding(
                    padding: const EdgeInsets.all(Insets.lg),
                    child: Row(
                      children: [
                        GhostButton(
                          l.sessionPlayerSkip,
                          icon: AppIcons.arrowRight,
                          onPressed: snapshot.isDone
                              ? null
                              : () {
                                  _player.skipStage();
                                  _checkStage();
                                  setState(() {});
                                },
                        ),
                        const SizedBox(width: Insets.md),
                        Expanded(
                          child: PrimaryButton(
                            snapshot.isDone
                                ? l.sessionPlayerFinish
                                : snapshot.isRunning
                                    ? l.sessionPlayerPause
                                    : l.sessionPlayerResume,
                            icon: snapshot.isDone
                                ? AppIcons.check
                                : snapshot.isRunning
                                    ? AppIconsFill.pause
                                    : AppIconsFill.play,
                            expand: true,
                            onPressed: snapshot.isDone
                                ? _finish
                                : () {
                                    if (snapshot.isRunning) {
                                      _player.pause();
                                      _stopCalls();
                                    } else {
                                      _player.start();
                                      _resumeCalls();
                                    }
                                    AppHaptics.selection();
                                    setState(() {});
                                  },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet text action in the header: a 48 pt target, no fill.
class _QuietAction extends StatelessWidget {
  const _QuietAction({required this.label, required this.onTap});

  final String label;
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
              padding: const EdgeInsets.symmetric(horizontal: Insets.sm),
              child: Text(label, style: AppType.callout()),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin bar across every stage of the session, in the crimson-to-ember
/// ramp. It stays where the athlete left it while paused.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: ClipRRect(
        key: const ValueKey('session-progress'),
        borderRadius: BorderRadius.circular(Radii.chip),
        child: SizedBox(
          height: Insets.xs,
          child: ColoredBox(
            color: AppColors.track,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: progress,
                heightFactor: 1,
                child: const DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.progressRamp),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round's drill: its title and first key points. Tap for the full
/// drill, as in the library.
class _DrillCard extends StatelessWidget {
  const _DrillCard({required this.drill});

  /// How many key points fit beside the clock.
  static const int keyPointCount = 3;

  final Drill drill;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Semantics(
      button: true,
      hint: l.sessionPlayerOpenDrill(drill.title),
      child: AppCard(
        key: const ValueKey('session-drill-card'),
        onTap: () => unawaited(showDrillDetailSheet(context, drill)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(drill.title, style: AppType.title1()),
                  const SizedBox(height: Insets.sm),
                  for (final point in drill.keyPoints.take(keyPointCount))
                    Padding(
                      padding: const EdgeInsets.only(bottom: Insets.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            AppIcons.caretRight,
                            size: IconSizes.inline,
                            color: AppAccessibility.textSecondary(context),
                          ),
                          const SizedBox(width: Insets.sm),
                          Expanded(
                            child: Text(point, style: AppType.callout()),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              AppIcons.caretRight,
              color: AppAccessibility.textMuted(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// The opt-in for called strikes: a card with a switch, off until chosen.
class _CallStrikesSwitch extends StatelessWidget {
  const _CallStrikesSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AppCard(
      key: const ValueKey('session-call-strikes'),
      padding: EdgeInsets.zero,
      child: GroupedRow(
        title: l.sessionPlayerCallStrikes,
        subtitle: l.sessionPlayerCallStrikesHint,
        trailing: Semantics(
          label: l.sessionPlayerCallStrikes,
          child: Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.textSecondary,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

/// One cue: what it is, then how to do it.
class _CueBlock extends StatelessWidget {
  const _CueBlock({required this.cue});

  final SessionCueText cue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cue.title, style: AppType.title1()),
          if (cue.body.isNotEmpty) ...[
            const SizedBox(height: Insets.xs),
            Text(
              cue.body,
              style: AppType.body(
                color: AppAccessibility.textSecondary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
