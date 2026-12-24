import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/bout_sheet.dart';
import 'bout_sheet.dart';
import 'fit_text.dart';
import 'press_scale.dart';

/// This week against the weekly target: "3 of 5 done" with a box per session,
/// what is next, and the week streak. Tapping it opens the week to act on. Rest days are not in the
/// numbers: only planned sessions count, and nothing here ever says "missed".
class WeeklyTargetCard extends StatelessWidget {
  const WeeklyTargetCard({
    super.key,
    required this.completed,
    required this.planned,
    required this.target,
    required this.streakWeeks,
    this.nextDay,
    this.nextTitle,
    this.showNext = true,
    required this.onOpenWeek,
    this.onOpenReview,
  });

  final int completed;
  final int planned;

  /// Sessions that make the week count; below [planned] on busy weeks.
  final int target;
  final int streakWeeks;

  /// The next session this week ("Thu", "Skill session"), if any.
  final String? nextDay;
  final String? nextTitle;

  /// Off when the sheet already names the next session above.
  final bool showNext;
  final VoidCallback onOpenWeek;

  /// Set on review days while the week has not been reviewed.
  final VoidCallback? onOpenReview;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final headline = planned == 0
        ? l.weeklyCardRestWeek
        : l.weeklyCardProgress(completed, planned);
    final next = nextDay != null && nextTitle != null
        ? l.weeklyCardNext(nextDay!, nextTitle!)
        : planned == 0
            ? l.weeklyCardRestWeekHint
            : completed >= planned
                ? l.weeklyCardAllDone
                : l.weeklyCardNothingLeft;
    final under = [
      if (showNext) next,
      if (planned > 0 && target < planned) l.weeklyCardTarget(target),
      if (streakWeeks > 0) l.weeklyCardStreak(streakWeeks),
    ];
    final soft = BoutType.small(color: BoutColors.soft(context));
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.weeklyCardTitle.toUpperCase(), style: BoutType.label()),
        const SizedBox(height: BoutSizes.xs),
        Text(headline, style: BoutType.figure()),
      ],
    );
    final ticks = BoutTicks(done: completed, total: planned);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          child: PressScale(
            onTap: onOpenWeek,
            pressedScale: 1,
            focusBorderRadius: BorderRadius.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: BoutSizes.md + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(builder: (context, constraints) {
                    final fits =
                        FitText.widthOf(context, headline, BoutType.figure()) +
                                BoutSizes.lg +
                                BoutTicks.widthOf(planned) <=
                            constraints.maxWidth;
                    return fits
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(child: words),
                              ticks,
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              words,
                              const SizedBox(height: BoutSizes.sm),
                              ticks,
                            ],
                          );
                  }),
                  if (under.isNotEmpty) ...[
                    const SizedBox(height: BoutSizes.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final line in under) Text(line, style: soft),
                            ],
                          ),
                        ),
                        // Opens the week in Train.
                        const Icon(AppIcons.caretRight,
                            size: BoutSizes.icon, color: BoutColors.ink),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (onOpenReview != null)
          Padding(
            padding: const EdgeInsets.only(bottom: BoutSizes.lg),
            child: BoutLinkRow(
              title: l.weeklyCardReview,
              filled: true,
              onTap: onOpenReview!,
            ),
          ),
      ],
    );
  }
}
