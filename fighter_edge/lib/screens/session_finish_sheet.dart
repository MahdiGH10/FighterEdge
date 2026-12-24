import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/training_plan/domain/models/planned_session.dart';
import '../features/training_plan/presentation/plan_controller.dart';
import '../features/training_plan/presentation/plan_labels.dart';
import '../l10n/gen/app_localizations.dart';
import '../state/app_state.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_icons.dart';
import '../theme/poster.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/app_text_field.dart';
import '../widgets/glass_sheet.dart';
import '../widgets/press_scale.dart';
import '../widgets/primary_button.dart';
import '../widgets/stat_card.dart';

/// The one way to finish and log a planned session: from the session player,
/// from a "log session" button on Home or Train, from editing a done session,
/// and from the round timer when it ends a planned session.
///
/// Step 1 asks for the effort (6 to 10) and an optional note. Saving marks the
/// session done and moves to step 2, a short recap: what was done, how many
/// sessions this week, the weekly streak, and one "Done". Nothing is logged
/// until the athlete saves, and it never starts the timer.
///
/// [elapsed] and [rounds] are what the caller knows was done; either may be
/// null. Resolves to true when the session was saved (even if the sheet is
/// then dismissed instead of using "Done"), false when it was not.
Future<bool> showSessionFinishSheet(
  BuildContext context, {
  required PlannedSession session,
  Duration? elapsed,
  int? rounds,
}) async {
  if (!context.read<AppState>().requireWrite()) return false;
  final plan = context.read<PlanController>();
  final title = PlanLabels.title(L.of(context), session);
  final existing = plan.logEntryFor(session.id);
  var saved = false;
  await showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SessionFinishSheet(
      session: session,
      title: title,
      initialRpe: existing?.rpe,
      initialNote: existing?.note ?? '',
      elapsed: elapsed,
      rounds: rounds,
      onSaved: () => saved = true,
    ),
  );
  return saved;
}

/// Lowest effort the sheet offers. A stored value below it shows nothing
/// selected until the athlete chooses again.
const int sessionEffortMin = 6;
const int sessionEffortMax = 10;

class SessionFinishSheet extends StatefulWidget {
  const SessionFinishSheet({
    super.key,
    required this.session,
    required this.title,
    this.initialRpe,
    this.initialNote = '',
    this.elapsed,
    this.rounds,
    this.onSaved,
  });

  final PlannedSession session;
  final String title;

  /// The effort of the entry being edited, if any.
  final int? initialRpe;
  final String initialNote;
  final Duration? elapsed;
  final int? rounds;
  final VoidCallback? onSaved;

  @override
  State<SessionFinishSheet> createState() => _SessionFinishSheetState();
}

