import 'dart:async';

import 'package:flutter/material.dart';

import '../features/training_plan/domain/models/planned_session.dart';
import '../features/training_plan/domain/models/session_template.dart';
import '../features/training_plan/presentation/plan_labels.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../training/session/session_player.dart';
import '../widgets/glass_surface.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/premium_effects.dart';
import '../widgets/primary_button.dart';
import '../widgets/press_scale.dart';
import 'session_finish_sheet.dart';

/// The plan's neutral timed blocks. The launch templates contain no coaching
/// cues; this screen never invents drills or a round structure.
class SessionPlayerScreen extends StatefulWidget {
  const SessionPlayerScreen({super.key, required this.session});

  final PlannedSession session;

  @override
  State<SessionPlayerScreen> createState() => _SessionPlayerScreenState();
}

class _SessionPlayerScreenState extends State<SessionPlayerScreen> {
  late final SessionPlayer _player;
  Timer? _repaint;

  @override
  void initState() {
    super.initState();
    _player = SessionPlayer(widget.session)..start();
    _repaint = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    AppHaptics.commit();
  }

  @override
  void dispose() {
    _repaint?.cancel();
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
    return switch (stage.kind) {
      BlockKind.warmUp => l.sessionPlayerWarmUp,
      BlockKind.drillRounds =>
        l.sessionPlayerRoundOf(stage.round ?? 1, stage.rounds ?? 1),
      BlockKind.conditioning => l.sessionPlayerConditioning,
      BlockKind.strength => l.sessionPlayerStrength,
      BlockKind.main => l.sessionPlayerMain,
      BlockKind.coolDown => l.sessionPlayerCoolDown,
    };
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

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final snapshot = _player.snapshot();
    final stage = snapshot.stage;
    final title = PlanLabels.title(l, widget.session);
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
                      const SizedBox(height: Insets.xxl),
                      Text(l.sessionPlayerComingUp, style: AppType.title2()),
                      const SizedBox(height: Insets.sm),
                      for (var index = snapshot.stageIndex + 1;
                          index < _player.stages.length;
                          index++)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Insets.sm,
                          ),
                          child: Text(
                            _stageLabel(l, _player.stages[index]),
                            style: AppType.callout(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      if (snapshot.stageIndex + 1 >= _player.stages.length)
                        Text(
                          l.sessionPlayerFinishHint,
                          style: AppType.callout(
                            color: AppColors.textSecondary,
                          ),
                        ),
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
                                    snapshot.isRunning
                                        ? _player.pause()
                                        : _player.start();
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
