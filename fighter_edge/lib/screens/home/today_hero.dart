import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../features/fight_camp/presentation/fight_camp_controller.dart';
import '../../features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import '../../features/training_plan/domain/models/planned_block.dart';
import '../../features/training_plan/domain/models/planned_session.dart';
import '../../features/training_plan/domain/models/session_status.dart';
import '../../features/training_plan/domain/models/session_template.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../features/training_plan/presentation/plan_labels.dart';
import '../../features/training_plan/presentation/session_cue_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../state/app_state.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../theme/poster.dart';
import '../../training/drills/drill_catalog.dart';
import '../../features/corner_brief/presentation/corner_line_row.dart';
import '../../widgets/poster_section.dart';
import '../../widgets/poster_type.dart';
import '../../widgets/primary_button.dart';
import '../session_finish_sheet.dart';
import '../session_player_screen.dart';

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
    this.session,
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

  /// Today's planned session, on a training day and after it is done.
  final PlannedSession? session;

  /// Whether the session's blocks are listed. A class at the gym has none.
  bool get hasBill =>
      state == TodayState.training && (session?.blocks.isNotEmpty ?? false);

  /// The poster is up when there is something to do today.
  bool get isUp =>
      state == TodayState.training || state == TodayState.fightWeek;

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
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => SessionPlayerScreen(session: session),
          ));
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
      session: session,
    );
  }
}

/// What today is, set across the whole sheet: the title, one line of facts
/// between heavy rules, and on a training day the bill of the session. Its one
/// action is in [TodayActionBar], pinned above the tab bar.
class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.today});

  final TodayView today;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    // Yesterday's or next week's session is not today's: a rest day has none.
    final session =
        today.state == TodayState.training || today.state == TodayState.done
            ? today.session
            : null;
    final compact =
        MediaQuery.sizeOf(context).height < PosterTokens.compactHeight;
    final rounds = session == null
        ? 0
        : session.blocks.fold<int>(0, (sum, b) => sum + (b.rounds ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FitTitle(today.title,
            size: compact ? PosterTokens.titleCompact : PosterTokens.title),
        const SizedBox(height: Insets.lg),
        const PosterRule.heavy(),
        if (today.state == TodayState.fightWeek)
          // The safety sentence is never shortened, folded or fitted.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.md),
            child: Text(today.detail,
                style: PosterType.statement(color: ink.text)),
          )
        else
          _FactLine([
            today.detail,
            if (session != null && rounds > 0)
              ' · ${l.dashboardRounds(rounds)}',
          ]),
        const PosterRule.heavy(),
        if (today.hasBill) _Bill(session: session!),
      ],
    );
  }
}

/// The facts between the two heavy rules, as wide as the sheet. A sentence
/// that would get too small that way is set as a sentence.
class _FactLine extends StatelessWidget {
  const _FactLine(this.parts);

  final List<String> parts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final fit = PosterFit.line(parts.join(),
              measure: constraints.maxWidth,
              size: PosterTokens.fact,
              weight: 800);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.lg),
            child: parts.length == 1 && fit.size < PosterTokens.factFloor
                ? Text(parts.join(),
                    style:
                        PosterType.statement(color: PosterInk.of(context).text))
                : FitLine(parts.first,
                    more: parts.sublist(1),
                    size: PosterTokens.fact,
                    weight: 800),
          );
        },
      );
}

/// The session's blocks in order, like the fights on a card: what, and how
/// many minutes.
class _Bill extends StatelessWidget {
  const _Bill({required this.session});

  final PlannedSession session;

  static int _minutes(PlannedBlock block) {
    final rounds = block.rounds;
    if (rounds == null) return block.minutes ?? 0;
    return (rounds * ((block.workSec ?? 0) + (block.restSec ?? 0)) / 60)
        .round();
  }

  static String? _cueTitle(L l, String key) {
    final text = SessionCueLabels.text(l, key);
    return text == null ? null : SessionCueText.parse(text).title;
  }

