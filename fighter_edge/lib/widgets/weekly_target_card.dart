import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/mat_theme.dart';
import 'mat_floor.dart';
import 'press_scale.dart';

/// This week against the weekly target: "3 of 5 done", what is next, and the
/// week streak. Tapping it opens the week to act on. Rest days are not in the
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
    required this.onOpenWeek,
    this.onOpenReview,
    this.showNext = true,
  });

  final int completed;
  final int planned;

  /// Sessions that make the week count; below [planned] on busy weeks.
  final int target;
  final int streakWeeks;

  /// The next session this week ("Thu", "Skill session"), if any.
  final String? nextDay;
  final String? nextTitle;
  final VoidCallback onOpenWeek;

  /// Set on review days while the week has not been reviewed.
  final VoidCallback? onOpenReview;

  /// Off when the day above has just said what is next.
  final bool showNext;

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
    final details = [
      if (planned > 0 && target < planned) l.weeklyCardTarget(target),
      if (streakWeeks > 0) l.weeklyCardStreak(streakWeeks),
    ];
    final label = Text(l.weeklyCardTitle.toUpperCase(), style: MatType.label());
    final count = Text(headline, style: MatType.section());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          child: PressScale(
            onTap: onOpenWeek,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(builder: (context, box) {
                  final words = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, count],
                  );
                  if (planned == 0) return words;
                  // One mat for every session of the week. They shrink beside
                  // the words, and go under them when the text is large.
                  final wordsWidth =
                      MatMeasure.width(context, headline, MatType.section()) +
                          Insets.lg;
                  final mat = min(
                    MatSizes.weekMat,
                    (box.maxWidth - wordsWidth + MatSizes.seam) / planned -
                        MatSizes.seam,
                  );
                  if (mat < MatSizes.weekMatMin) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        words,
                        const SizedBox(height: Insets.sm),
                        MatRow(
                          done: completed,
                          total: planned,
                          size: const Size.square(MatSizes.weekMatMin),
                          stretch: true,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: words),
                      MatRow(
                          done: completed,
                          total: planned,
                          size: Size.square(mat)),
                    ],
                  );
                }),
                if (showNext) ...[
                  const SizedBox(height: Insets.xs),
                  Text(next, style: MatType.body()),
                ],
                if (details.isNotEmpty) ...[
                  const SizedBox(height: Insets.xxs),
                  Text(details.join(' · '), style: MatType.secondary()),
                ],
              ],
            ),
          ),
        ),
        if (onOpenReview != null) ...[
          const SizedBox(height: Insets.md),
          _ReviewRow(label: l.weeklyCardReview, onTap: onOpenReview!),
        ],
      ],
    );
  }
}

/// The week is ready to be reviewed: a lit row, because it is waiting.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: PressScale(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: MatColors.pale,
              borderRadius: BorderRadius.circular(MatSizes.radius),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: MatSizes.row),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label,
                          style: MatType.body(
                              color: MatColors.deep, strong: true)),
                    ),
                    const Icon(AppIcons.caretRight,
                        size: IconSizes.inline, color: MatColors.deep),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
