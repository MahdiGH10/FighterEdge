import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../features/fight_camp/presentation/fight_camp_controller.dart';
import '../../features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import '../../features/training_plan/domain/models/session_status.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../features/training_plan/presentation/plan_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/glass_surface.dart';
import '../../features/corner_brief/presentation/corner_line_row.dart';
import '../../widgets/primary_button.dart';
import '../session_log_dialog.dart';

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

/// Everything the Today card and its pinned action need, read once so the
/// two never disagree about what today is.
class TodayView {
  const TodayView({
    required this.state,
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
    required this.showNutrition,
    required this.showNumbers,
    required this.fuelLine,
    required this.hasFuelTarget,
  });

  final TodayState state;
  final String title;
  final String detail;
  final String actionLabel;
  final VoidCallback onAction;
  final bool showNutrition;
  final bool showNumbers;
  final String fuelLine;
  final bool hasFuelTarget;

  factory TodayView.of(
    BuildContext context, {
    required ValueChanged<int> onNavigate,
  }) {
    final l = L.of(context);
    final plan = context.watch<PlanController>();
    final fuel = context.watch<EdgeFuelController>();
    final mode = context.watch<NutritionModeController>();
    final showNutrition = mode.visible;
    final showNumbers = mode.numbersVisible;
    final camp = context.watch<FightCampController>().camp;
    final row = plan.todayRow;
    final state = todayState(
      hasPlan: plan.hasPlan,
      sessionStatus: row?.status,
      daysToFight: camp?.daysToFight(plan.today),
    );
    final session = row?.session;
    final sessionTitle = session == null ? null : PlanLabels.title(l, session);
    final sessionDetail =
        session == null ? null : PlanLabels.subtitle(l, session);
    final next = plan.nextSession;
    final nextLine = next == null
        ? l.dashboardRecovery
        : l.dashboardNextUp(
            PlanLabels.weekday(context, next.date),
            PlanLabels.title(l, next.session),
          );
    final title = switch (state) {
      TodayState.training => sessionTitle ?? l.dashboardToday,
      TodayState.done =>
        sessionTitle == null ? l.dashboardWeekDone : '$sessionTitle done',
      TodayState.recovery => l.dashboardRestDay,
      TodayState.fightWeek => l.fightWeekWater,
      TodayState.noPlan => l.dashboardNoPlan,
    };
    final detail = switch (state) {
      TodayState.training ||
      TodayState.done =>
        sessionDetail ?? l.dashboardRecovery,
      TodayState.recovery => nextLine,
      TodayState.fightWeek => l.fightWeekOpen,
      TodayState.noPlan => l.dashboardPlanHint,
    };
    final fuelLine = fuel.hasUsableTarget
        ? l.fuelLeftToday((fuel.targetCalories - fuel.consumedCalories)
            .clamp(0, fuel.targetCalories))
        : l.dashboardSetFuel;
    final action = switch (state) {
      TodayState.training => l.dashboardLogSession,
      TodayState.done => showNutrition ? l.navFuel : l.dashboardOpenCamp,
      TodayState.recovery || TodayState.noPlan => l.dashboardOpenCamp,
      TodayState.fightWeek => l.fightWeekTitle,
    };
    void onAction() {
      switch (state) {
        case TodayState.training:
          if (!context.read<AppState>().requireWrite()) return;
          if (session != null) logSessionWithRpe(context, plan, session);
        case TodayState.done:
          onNavigate(showNutrition ? 2 : 1);
        case TodayState.recovery || TodayState.noPlan:
          onNavigate(1);
        case TodayState.fightWeek:
          openFightWeek(context);
      }
    }

    return TodayView(
      state: state,
      title: title,
      detail: detail,
      actionLabel: action,
      onAction: onAction,
      showNutrition: showNutrition,
      showNumbers: showNumbers,
      fuelLine: fuelLine,
      hasFuelTarget: fuel.hasUsableTarget,
    );
  }
}

/// The Today card: what today is, in words. Its one action lives in
/// [TodayActionBar], pinned above the tab bar, so the card has no button.
class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final today = TodayView.of(context, onNavigate: onNavigate);
    final state = today.state;
    // The fuel number is a plain target line; with no target the corner line
    // below is the prompt to set one up, so the two never say it twice.
    final showFuelLine = state != TodayState.fightWeek &&
        today.showNumbers &&
        today.hasFuelTarget;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            state == TodayState.done
                ? l.dashboardStatCompleted
                : l.dashboardToday,
            style: AppType.micro(
              color: state == TodayState.done
                  ? AppColors.positive
                  : AppColors.emberSoft,
            ),
          ),
          const SizedBox(height: Insets.sm),
          Text(today.title,
              style: state == TodayState.recovery || state == TodayState.noPlan
                  ? AppType.largeTitle()
                  : AppType.display()),
          const SizedBox(height: Insets.xs),
          Text(today.detail,
              style: AppType.callout(color: AppColors.textSecondary)),
          if (showFuelLine) ...[
            const SizedBox(height: Insets.md),
            Row(children: [
              Expanded(
                child: Text(today.fuelLine,
                    style: AppType.callout(color: AppColors.textSecondary)),
              ),
              IconButton(
                tooltip: l.dashboardFuelInfo,
                icon: const Icon(AppIcons.info, size: IconSizes.row),
                onPressed: () => showDialog<void>(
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
                ),
              ),
            ]),
          ],
          // One quiet line from the Corner Brief: the single thing the app
          // calculated for today.
          const CornerLineRow(),
        ],
      ),
    );
  }
}

/// Today's one action, pinned above the tab bar (the pattern of Fuel's
/// "Log food"): always in reach, never scrolled away.
class TodayActionBar extends StatelessWidget {
  const TodayActionBar({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final today = TodayView.of(context, onNavigate: onNavigate);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Insets.lg,
          Insets.sm,
          Insets.lg,
          Insets.md,
        ),
        child: PrimaryButton(
          today.actionLabel,
          key: const ValueKey('home-today-action'),
          expand: true,
          onPressed: today.onAction,
        ),
      ),
    );
  }
}
