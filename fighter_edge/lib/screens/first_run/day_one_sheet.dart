import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../billing/subscription.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../features/training_plan/presentation/plan_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/glass_sheet.dart';
import '../../widgets/premium_effects.dart';
import '../../widgets/primary_button.dart';

/// The welcome after a started trial: today's session (or the next one),
/// what is now unlocked, and one button. Shown once per account, on Home.
Future<void> showDayOneSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const DayOneSheet(),
  );
}

class DayOneSheet extends StatelessWidget {
  const DayOneSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    final plan = context.watch<PlanController>();
    final today = plan.todayRow;
    final row = today ?? plan.nextSession;
    final session = row?.session;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Insets.xl),
        child: Column(
          key: const ValueKey('day-one-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumReveal(
              child: Text(l.dayOneTitle, style: AppType.largeTitle()),
            ),
            const SizedBox(height: Insets.sm),
            PremiumReveal(
              index: 1,
              child: Text(l.dayOneIntro, style: AppType.body(color: secondary)),
            ),
            if (row != null && session != null) ...[
              const SizedBox(height: Insets.lg),
              PremiumReveal(
                index: 2,
                child: Semantics(
                  container: true,
                  child: Container(
                    key: const ValueKey('day-one-session'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(Insets.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(Radii.card),
                      border:
                          Border.all(color: AppAccessibility.border(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (today != null ? l.dayOneToday : l.dayOneNextUp)
                              .toUpperCase(),
                          style: AppType.micro(color: AppColors.emberSoft),
                        ),
                        const SizedBox(height: Insets.xs),
                        Text(
                          l.dayOneSessionLine(
                            PlanLabels.weekday(context, row.date),
                            PlanLabels.title(l, session),
                          ),
                          style: AppType.title2(),
                        ),
                        const SizedBox(height: Insets.xxs),
                        Text(PlanLabels.subtitle(l, session),
                            style: AppType.subhead(color: secondary)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: Insets.lg),
            PremiumReveal(
              index: 3,
              child: Text(l.dayOneUnlocked.toUpperCase(),
                  style: AppType.micro(color: AppColors.emberSoft)),
            ),
            const SizedBox(height: Insets.sm),
            PremiumReveal(
              index: 4,
              child: Column(
                children: [
                  _UnlockedRow(
                    icon: Feature.cornerCoach.icon,
                    text: l.dayOneUnlockSession,
                  ),
                  const SizedBox(height: Insets.sm),
                  _UnlockedRow(
                    icon: Feature.fullTechniqueLibrary.icon,
                    text: l.dayOneUnlockDrills,
                  ),
                  const SizedBox(height: Insets.sm),
                  _UnlockedRow(
                    icon: AppIcons.chartLineUp,
                    text: l.dayOneUnlockReview,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.xl),
            PrimaryButton(
              l.dayOneStart,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnlockedRow extends StatelessWidget {
  const _UnlockedRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              color: AppAccessibility.textSecondary(context),
              size: IconSizes.row),
          const SizedBox(width: Insets.md),
          Expanded(child: Text(text, style: AppType.callout())),
        ],
      ),
    );
  }
}