/// Owns the note controller so it is disposed with the sheet, after its exit
/// animation, never while a focused field is still on screen.
class _SessionFinishSheetState extends State<SessionFinishSheet> {
  int? _effort;
  bool _saved = false;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final rpe = widget.initialRpe;
    _effort = rpe != null && rpe >= sessionEffortMin && rpe <= sessionEffortMax
        ? rpe
        : null;
    _note = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final effort = _effort;
    if (effort == null) return;
    context.read<PlanController>().complete(
          widget.session,
          title: widget.title,
          rpe: effort,
          note: _note.text,
        );
    AppHaptics.success();
    widget.onSaved?.call();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey('session-finish-sheet'),
        padding: EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: _saved ? _recap(context) : _effortStep(context),
      ),
    );
  }

  Widget _effortStep(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    return Column(
      key: const ValueKey('session-finish-effort'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.sessionFinishTitle, style: AppType.largeTitle()),
        const SizedBox(height: Insets.xs),
        Text(widget.title, style: AppType.body(color: secondary)),
        const SizedBox(height: Insets.lg),
        _EffortButtons(
          selected: _effort,
          onSelected: (value) => setState(() => _effort = value),
        ),
        const SizedBox(height: Insets.sm),
        Text(l.sessionFinishEffortHint,
            style: AppType.subhead(color: secondary)),
        const SizedBox(height: Insets.lg),
        AppTextField(
          controller: _note,
          label: l.sessionFinishNoteLabel,
          icon: AppIcons.notePencil,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: Insets.lg),
        PrimaryButton(
          l.commonSave,
          key: const ValueKey('session-finish-save'),
          expand: true,
          onPressed: _effort == null ? null : _save,
        ),
        const SizedBox(height: Insets.xs),
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(AppAccessibility.minTouchTarget),
            foregroundColor: secondary,
          ),
          child: Text(l.sessionFinishNotNow,
              style: AppType.callout(color: secondary)),
        ),
      ],
    );
  }

  Widget _recap(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    final plan = context.watch<PlanController>();
    final week = plan.thisWeek;
    final streak = plan.weeklyStreak.count;
    final details = <String>[
      if (widget.rounds != null && widget.rounds! > 0)
        l.sessionFinishRounds(widget.rounds!),
      if (widget.elapsed != null)
        l.planSessionMinutes(_minutes(widget.elapsed!)),
      if (_effort != null) l.sessionFinishEffortLabel(_effort!),
    ];
    final target = week.target;
    final progress =
        target == 0 ? 0.0 : (week.completed / target).clamp(0.0, 1.0);
    return Column(
      key: const ValueKey('session-finish-recap'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ExcludeSemantics(
            child: Icon(
              AppIconsFill.checkCircle,
              size: IconSizes.statusCircle,
              color: AppColors.positive,
            ),
          ),
        ),
        const SizedBox(height: Insets.md),
        Text(l.sessionFinishSavedTitle,
            textAlign: TextAlign.center, style: AppType.largeTitle()),
        const SizedBox(height: Insets.xs),
        Text(widget.title,
            textAlign: TextAlign.center,
            style: AppType.title2(color: AppColors.textPrimary)),
        if (details.isNotEmpty) ...[
          const SizedBox(height: Insets.xs),
          Text(details.join(' · '),
              textAlign: TextAlign.center,
              style: AppType.subhead(color: secondary)),
        ],
        const SizedBox(height: Insets.lg),
        if (target > 0 || streak > 0) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (target > 0) ...[
                  Text(
                    l.sessionFinishWeekProgress(week.completed, target),
                    style: AppType.headline(),
                  ),
                  const SizedBox(height: Insets.sm),
                  _WeekBar(progress: progress),
                ],
                if (streak > 0) ...[
                  if (target > 0) const SizedBox(height: Insets.md),
                  Text(l.weeklyCardStreak(streak),
                      style: AppType.callout(color: secondary)),
                ],
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
        ],
        PrimaryButton(
          l.sessionFinishDone,
          key: const ValueKey('session-finish-done'),
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  static int _minutes(Duration value) {
    final minutes = (value.inSeconds / 60).round();
    return minutes < 1 ? 1 : minutes;
  }
}

/// The five effort choices. Each is at least 48 x 48 and as wide as its label
/// needs, so "10" never wraps. They share the row equally while that fits, and
/// wrap onto a second line at large text sizes instead of shrinking.
class _EffortButtons extends StatelessWidget {
  const _EffortButtons({required this.selected, required this.onSelected});

  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final values = [
      for (var v = sessionEffortMin; v <= sessionEffortMax; v++) v,
    ];
    Widget button(int value) => _EffortButton(
          value: value,
          selected: selected == value,
          onTap: () {
            AppHaptics.selection();
            onSelected(value);
          },
        );
    if (AppAccessibility.isLargeText(context)) {
      return Wrap(
        spacing: Insets.sm,
        runSpacing: Insets.sm,
        children: [for (final v in values) button(v)],
      );
    }
    return Row(
      children: [
        for (final (index, v) in values.indexed) ...[
          if (index > 0) const SizedBox(width: Insets.sm),
          Expanded(child: button(v)),
        ],
      ],
    );
  }
}

class _EffortButton extends StatelessWidget {
  const _EffortButton({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Selected is neutral (a white border and a lifted surface), never
    // crimson: Save is the one "do this".
    final border = selected
        ? AppColors.textPrimary
        : AppAccessibility.controlEdge(context);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: l.sessionFinishEffortLabel(value),
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        haptic: null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(Radii.button),
            border: Border.all(color: border, width: PosterTokens.rule),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppAccessibility.minTouchTarget,
              minHeight: AppAccessibility.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.md),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '$value',
                  maxLines: 1,
                  softWrap: false,
                  style: PosterType.segment(
                    color:
                        selected ? AppColors.background : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin progress bar.
class _WeekBar extends StatelessWidget {
  const _WeekBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.chip),
        child: SizedBox(
          height: Insets.sm,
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
