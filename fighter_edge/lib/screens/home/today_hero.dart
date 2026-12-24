import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/corner_brief/presentation/corner_line_row.dart';
import '../../features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../features/fight_camp/presentation/fight_camp_controller.dart';
import '../../features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import '../../features/training_plan/domain/models/planned_block.dart';
import '../../features/training_plan/domain/models/planned_session.dart';
import '../../features/training_plan/domain/models/session_status.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../features/training_plan/presentation/plan_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../state/app_state.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../theme/mat_theme.dart';
import '../../widgets/mat_floor.dart';
import '../../widgets/mat_section.dart';
import '../../widgets/primary_button.dart';
import '../session_finish_sheet.dart';
import '../session_player_screen.dart';
import 'session_plan.dart';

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
    required this.session,
    required this.nextSession,
    required this.fightWeekDay,
    required this.actionLabel,
    required this.onAction,
    required this.onLog,
    required this.showNutrition,
    required this.showNumbers,
    required this.fuelLine,
    required this.hasFuelTarget,
  });

  final TodayState state;
  final String title;
  final String detail;

  /// Today's session, done or not.
  final PlannedSession? session;

  /// The session a rest day leads to.
  final PlannedSession? nextSession;

  /// 1 to 7, or null outside those days.
  final int? fightWeekDay;
  final String actionLabel;
  final VoidCallback onAction;

  /// Logs today's session without the player; only on a training day.
  final VoidCallback? onLog;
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
        sessionDetail ?? l.dashboardRecovery,
      TodayState.recovery => nextLine,
      TodayState.fightWeek => l.fightWeekWater,
      TodayState.noPlan => l.dashboardPlanHint,
    };
    final fuelLine = fuel.hasUsableTarget
        ? l.fuelLeftToday((fuel.targetCalories - fuel.consumedCalories)
            .clamp(0, fuel.targetCalories))
        : l.dashboardSetFuel;
    final action = switch (state) {
      TodayState.training => l.trainStartSession,
      TodayState.done => showNutrition ? l.navFuel : l.dashboardOpenCamp,
      TodayState.recovery || TodayState.noPlan => l.dashboardOpenCamp,
      TodayState.fightWeek => l.fightWeekTitle,
    };
    void onAction() {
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
    }

    return TodayView(
      state: state,
      title: title,
      detail: detail,
      session: session,
      nextSession: next?.session,
      fightWeekDay: camp?.fightWeekDayOn(plan.today),
      actionLabel: action,
      onAction: onAction,
      onLog: state == TodayState.training && session != null
          ? () => showSessionFinishSheet(context, session: session)
          : null,
      showNutrition: showNutrition,
      showNumbers: showNumbers,
      fuelLine: fuelLine,
      hasFuelTarget: fuel.hasUsableTarget,
    );
  }
}

/// Today, laid out: the session as a floor seen from above, what it is, and
/// what it is made of. Its one action lives in [TodayActionBar], pinned above
/// the tab bar.
class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final today = TodayView.of(context, onNavigate: onNavigate);
    final small = MediaQuery.sizeOf(context).height < MatSizes.smallScreen;
    final floor = _floor(today, small: small);
    final blocks = today.state == TodayState.training
        ? today.session?.blocks ?? const <PlannedBlock>[]
        : const <PlannedBlock>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (floor != null) ...[
          floor,
          const SizedBox(height: Insets.lg),
        ] else
          const SizedBox(height: Insets.sm),
        MatMargin(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MatTitle(today.title),
              const SizedBox(height: Insets.xxs),
              Text(
                today.detail,
                // The safety line of fight week is read in full, in full ink.
                style: today.state == TodayState.fightWeek
                    ? MatType.statement()
                    : MatType.row(color: MatColors.soft, strong: true),
              ),
              if (blocks.isNotEmpty) ...[
                const SizedBox(height: Insets.md),
                SessionPlan(blocks: blocks),
              ],
            ],
          ),
        ),
        if (today.state == TodayState.fightWeek)
          const FightCountdownSection(top: Insets.xl),
      ],
    );
  }

  Widget? _floor(TodayView today, {required bool small}) {
    final maxHeight = small ? MatSizes.floorMaxSmall : MatSizes.floorMax;
    SessionFloor? of(PlannedSession? session, FloorLook look) =>
        session == null || FloorSlab.of(session.blocks).isEmpty
            ? null
            : SessionFloor(
                blocks: session.blocks, look: look, maxHeight: maxHeight);
    return switch (today.state) {
      TodayState.training => of(today.session, FloorLook.laid),
      TodayState.done => of(today.session, FloorLook.done),
      TodayState.recovery => of(today.nextSession, FloorLook.open),
      TodayState.fightWeek
          when today.showNumbers && today.fightWeekDay != null =>
        FightWeekFloor(
          day: today.fightWeekDay!,
          height: small ? MatSizes.fightFloorSmall : MatSizes.fightFloor,
        ),
      TodayState.fightWeek || TodayState.noPlan => null,
    };
  }
}

