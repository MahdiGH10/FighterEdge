import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_icons.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../state/app_state.dart';
import '../../state/first_run_controller.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_haptics.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../theme/bout_sheet.dart';
import '../../widgets/bout_sheet.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stat_card.dart';

/// Four small wins that turn a new account into a used one.
///
/// Everything is read from real state rather than ticked by hand — a meal
/// counts when a meal is logged, a session when a session is completed — so
/// the list can never claim progress the user has not made. The first win it
/// drives toward is one logged meal: the smallest real use of the product.
class FirstWeekChecklist extends StatelessWidget {
  final VoidCallback onStartTour;
  final VoidCallback onLogMeal;
  final VoidCallback onTrain;
  final bool compact;

  const FirstWeekChecklist({
    super.key,
    required this.onStartTour,
    required this.onLogMeal,
    required this.onTrain,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final firstRun = context.watch<FirstRunController>();
    final state = context.watch<AppState>();
    // Logging a meal is not asked of an athlete who has nutrition paused.
    final showMeal = context.watch<NutritionModeController>().visible;

    final items = [
      _Item(
        title: l.firstWeekPlanTitle,
        subtitle: l.firstWeekPlanHint,
        icon: AppIcons.flag,
        done: true,
      ),
      _Item(
        title: l.firstWeekTourTitle,
        subtitle: l.firstWeekTourHint,
        icon: AppIcons.compass,
        done: firstRun.tourDone,
        onTap: onStartTour,
      ),
      if (showMeal)
        _Item(
          title: l.firstWeekMealTitle,
          subtitle: l.firstWeekMealHint,
          icon: AppIcons.forkKnife,
          done: firstRun.firstMealLogged,
          onTap: onLogMeal,
        ),
      _Item(
        title: l.firstWeekSessionTitle,
        subtitle: l.firstWeekSessionHint,
        icon: AppIcons.boxingGlove,
        done: state.completedSessionCount > 0,
        onTap: onTrain,
      ),
    ];
    final doneCount = items.where((i) => i.done).length;
    final allDone = doneCount == items.length;
    // The first unfinished item is the one to do now; it is the only one drawn
    // in full white, with its hint, so there is always one obvious next step.
    // Crimson stays with Today's action.
    final nextIndex = items.indexWhere((i) => !i.done);

    if (compact) {
      if (allDone) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: BoutSizes.sm),
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(l.firstWeekTitle, style: BoutType.rowStrong()),
              subtitle: Text(
                  l.dashboardChecklistProgress(doneCount, items.length),
                  style: BoutType.small(color: BoutColors.soft(context))),
              iconColor: BoutColors.ink,
              collapsedIconColor: BoutColors.ink,
              children: [
                for (final (i, item) in items.indexed)
                  _SheetItem(item: item, isNext: i == nextIndex),
              ],
            ),
          ),
          const BoutRule.hair(),
        ],
      );
    }

    return AppCard(
      accent: allDone ? AppColors.positive : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  allDone ? l.firstWeekCompletedTitle : l.firstWeekTitle,
                  style: AppType.title2(),
                ),
              ),
              Text(
                l.firstWeekProgress(doneCount, items.length),
                style: AppType.subhead(
                  weight: FontWeight.w700,
                  color: AppAccessibility.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: Insets.sm),
          // The "n of 4" text already says this; the bar is for the eye.
          ExcludeSemantics(
            child:
                _Progress(value: doneCount / items.length, complete: allDone),
          ),
          const SizedBox(height: Insets.md),
          if (allDone) ...[
            Text(
              l.firstWeekCompleteHint,
              style: AppType.callout(
                  color: AppAccessibility.textSecondary(context)),
            ),
            const SizedBox(height: Insets.lg),
            PrimaryButton(
              l.firstWeekDone,
              icon: AppIcons.check,
              expand: true,
              onPressed: () {
                AppHaptics.commit();
                firstRun.dismissChecklist();
              },
            ),
          ] else
            for (var i = 0; i < items.length; i++)
              _ItemRow(item: items[i], isNext: i == nextIndex),
        ],
      ),
    );
  }
}

class _Item {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool done;
  final VoidCallback? onTap;

  const _Item({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.done,
    this.onTap,
  });
}

/// An item on the bout sheet: a tick box and words, like the rows of the
/// running order.
class _SheetItem extends StatelessWidget {
  const _SheetItem({required this.item, required this.isNext});

  final _Item item;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final soft = BoutColors.soft(context);
    final tappable = !item.done && item.onTap != null;
    return Semantics(
      button: tappable,
      label: item.done
          ? L.of(context).firstWeekSemanticsDone(item.title)
          : item.title,
      hint: item.done ? null : item.subtitle,
      excludeSemantics: true,
      onTap: tappable ? item.onTap : null,
      child: PressScale(
        onTap: tappable ? item.onTap : null,
        pressedScale: 1,
        focusBorderRadius: BorderRadius.zero,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: BoutSizes.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: BoutTick(done: item.done, size: BoutSizes.rowTick),
                ),
                const SizedBox(width: BoutSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title,
                          style: isNext
                              ? BoutType.rowStrong()
                              : BoutType.row(color: item.done ? soft : null)),
                      if (isNext)
                        Text(item.subtitle, style: BoutType.small(color: soft)),
                    ],
                  ),
                ),
                if (tappable)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(AppIcons.caretRight,
                        size: BoutSizes.icon, color: BoutColors.ink),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final double value;
  final bool complete;
  const _Progress({required this.value, required this.complete});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MotionTokens.standard,
      curve: MotionTokens.count,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(Radii.chip),
        child: LinearProgressIndicator(
          value: v,
          minHeight: Insets.xs + Insets.xxs,
          backgroundColor: AppColors.track,
          color: complete ? AppColors.positive : AppColors.primary,
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final _Item item;
  final bool isNext;
  const _ItemRow({required this.item, required this.isNext});

  @override
  Widget build(BuildContext context) {
    final muted = AppAccessibility.textMuted(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : MotionTokens.fast;
    final tappable = !item.done && item.onTap != null;

    // A button that does the thing, not a checkbox: tapping never ticks the
    // item by itself, so announcing it as toggleable would be a lie. Whether
    // it is done rides along in the label instead.
    return Semantics(
      button: tappable,
      label: item.done
          ? L.of(context).firstWeekSemanticsDone(item.title)
          : item.title,
      hint: item.done ? null : item.subtitle,
      excludeSemantics: true,
      child: InkWell(
        onTap: tappable
            ? () {
                AppHaptics.tap();
                item.onTap!();
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.button),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppAccessibility.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.sm),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: duration,
                  child: Icon(
                    item.done ? AppIconsFill.checkCircle : item.icon,
                    key: ValueKey(item.done),
                    size: 22,
                    color: item.done
                        ? AppColors.positive
                        : isNext
                            ? AppColors.textPrimary
                            : muted,
                  ),
                ),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppType.callout(
                          weight: FontWeight.w700,
                          color: item.done ? muted : AppColors.textPrimary,
                        ).copyWith(
                          decoration:
                              item.done ? TextDecoration.lineThrough : null,
                          decorationColor: muted,
                        ),
                      ),
                      if (isNext) ...[
                        const SizedBox(height: Insets.xxs),
                        Text(
                          item.subtitle,
                          style: AppType.subhead(
                              color: AppAccessibility.textSecondary(context)),
                        ),
                      ],
                    ],
                  ),
                ),
                if (tappable)
                  Icon(
                    AppIcons.caretRight,
                    color: isNext ? AppColors.textSecondary : muted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
