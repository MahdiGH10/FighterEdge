import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../features/fight_camp/presentation/fight_camp_controller.dart';
import '../../features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import '../../features/training_plan/domain/models/planned_session.dart';
import '../../features/training_plan/domain/models/session_status.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../features/training_plan/presentation/plan_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../state/app_state.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_icons.dart';
import '../../theme/bout_sheet.dart';
import '../../widgets/bout_sheet.dart';
import '../../widgets/fit_text.dart';
import '../../features/corner_brief/presentation/corner_line_row.dart';
import '../../widgets/primary_button.dart';
import '../session_finish_sheet.dart';
import '../session_player_screen.dart';
import 'program_table.dart';

/// The action for this day, selected from the dated plan and fight calendar.
/// The fight-week state intentionally contains no cut target or prescription.
enum TodayState { training, done, recovery, fightWeek, noPlan }

TodayState todayState({
  required bool hasPlan,
  required SessionStatus? sessionStatus,
  required int? daysToFight,
}) {
  if (daysToFight != null && daysToFight >= 0 && daysToFight <= 7) {
    return TodayState.fightWeek;
  }
  if (!hasPlan) return TodayState.noPlan;
  if (sessionStatus == SessionStatus.today) return TodayState.training;
  if (sessionStatus == SessionStatus.completed) return TodayState.done;
  return TodayState.recovery;
}

/// Everything the sheet and its pinned action need, read once so the two
/// never disagree about what today is.
class TodayView {
  const TodayView({
    required this.state,
    required this.title,
    required this.detail,
    required this.session,
    required this.actionLabel,
    required this.onAction,
    required this.onLog,
  });

  final TodayState state;
  final String title;
  final String detail;

  /// The session whose running order is on the sheet: today's, or the next
  /// one on a day off.
  final PlannedSession? session;
  final String actionLabel;
  final VoidCallback onAction;

  /// Log today's session without playing it. Only on a training day.
  final VoidCallback? onLog;

  /// Whether the pinned action is the filled one. On a day off nothing has to
  /// be done, so the button is an outline.
  bool get isMain =>
      state == TodayState.training || state == TodayState.fightWeek;

  factory TodayView.of(
    BuildContext context, {
    required ValueChanged<int> onNavigate,
  }) {
    final l = L.of(context);
    final plan = context.watch<PlanController>();
    final showNutrition = context.watch<NutritionModeController>().visible;
    final camp = context.watch<FightCampController>().camp;
    final row = plan.todayRow;
    final state = todayState(
      hasPlan: plan.hasPlan,
      sessionStatus: row?.status,
      daysToFight: camp?.daysToFight(plan.today),
    );
    final session = row?.session;
    final sessionTitle = session == null ? null : PlanLabels.title(l, session);
    final next = plan.nextSession;
    final title = switch (state) {
      TodayState.training => sessionTitle ?? l.dashboardToday,
      TodayState.done => sessionTitle == null
          ? l.dashboardWeekDone
          : l.dashboardSessionDone(sessionTitle),
      TodayState.recovery => l.dashboardRestDay,
      TodayState.fightWeek => l.fightWeekTitle,
      TodayState.noPlan => l.dashboardNoPlan,
    };
    final detail = switch (state) {
      TodayState.training ||
      TodayState.done =>
        session == null ? l.dashboardRecovery : PlanLabels.subtitle(l, session),
      TodayState.recovery => next == null
          ? l.dashboardRecovery
          : l.dashboardNextUp(
              PlanLabels.weekday(context, next.date),
              PlanLabels.title(l, next.session),
            ),
      TodayState.fightWeek => l.fightWeekWater,
      TodayState.noPlan => l.dashboardPlanHint,
    };
    return TodayView(
      state: state,
      title: title,
      detail: detail,
      session: switch (state) {
        TodayState.training || TodayState.done => session,
        TodayState.recovery => next?.session,
        TodayState.fightWeek || TodayState.noPlan => null,
      },
      actionLabel: switch (state) {
        TodayState.training => l.trainStartSession,
        TodayState.done => showNutrition ? l.navFuel : l.dashboardOpenCamp,
        TodayState.recovery || TodayState.noPlan => l.dashboardOpenCamp,
        TodayState.fightWeek => l.fightWeekTitle,
      },
      onAction: () {
        switch (state) {
          case TodayState.training:
            if (session == null) return;
            if (!context.read<AppState>().requireWrite()) return;
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => SessionPlayerScreen(session: session),
              ),
            );
          case TodayState.done:
            onNavigate(showNutrition ? 2 : 1);
          case TodayState.recovery || TodayState.noPlan:
            onNavigate(1);
          case TodayState.fightWeek:
            openFightWeek(context);
        }
      },
      onLog: state == TodayState.training && session != null
          ? () => showSessionFinishSheet(context, session: session)
          : null,
    );
  }
}