/// What is left to eat today, and the one thing the app worked out for it.
class TodayFuel extends StatelessWidget {
  const TodayFuel({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final today = TodayView.of(context, onNavigate: onNavigate);
    // With no target the corner line is the prompt to set one up, so the two
    // never say it twice.
    final showFuelLine = today.state != TodayState.fightWeek &&
        today.showNumbers &&
        today.hasFuelTarget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showFuelLine)
          Row(children: [
            Flexible(
              child: Text(today.fuelLine, style: MatType.body(strong: true)),
            ),
            IconButton(
              tooltip: l.dashboardFuelInfo,
              icon: const Icon(AppIcons.info,
                  size: IconSizes.row, color: MatColors.soft),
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
        const CornerLineRow(),
      ],
    );
  }
}

/// Today's one action, pinned above the tab bar: always in reach, never
/// scrolled away. A training day starts the session; logging one that is
/// already over stands beside it, quietly.
class TodayActionBar extends StatelessWidget {
  const TodayActionBar({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  static const _key = ValueKey('home-today-action');

  @override
  Widget build(BuildContext context) {
    final today = TodayView.of(context, onNavigate: onNavigate);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            MatSizes.margin, Insets.sm, MatSizes.margin, Insets.md),
        child: LayoutBuilder(
          builder: (context, box) => switch (today.state) {
            TodayState.training => _training(context, today, box.maxWidth),
            TodayState.fightWeek => _main(context, today, box.maxWidth),
            TodayState.done ||
            TodayState.recovery ||
            TodayState.noPlan =>
              GhostButton(
                today.actionLabel,
                key: _key,
                expand: true,
                minHeight: MatSizes.outlinedButton,
                labelStyle: MatMeasure.button(
                    context, today.actionLabel, box.maxWidth - _padding),
                onPressed: today.onAction,
              ),
          },
        ),
      ),
    );
  }

  /// What a button keeps free left and right of its label.
  static const _padding = 2 * Insets.xl;

  /// Below this the label is too small beside the link, so they stack.
  static const _minSize = 19.0;

  Widget _main(BuildContext context, TodayView today, double width) =>
      PrimaryButton(
        today.actionLabel,
        key: _key,
        expand: true,
        minHeight: MatSizes.mainButton,
        labelStyle:
            MatMeasure.button(context, today.actionLabel, width - _padding),
        onPressed: today.onAction,
      );

  Widget _training(BuildContext context, TodayView today, double width) {
    final log = L.of(context).dashboardLogSession;
    final link = MatTextAction(log, onTap: today.onLog);
    final beside = width -
        Insets.lg -
        MatMeasure.width(context, log, MatType.body(strong: true));
    final fits = MatMeasure.width(
                context, today.actionLabel, MatType.button(size: _minSize)) +
            _padding <=
        beside;
    final start = KeyedSubtree(
      key: const ValueKey('home-start-session'),
      child: _main(context, today, fits ? beside : width),
    );
    return fits
        ? Row(children: [
            Expanded(child: start),
            const SizedBox(width: Insets.lg),
            link,
          ])
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [start, link],
          );
  }
}
