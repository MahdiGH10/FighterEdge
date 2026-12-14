import 'package:flutter/material.dart';

import '../../features/edge_fuel/domain/models/nutrition_enums.dart';
import '../../features/edge_fuel/domain/models/nutrition_target.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../observability/telemetry.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/premium_effects.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stat_card.dart';
import '../auth/auth_widgets.dart';
import '../paywall_screen.dart';
import 'onboarding_widgets.dart';
import 'plan_week_preview.dart';

class CompletedOnboardingPlan {
  final NutritionTarget? target;
  final NutritionGoal nutritionGoal;
  final String campGoal;
  final String level;
  final int days;

  const CompletedOnboardingPlan({
    required this.target,
    required this.nutritionGoal,
    required this.campGoal,
    required this.level,
    required this.days,
  });
}

class PlanReadyView extends StatelessWidget {
  final CompletedOnboardingPlan plan;
  final bool isBusy;

  /// Account management remains reachable when this build has no store.
  final VoidCallback? onContinueReadOnly;

  /// Opens the paywall: the entry gate, not an upsell.
  final VoidCallback onStartTrial;

  /// The store's free-trial length for the plan the gate will offer, or null
  /// when the store offers none (or has not answered). The button only says
  /// "free" when this is set.
  final int? trialDays;

  const PlanReadyView({
    super.key,
    required this.plan,
    required this.isBusy,
    this.onContinueReadOnly,
    required this.onStartTrial,
    this.trialDays,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final target = plan.target;
    final large = AppAccessibility.isLargeText(context);
    final macros = [
      _PlanMetric(
          label: l.nutritionProtein, amount: target?.proteinGrams, suffix: 'g'),
      _PlanMetric(
          label: l.nutritionCarbs, amount: target?.carbGrams, suffix: 'g'),
      _PlanMetric(
          label: l.nutritionFats, amount: target?.fatGrams, suffix: 'g'),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      // The way in is docked at the bottom; the week and the macros scroll
      // above it.
      bottomNavigationBar: AuthActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryButton(
              TrialGate.ctaLabel(l, trialDays),
              expand: true,
              onPressed: isBusy
                  ? null
                  : () {
                      Telemetry.fromContext(context).track(
                        TelemetryEvent.premiumCtaTapped,
                        parameters: {
                          'surface': 'plan_ready',
                          'access': 'free',
                        },
                      );
                      onStartTrial();
                    },
            ),
            if (onContinueReadOnly case final continueReadOnly?) ...[
              const SizedBox(height: Insets.sm),
              GhostButton(
                l.planReadyReadOnly,
                expand: true,
                onPressed: isBusy ? null : continueReadOnly,
              ),
            ],
          ],
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Insets.lg,
              Insets.xxl,
              Insets.lg,
              Insets.xl,
            ),
            children: [
              Text(
                l.planReadyTitle,
                style: AppType.largeTitle(),
              ),
              const SizedBox(height: Insets.md),
              Text(
                l.planReadyExplanation,
                style: AppType.callout(color: AppColors.textSecondary),
              ),
              const SizedBox(height: Insets.lg),
              PlanPreviewCard(
                campGoal: plan.campGoal,
                nutritionGoal: plan.nutritionGoal,
                level: plan.level,
                days: plan.days,
              ),
              const SizedBox(height: Insets.lg),
              const PlanWeekPreview(),
              const SizedBox(height: Insets.xl),
              if (target?.isSuccess == true)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PlanMetric(
                        label: l.planReadyCalories,
                        amount: target!.targetCalories,
                        suffix: ' kcal',
                      ),
                      const SizedBox(height: Insets.lg),
                      if (large)
                        ...macros.map(
                          (metric) => Padding(
                            padding: const EdgeInsets.only(bottom: Insets.md),
                            child: metric,
                          ),
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final metric in macros)
                              Expanded(child: metric),
                          ],
                        ),
                    ],
                  ),
                )
              else
                Text(
                  l.planReadyMissingTarget,
                  style: AppType.callout(color: AppColors.textSecondary),
                ),
              const SizedBox(height: Insets.xl),
              Text(
                l.planReadyDisclaimer,
                style: AppType.micro(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanMetric extends StatelessWidget {
  final String label;
  final int? amount;
  final String suffix;
  const _PlanMetric({
    required this.label,
    required this.amount,
    required this.suffix,
  });
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(amount == null ? '—' : '$amount$suffix',
              style: AppType.title2()),
          const SizedBox(height: Insets.xxs),
          Text(label, style: AppType.subhead(color: AppColors.textSecondary)),
        ],
      );
}
