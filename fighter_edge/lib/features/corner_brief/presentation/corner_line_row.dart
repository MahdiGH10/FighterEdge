import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../../routing/app_navigation.dart';
import '../../../routing/app_router.dart';
import '../../../theme/app_accessibility.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/press_scale.dart';
import '../../daily_snapshot/presentation/daily_snapshot_builder.dart';
import '../../edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import '../../fight_camp/presentation/fight_camp_controller.dart';
import '../../training_plan/presentation/plan_controller.dart';
import '../../../state/app_state.dart';
import '../domain/corner_brief.dart';

/// The Corner Brief on Home: the one line the app calculates for today, a
/// quiet row inside the Today card. When the line is "set up EdgeFuel",
/// tapping it opens the setup.
class CornerLineRow extends StatelessWidget {
  const CornerLineRow({super.key});

  @override
  Widget build(BuildContext context) {
    // The corner line is a food and weight cue; nutrition paused, no line.
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return const SizedBox.shrink();
    }
    final l = L.of(context);
    final state = context.watch<AppState>();
    final plan = context.watch<PlanController>();
    final fightCamp = context.watch<FightCampController>();
    final fuel = context.watch<EdgeFuelController>();

    final today =
        buildDailySnapshot(state, plan, fightCamp, fuelDraft: fuel.draft);
    // Fuel can be showing another day; the line is only ever about today.
    final day = fuel.isToday ? fuel.day : null;
    final line =
        CornerBriefCalculator.line(today: today, target: fuel.target, day: day);

    final secondary = AppAccessibility.textSecondary(context);
    final lineText = Text(cornerCueText(l, line),
        semanticsLabel: '${l.cornerBriefTitle}. ${cornerCueText(l, line)}',
        style: AppType.callout(color: secondary));
    return Padding(
      padding: const EdgeInsets.only(top: Insets.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: Insets.xxs),
            child: Icon(AppIcons.clipboardText,
                size: IconSizes.inline, color: secondary),
          ),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: line.cue == CornerCue.setUpFuel
                ? Semantics(
                    container: true,
                    button: true,
                    child: PressScale(
                      onTap: () => AppNavigation.push(
                          context, AppRoutes.fuelSetup,
                          fallbackBuilder: (_) => const EdgeFuelSetupScreen()),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                            minHeight: AppAccessibility.minTouchTarget),
                        child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: lineText),
                      ),
                    ),
                  )
                : Semantics(container: true, child: lineText),
          ),
        ],
      ),
    );
  }
}

/// The calculated line, in words.
String cornerCueText(L l, CornerLine line) => switch (line.cue) {
      CornerCue.seeProfessional => l.cornerCueSeeProfessional,
      CornerCue.setUpFuel => l.cornerCueSetUpFuel,
      CornerCue.firstMeal => l.cornerCueFirstMeal,
      CornerCue.protein => l.cornerCueProtein(line.amount ?? 0),
      CornerCue.carbsBeforeTraining =>
        l.cornerCueCarbsBeforeTraining(line.amount ?? 0),
      CornerCue.carbs => l.cornerCueCarbs(line.amount ?? 0),
      CornerCue.calories => l.cornerCueCalories(line.amount ?? 0),
      CornerCue.onTrack => l.cornerCueOnTrack,
    };