/// The top of the sheet: what today is, and its running order. Its one action
/// lives in [TodayActionBar], pinned above the tab bar.
class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final today = TodayView.of(context, onNavigate: onNavigate);
    final session = today.session;
    final soft = BoutColors.soft(context);
    final fightWeek = today.state == TodayState.fightWeek;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: BoutSizes.md),
        Semantics(
          header: true,
          child: FitText(
            today.title,
            style: BoutType.pageTitle(),
            scaler: AppAccessibility.heroNumeralScaler(context),
          ),
        ),
        const SizedBox(height: BoutSizes.xs),
        Text(
          today.detail,
          style: fightWeek
              // Safety: always complete, always at reading size.
              ? BoutType.safety()
              : BoutType.bodyStrong(color: soft),
        ),
        const SizedBox(height: BoutSizes.lg),
        if (session != null)
          ProgramTable(
            session: session,
            done: today.state == TodayState.done,
            quiet: today.state == TodayState.recovery,
          ),
        const BoutRule.thin(),
        if (fightWeek) ...[
          const FightCountdownSection(ruled: false),
          const BoutRule.thin(),
        ],
      ],
    );
  }
}

/// What is left to eat today and the one line the corner calculated.
class TodayFuel extends StatelessWidget {
  const TodayFuel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final fuel = context.watch<EdgeFuelController>();
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return const SizedBox.shrink();
    }
    // With no target the corner line is the prompt to set one up, so the two
    // never say it twice.
    final left = fuel.hasUsableTarget
        ? l.fuelLeftToday((fuel.targetCalories - fuel.consumedCalories)
            .clamp(0, fuel.targetCalories))
        : null;
    const corner = CornerLineRow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BoutRule.hair(),
        const SizedBox(height: BoutSizes.md),
        if (left == null)
          corner
        else
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(left, style: BoutType.bodyStrong()),
                    corner,
                  ],
                ),
              ),
              IconButton(
                tooltip: l.dashboardFuelInfo,
                // The glyph ends on the margin, like the carets.
                alignment: AlignmentDirectional.centerEnd,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: AppAccessibility.minTouchTarget,
                  minHeight: AppAccessibility.minTouchTarget,
                ),
                icon: Icon(
                  AppIcons.info,
                  size: BoutSizes.icon,
                  color: BoutColors.soft(context),
                ),
                onPressed: () => _explain(context, l),
              ),
            ],
          ),
        const SizedBox(height: BoutSizes.md),
      ],
    );
  }

  Future<void> _explain(BuildContext context, L l) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.dashboardFuelInfo),
          content: Text(l.dashboardFuelExplanation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonClose),
            ),
          ],
        ),
      );
}

/// Today's one action, pinned above the tab bar: always in reach, never
/// scrolled away. On a training day the session starts here; logging one that
/// is already done is the quiet words beside it.
class TodayActionBar extends StatelessWidget {
  const TodayActionBar({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  static const _key = ValueKey('home-today-action');

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final today = TodayView.of(context, onNavigate: onNavigate);
    final Widget action = today.isMain
        ? PrimaryButton(
            today.actionLabel,
            key: _key,
            bout: const BoutButtonStyle.main(),
            expand: true,
            onPressed: today.onAction,
          )
        : GhostButton(
            today.actionLabel,
            key: _key,
            bout: BoutButtonStyle.outline(),
            expand: true,
            onPressed: today.onAction,
          );
    final log = today.onLog;
    return ColoredBox(
      color: BoutColors.paper,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BoutRule.thick(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                BoutSizes.margin,
                BoutSizes.sm + 1,
                BoutSizes.margin,
                BoutSizes.sm,
              ),
              child: log == null
                  ? action
                  : _Pair(
                      action: action,
                      actionLabel: today.actionLabel,
                      log: l.dashboardLogSession,
                      onLog: log,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The main action with "Log session" beside it, or under it when the two do
/// not fit on one line at the athlete's text size.
class _Pair extends StatelessWidget {
  const _Pair({
    required this.action,
    required this.actionLabel,
    required this.log,
    required this.onLog,
  });

  final Widget action;
  final String actionLabel;
  final String log;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final start = KeyedSubtree(
      key: const ValueKey('home-start-session'),
      child: action,
    );
    return LayoutBuilder(builder: (context, constraints) {
      final logWidth = FitText.widthOf(context, log, BoutType.bodyStrong());
      final needed = FitText.widthOf(context, actionLabel, BoutType.button()) +
          2 * BoutSizes.xl +
          BoutSizes.lg +
          logWidth;
      if (needed <= constraints.maxWidth) {
        return Row(
          children: [
            Expanded(child: start),
            const SizedBox(width: BoutSizes.lg),
            BoutTextAction(log, onTap: onLog),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [start, BoutTextAction(log, onTap: onLog)],
      );
    });
  }
}
