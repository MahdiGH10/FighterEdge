import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../theme/app_icons.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../routing/app_navigation.dart';
import '../../../../routing/app_router.dart';
import '../../../../state/app_state.dart';
import '../../../../theme/app_theme.dart';
import '../../../../theme/poster.dart';
import '../../../../widgets/poster_section.dart';
import '../../../../widgets/poster_type.dart';
import '../../../../widgets/press_scale.dart';
import '../../../edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../../edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../../edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import '../../domain/fight_camp.dart';
import '../../domain/fight_week_plan.dart';
import '../../domain/weight_path.dart';
import '../../domain/weight_trend.dart';
import '../fight_camp_controller.dart';
import '../fight_camp_copy.dart';
import '../camp_screening_from_draft.dart';
import '../screens/fight_path_screen.dart';
import '../screens/fight_setup_screen.dart';
import '../screens/fight_week_screen.dart';

void openFightSetup(BuildContext context) => AppNavigation.push<void>(
      context,
      AppRoutes.fightSetup,
      fallbackBuilder: (_) => const FightSetupScreen(),
    );

void openFightPath(BuildContext context) => AppNavigation.push<void>(
      context,
      AppRoutes.fightPath,
      fallbackBuilder: (_) => const FightPathScreen(),
    );

void openFightWeek(BuildContext context) => AppNavigation.push<void>(
      context,
      AppRoutes.fightWeek,
      fallbackBuilder: (_) => const FightWeekScreen(),
    );

void openCampScreening(BuildContext context) => AppNavigation.push<void>(
      context,
      AppRoutes.fuelSetup,
      fallbackBuilder: (_) => const EdgeFuelSetupScreen(),
    );

/// From fight week on, the days matter more than the weekly path.
bool opensFightWeek(CampPhase phase) =>
    phase == CampPhase.fightWeek || phase == CampPhase.refuel;

/// The fight the camp is built around, at the top of the dashboard (pattern
/// brief, screen B). Shown only while the fight is still ahead; afterwards
/// [AddFightRow] invites the next one.
class FightCountdownSection extends StatelessWidget {
  const FightCountdownSection({super.key, this.lead = false});

  /// In fight week the countdown is part of the headline: it stands under the
  /// heavy rule of the title and needs none of its own.
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final fights = context.watch<FightCampController>();
    final camp = fights.camp;
    final state = context.watch<AppState>();
    // The countdown card carries the weight path and weigh-in steps.
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return const SizedBox.shrink();
    }
    if (camp == null || camp.daysToFight(state.now) < 0) {
      return const SizedBox.shrink();
    }
    final l = L.of(context);
    final copy = FightCampCopy(
        l, state, Localizations.localeOf(context).toString(),
        refuelGuidance: fights.refuelGuidance);
    final fuelDraft = context.watch<EdgeFuelController>().draft;
    final ageYears = fuelDraft?.ageYears;
    final screening = campScreeningFromDraft(fuelDraft);
    final status = FightCampStatus.of(
      camp,
      weights: state.weights,
      today: state.now,
      ageYears: ageYears,
      screening: screening,
    );
    final todaySteps = opensFightWeek(status.phase)
        ? FightWeekPlan.plan(
              camp: camp,
              weights: [
                for (final w in state.weights) WeightPoint(w.date, w.kg)
              ],
              today: state.now,
              ageYears: ageYears,
              screening: screening,
              refuelGuidance: fights.refuelGuidance,
            )?.dayOn(state.now)?.steps ??
            const <FightWeekStep>[]
        : const <FightWeekStep>[];
    return FightCountdownCard(
      status: status,
      copy: copy,
      today: state.now,
      todaySteps: todaySteps,
      ruled: !lead,
      onTap: () => opensFightWeek(status.phase)
          ? openFightWeek(context)
          : openFightPath(context),
    );
  }
}

class FightCountdownCard extends StatelessWidget {
  final FightCampStatus status;
  final FightCampCopy copy;
  final DateTime today;
  final VoidCallback onTap;

  /// Fight week's steps for [today]. When set, they replace the path line,
  /// unless the path is a warning: a warning always shows.
  final List<FightWeekStep> todaySteps;

  const FightCountdownCard({
    super.key,
    required this.status,
    required this.copy,
    required this.today,
    required this.onTap,
    this.todaySteps = const [],
    this.ruled = true,
  });

  /// Whether a rule separates it from what is above.
  final bool ruled;

