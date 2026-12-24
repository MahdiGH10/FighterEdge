import 'package:flutter/material.dart';

import '../billing/subscription.dart';
import '../l10n/gen/app_localizations.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/poster.dart';
import '../training/corner_cues.dart';
import '../widgets/poster_live.dart';
import '../widgets/poster_type.dart';
import '../widgets/press_scale.dart';
import '../widgets/stat_card.dart';
import 'paywall_screen.dart';

/// The corner's note for the next round and a recovery note for the minute
/// you have now. Pro only (`Feature.cornerCoach`).
class CornerCueCard extends StatelessWidget {
  final CornerCue cue;
  const CornerCueCard({super.key, required this.cue});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: AppCard(
        accent: AppColors.textPrimary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              L.of(context).timerYourCorner,
              style: AppType.micro(
                weight: FontWeight.w800,
                color: AppAccessibility.textMuted(context),
                spacing: .8,
              ),
            ),
            const SizedBox(height: Insets.sm),
            Text(cue.tactical, style: AppType.headline()),
            const SizedBox(height: Insets.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.wind,
                    size: IconSizes.inline,
                    color: AppAccessibility.textSecondary(context)),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Text(
                    cue.recovery,
                    style: AppType.callout(
                        color: AppAccessibility.textSecondary(context)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What a free account sees in the rest instead of the cue: one quiet line,
/// never a blocking lock in the middle of a session.
class CornerCueTeaser extends StatelessWidget {
  const CornerCueTeaser({super.key});

  static double heightOf(BuildContext context, double width) {
    final text = PosterText.of(context, L.of(context).timerCornerTeaser,
            PosterType.body(), width - Insets.sm - IconSizes.row)
        .height;
    return text < AppAccessibility.minTouchTarget
        ? AppAccessibility.minTouchTarget
        : text;
  }

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      button: true,
      child: PressScale(
        focusBorderRadius: BorderRadius.zero,
        onTap: () => AppNavigation.push(
          context,
          AppRoutes.paywall,
          extra: const PaywallRouteArgs(
            highlight: Feature.cornerCoach,
            trigger: PaywallTrigger.cornerCoach,
          ),
          fallbackBuilder: (_) => const PaywallScreen(
            highlight: Feature.cornerCoach,
            trigger: PaywallTrigger.cornerCoach,
          ),
        ),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  L.of(context).timerCornerTeaser,
                  style: PosterType.body(color: ink.text),
                ),
              ),
              const SizedBox(width: Insets.sm),
              Icon(AppIcons.caretRight, size: IconSizes.row, color: ink.text),
            ],
          ),
        ),
      ),
    );
  }
}

/// The corner's note printed straight on the sheet of a live screen, large
/// enough to read standing up.
class CornerNote extends StatelessWidget {
  const CornerNote({super.key, required this.cue});

  final CornerCue cue;

  /// See [LiveBody.stops].
  static List<double> stopsOf(
          BuildContext context, CornerCue cue, double width) =>
      LiveNote.stopsOf(context, width,
          label: L.of(context).timerYourCorner,
          note: cue.tactical,
          detail: cue.recovery);

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: LiveNote(
          label: L.of(context).timerYourCorner,
          note: cue.tactical,
          detail: cue.recovery,
        ),
      );
}
