import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../theme/app_icons.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../routing/app_navigation.dart';
import '../../../../routing/app_router.dart';
import '../../../../state/app_state.dart';
import '../../../../theme/app_accessibility.dart';
import '../../../../theme/bout_sheet.dart';
import '../../../../widgets/bout_sheet.dart';
import '../../../../widgets/fit_text.dart';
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
  const FightCountdownSection({super.key, this.ruled = true});

  /// A hairline on top, between it and the section above.
  final bool ruled;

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ruled) const BoutRule.hair(),
        FightCountdownCard(
          status: status,
          copy: copy,
          today: state.now,
          todaySteps: todaySteps,
          onTap: () => opensFightWeek(status.phase)
              ? openFightWeek(context)
              : openFightPath(context),
        ),
      ],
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
        pressedScale: 1,
        focusBorderRadius: BorderRadius.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: BoutSizes.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (days > 0)
                _Days(
                    days: days, words: l.fightDaysToGo(days), under: phaseLine)
              else
                Text(phaseLine, style: BoutType.pageTitle()),
              if (status.phase == CampPhase.camp) ...[
                const SizedBox(height: BoutSizes.lg),
                _CampWeeks(
                  total: camp.campWeeks,
                  current: camp.campWeekOn(today) ?? 0,
                ),
              ],
              const SizedBox(height: BoutSizes.lg),
              Row(
                children: [
                  Expanded(child: Text(dateLine, style: BoutType.bodyStrong())),
                  const SizedBox(width: BoutSizes.sm),
                  const Icon(AppIcons.caretRight,
                      size: BoutSizes.icon, color: BoutColors.ink),
                ],
              ),
              if (pathLine != null) ...[
                const SizedBox(height: BoutSizes.xs),
                if (warning)
                  // Never by colour alone: the icon and the words say it.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(AppIcons.warning,
                            size: BoutSizes.icon, color: BoutColors.warning),
                      ),
                      const SizedBox(width: BoutSizes.sm),
                      Expanded(
                        child: Text(pathLine,
                            style:
                                BoutType.bodyStrong(color: BoutColors.warning)),
                      ),
                    ],
                  )
                else
                  Text(pathLine,
                      style: BoutType.small(color: BoutColors.soft(context))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The count of days as the biggest thing on the sheet, its words beside it,
/// or under it when they do not fit.
class _Days extends StatelessWidget {
  const _Days({required this.days, required this.words, required this.under});

  final int days;
  final String words;
  final String under;

  @override
  Widget build(BuildContext context) {
    final scaler = AppAccessibility.heroNumeralScaler(context);
    final style = BoutType.countdown();
    // A count of real days: never animated (motion rule 4).
    final width = FitText.widthOf(context, '$days', style, scaler: scaler);
    final number = SizedBox(
      width: width,
      child: FitText(
        '$days',
        maxLines: 1,
        capHeight: BoutType.digitHeight,
        scaler: scaler,
        style: style,
      ),
    );
    return LayoutBuilder(builder: (context, constraints) {
      final beside = constraints.maxWidth - width - BoutSizes.lg;
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words, style: BoutType.figure()),
          Text(under, style: BoutType.small(color: BoutColors.soft(context))),
        ],
      );
      if (AppAccessibility.isLargeText(context) ||
          beside < constraints.maxWidth / 2) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [number, const SizedBox(height: BoutSizes.md), text],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          number,
          const SizedBox(width: BoutSizes.lg),
          Expanded(child: text),
        ],
      );
    });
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
    return Row(
      children: [
        for (var week = 1; week <= total; week++) ...[
          if (week > 1) const SizedBox(width: BoutSizes.xs),
          Expanded(
            child: SizedBox(
              height: BoutSizes.sm,
              child: ColoredBox(
                color: week <= current ? BoutColors.ink : BoutColors.hairline,
              ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BoutRule.hair(),
        BoutLinkRow(
          title: camp == null ? l.fightAddTitle : l.fightDone,
          onTap: () => openFightSetup(context),
        ),
      ],
    );
  }
}
