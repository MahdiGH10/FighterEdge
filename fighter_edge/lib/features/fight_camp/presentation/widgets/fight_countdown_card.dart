import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../theme/app_icons.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../routing/app_navigation.dart';
import '../../../../routing/app_router.dart';
import '../../../../state/app_state.dart';
import '../../../../theme/app_accessibility.dart';
import '../../../../theme/app_theme.dart';
import '../../../../theme/mat_theme.dart';
import '../../../../widgets/mat_floor.dart';
import '../../../../widgets/mat_section.dart';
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
  const FightCountdownSection({super.key, this.top = 0});

  /// Space above it, only when there is something to show.
  final double top;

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
    return MatMargin(
      top: top,
      child: FightCountdownCard(
        status: status,
        copy: copy,
        today: state.now,
        todaySteps: todaySteps,
        onTap: () => opensFightWeek(status.phase)
            ? openFightWeek(context)
            : openFightPath(context),
      ),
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
  });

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
    final tone = status.path.status == WeightPathStatus.notSafe
        ? MatColors.error
        : MatColors.warning;
    // After the weigh-in the path has nothing left to say, and its "log a
    // weigh-in" prompt would be wrong. With no step to show either, say nothing.
    final weighedIn = status.phase == CampPhase.refuel &&
        status.path.status == WeightPathStatus.needsMoreData;
    final String? pathLine = todaySteps.isEmpty || warning
        ? (weighedIn ? null : copy.pathLine(status.path))
        : l.fightTodaySteps(todaySteps.map(copy.stepTitle).join(' · '));
    final summary = [
      dateLine,
      if (days > 0) '$days ${l.fightDaysToGo(days)}',
      phaseLine,
      if (pathLine != null) pathLine,
      // Where the tap goes.
      opensFightWeek(status.phase) ? l.fightWeekTitle : l.fightPathScreenTitle,
    ].join('. ');

    return Semantics(
      button: true,
      label: summary,
      onTap: onTap,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (days > 0)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: Insets.md,
                children: [
                  // A count of real days: never animated (motion rule 4).
                  Text(
                    '$days',
                    style: MatType.count(),
                    textScaler: AppAccessibility.heroNumeralScaler(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: Insets.sm),
                    child:
                        Text(l.fightDaysToGo(days), style: MatType.section()),
                  ),
                ],
              )
            else
              Text(phaseLine, style: MatType.section()),
            const SizedBox(height: Insets.xs),
            if (days > 0) Text(phaseLine, style: MatType.body(strong: true)),
            Text(dateLine, style: MatType.secondary()),
            if (status.phase == CampPhase.camp) ...[
              const SizedBox(height: Insets.md),
              MatRow(
                done: camp.campWeekOn(today) ?? 0,
                total: camp.campWeeks,
                size: const Size.square(MatSizes.campMat),
                stretch: true,
              ),
            ],
            if (pathLine != null) ...[
              const SizedBox(height: Insets.md),
              if (warning)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(AppIcons.warning, size: IconSizes.row, color: tone),
                    const SizedBox(width: Insets.sm),
                    Expanded(
                      child: Text(pathLine,
                          style: MatType.body(color: tone, strong: true)),
                    ),
                  ],
                )
              else
                Text(pathLine, style: MatType.body()),
            ],
          ],
        ),
      ),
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
    return Padding(
      padding: const EdgeInsets.only(top: Insets.md),
      child: MatLinkRow(
        title: camp == null ? l.fightAddTitle : l.fightDone,
        subtitle: l.fightAddSubtitle,
        onTap: () => openFightSetup(context),
      ),
    );
  }
}
