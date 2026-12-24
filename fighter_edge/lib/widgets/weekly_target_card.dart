import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'poster_section.dart';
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
    this.ruled = true,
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

  /// Off when the sheet above already says what is next.
  final bool showNext;

  /// Whether a rule separates it from what is above.
  final bool ruled;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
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
    final count = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.weeklyCardTitle.toUpperCase(),
            style: PosterType.label(color: ink.soft)),
        const SizedBox(height: Insets.xxs),
        Text(headline, style: PosterType.count(color: ink.text)),
      ],
    );
    final blocks = _WeekBlocks(completed: completed, planned: planned);
    final stacked = AppAccessibility.isLargeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PosterSection(
          ruled: ruled,
          onTap: onOpenWeek,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (planned == 0 || stacked)
                count
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: count),
                    const SizedBox(width: Insets.md),
                    blocks,
                  ],
                ),
              if (showNext)
                Text(next, style: PosterType.secondary(color: ink.text)),
              if (details.isNotEmpty)
                Text(details.join(' · '),
                    style: PosterType.secondary(color: ink.soft)),
              if (planned > 0 && stacked) ...[
                const SizedBox(height: Insets.md),
                blocks,
              ],
            ],
          ),
        ),
        if (onOpenReview != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.lg),
            child: _ReviewRow(onTap: onOpenReview!),
          ),
      ],
    );
  }
}

/// One block a planned session, solid once it is done. The words beside it
/// say the same to a screen reader.
class _WeekBlocks extends StatelessWidget {
  const _WeekBlocks({required this.completed, required this.planned});

  final int completed;
  final int planned;

  /// Weeks with more sessions than this get narrower blocks.
  static const int _full = 4;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    final count = math.max(planned, completed);
    const span = _full * PosterTokens.weekBlockWidth +
        (_full - 1) * PosterTokens.weekBlockGap;
    final width = count <= _full
        ? PosterTokens.weekBlockWidth
        : (span - (count - 1) * PosterTokens.weekBlockGap) / count;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: PosterTokens.weekBlockGap),
            Container(
              width: width,
              height: PosterTokens.weekBlockHeight,
              decoration: BoxDecoration(
                color: i < completed ? color : null,
                border: Border.all(color: color, width: PosterTokens.outline),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The week is ready to be looked at: a solid row, the one selected thing in
/// this part of the sheet.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      container: true,
      button: true,
      child: PressScale(
        onTap: onTap,
        focusBorderRadius: BorderRadius.zero,
        child: Container(
          color: ink.text,
          constraints:
              const BoxConstraints(minHeight: PosterTokens.buttonOutlined),
          padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg, vertical: Insets.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(L.of(context).weeklyCardReview,
                    style: PosterType.button(color: ink.ground)),
              ),
              Icon(AppIcons.caretRight, size: IconSizes.row, color: ink.ground),
            ],
          ),
        ),
      ),
    );
  }
}