  /// A rounds block is named by what is done in it; a timed conditioning
  /// block by its first cue, so "Conditioning" is not listed twice.
  static String _name(L l, PlannedBlock block) {
    final titles = <String>{
      for (final id in block.drillIds)
        if (DrillCatalog.byId(id) case final drill?) drill.title,
      if (block.drillIds.isEmpty)
        for (final key in block.cueKeys)
          if (_cueTitle(l, key) case final title?) title,
    };
    if (block.rounds != null && titles.isNotEmpty) return titles.join(', ');
    if (block.kind == BlockKind.conditioning && titles.isNotEmpty) {
      return titles.first;
    }
    return switch (block.kind) {
      BlockKind.warmUp => l.sessionPlayerWarmUp,
      BlockKind.conditioning => l.sessionPlayerConditioning,
      BlockKind.strength => l.sessionPlayerStrength,
      BlockKind.drillRounds || BlockKind.main => l.sessionPlayerMain,
      BlockKind.coolDown => l.sessionPlayerCoolDown,
      BlockKind.easyCardio => l.sessionPlayerEasyCardio,
      BlockKind.mobility => l.sessionPlayerMobility,
      BlockKind.breathing => l.sessionPlayerBreathing,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    final stacked = AppAccessibility.isLargeText(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final block in session.blocks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.xxs),
              child: () {
                final name = Text(_name(l, block),
                    style: PosterType.row(color: ink.text));
                final minutes = Text(l.planSessionMinutes(_minutes(block)),
                    style: PosterType.rowFigure(color: ink.text));
                return stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [name, minutes],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: name),
                          const SizedBox(width: Insets.lg),
                          minutes,
                        ],
                      );
              }(),
            ),
        ],
      ),
    );
  }
}

/// What is left to eat today and the one line the app worked out from it.
class TodayFuel extends StatelessWidget {
  const TodayFuel({super.key, required this.today});

  final TodayView today;

  @override
  Widget build(BuildContext context) {
    if (!today.showNumbers) return const SizedBox.shrink();
    final l = L.of(context);
    final ink = PosterInk.of(context);
    // With no target the corner line is the prompt to set one up, so the two
    // never say it twice.
    final showFuelLine =
        today.state != TodayState.fightWeek && today.hasFuelTarget;
    return PosterSection(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showFuelLine)
                  Text(today.fuelLine,
                      style: PosterType.strong(color: ink.text)),
                const CornerLineRow(),
              ],
            ),
          ),
          if (showFuelLine)
            IconButton(
              tooltip: l.dashboardFuelInfo,
              alignment: Alignment.topRight,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(
                width: AppAccessibility.minTouchTarget,
                height: AppAccessibility.minTouchTarget,
              ),
              icon: Icon(AppIcons.info, size: IconSizes.row, color: ink.text),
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
        ],
      ),
    );
  }
}

/// Today's one action, pinned above the tab bar: always in reach, never
/// scrolled away. A session is started here; one that was done without the
/// phone is logged with the quiet line under it. A day with nothing to do has
/// an outline instead of a filled block.
class TodayActionBar extends StatelessWidget {
  const TodayActionBar({super.key, required this.today});

  final TodayView today;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final session = today.session;
    const key = ValueKey('home-today-action');
    final canLog = today.state == TodayState.training && session != null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            Insets.lg, Insets.sm, Insets.lg, canLog ? Insets.xxs : Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (today.isUp)
              PrimaryButton(
                today.actionLabel,
                key: key,
                expand: true,
                scale: ButtonScale.large,
                onPressed: today.onAction,
              )
            else
              GhostButton(
                today.actionLabel,
                key: key,
                expand: true,
                scale: ButtonScale.medium,
                onPressed: today.onAction,
              ),
            if (canLog)
              Center(
                child: PosterLink(
                  l.dashboardLogSession,
                  onTap: () =>
                      showSessionFinishSheet(context, session: session),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