  @override
  Widget build(BuildContext context) {
    final l = copy.l;
    final camp = status.camp;
    final days = status.daysToFight;
    final dateLine = l.fightNight(copy.date(camp.fightDate));
    final phaseLine = copy.phaseLine(status, today);
    final warning = status.path.status == WeightPathStatus.needsSupervision ||
        status.path.status == WeightPathStatus.needsProfessionalReview ||
        status.path.status == WeightPathStatus.notSafe;
    // After the weigh-in the path has nothing left to say, and its "log a
    // weigh-in" prompt would be wrong. With no step to show either, say nothing.
    final weighedIn = status.phase == CampPhase.refuel &&
        status.path.status == WeightPathStatus.needsMoreData;
    final String? pathLine = todaySteps.isEmpty || warning
        ? (weighedIn ? null : copy.pathLine(status.path))
        : l.fightTodaySteps(todaySteps.map(copy.stepTitle).join(' · '));
    final ink = PosterInk.of(context);
    final tone = switch (status.path.status) {
      WeightPathStatus.needsSupervision ||
      WeightPathStatus.needsProfessionalReview ||
      WeightPathStatus.notSafe =>
        ink.alert,
      _ => ink.text,
    };
    final summary = [
      dateLine,
      if (days > 0) '$days ${l.fightDaysToGo(days)}',
      phaseLine,
      if (pathLine != null) pathLine,
      // Where the tap goes.
      opensFightWeek(status.phase) ? l.fightWeekTitle : l.fightPathScreenTitle,
    ].join('. ');

    final compact =
        MediaQuery.sizeOf(context).height < PosterTokens.compactHeight;
    // Alone at the top the number is the picture; further down it is a fact.
    final digits = ruled || days > 9
        ? PosterTokens.fightDaysFar
        : compact
            ? PosterTokens.fightDaysCompact
            : PosterTokens.fightDays;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (days > 0)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // A count of real days: never animated.
              PosterDigits('$days',
                  style: PosterType.digit(digits, color: ink.display)),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitLine(l.fightDaysToGo(days),
                        size: ruled ? PosterTokens.fact : PosterTokens.title),
                    const SizedBox(height: Insets.sm),
                    Text(phaseLine, style: PosterType.strong(color: ink.text)),
                  ],
                ),
              ),
            ],
          )
        else
          FitTitle(phaseLine, size: PosterTokens.title, header: false),
        if (status.phase == CampPhase.camp) ...[
          const SizedBox(height: Insets.md),
          _CampWeeks(
            total: camp.campWeeks,
            current: camp.campWeekOn(today) ?? 0,
          ),
        ],
        const SizedBox(height: Insets.md),
        Text(dateLine, style: PosterType.secondary(color: ink.text)),
        if (pathLine != null) ...[
          const SizedBox(height: Insets.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (warning) ...[
                Icon(AppIcons.warning, size: IconSizes.row, color: tone),
                const SizedBox(width: Insets.sm),
              ],
              Expanded(
                child: Text(pathLine,
                    style: warning
                        ? PosterType.strong(color: tone)
                        : PosterType.secondary(color: tone)),
              ),
            ],
          ),
        ],
      ],
    );
    return Semantics(
      button: true,
      label: summary,
      onTap: onTap,
      excludeSemantics: true,
      child: ruled
          ? PosterSection(onTap: onTap, child: content)
          : PressScale(
              onTap: onTap,
              focusBorderRadius: BorderRadius.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.lg),
                child: content,
              ),
            ),
    );
  }
}

/// One segment per camp week; weeks reached so far are filled (pattern
/// brief, pattern 1).
class _CampWeeks extends StatelessWidget {
  final int total;
  final int current;
  const _CampWeeks({required this.total, required this.current});

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Row(
      children: [
        for (var week = 1; week <= total; week++) ...[
          if (week > 1) const SizedBox(width: Insets.xs),
          Expanded(
            child: Container(
              height: PosterTokens.strip,
              color: week <= current ? ink.display : ink.track,
            ),
          ),
        ],
      ],
    );
  }
}

/// The way in when there is no upcoming fight: one quiet row, so the
/// dashboard keeps a single primary action.
class AddFightRow extends StatelessWidget {
  const AddFightRow({super.key});

  @override
  Widget build(BuildContext context) {
    final fights = context.watch<FightCampController>();
    final now = context.watch<AppState>().now;
    final camp = fights.camp;
    // Booking a fight asks for a weight limit.
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return const SizedBox.shrink();
    }
    if (!fights.loaded || (camp != null && camp.daysToFight(now) >= 0)) {
      return const SizedBox.shrink();
    }
    final l = L.of(context);
    return PosterSection(
      space: Insets.sm,
      child: PosterRow(
        title: camp == null ? l.fightAddTitle : l.fightDone,
        subtitle: l.fightAddSubtitle,
        onTap: () => openFightSetup(context),
      ),
    );
  }
}
