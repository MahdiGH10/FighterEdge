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
import '../training/corner_cues.dart';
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
        accent: AppColors.warning,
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

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => openCornerPaywall(context),
      child: Row(
        children: [
          const Icon(AppIcons.megaphoneSimple,
              size: IconSizes.inline, color: AppColors.premium),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Text(
              L.of(context).timerCornerTeaser,
              style: AppType.subhead(
                  color: AppAccessibility.textSecondary(context)),
            ),
          ),
          Icon(AppIcons.caretRight, color: AppAccessibility.textMuted(context)),
        ],
      ),
    );
  }
}

/// What the corner between rounds is part of.
void openCornerPaywall(BuildContext context) => AppNavigation.push<void>(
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
    );
