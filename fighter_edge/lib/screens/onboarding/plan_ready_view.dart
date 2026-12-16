import 'package:flutter/material.dart';

import '../../features/edge_fuel/domain/models/nutrition_enums.dart';
import '../../features/edge_fuel/domain/models/nutrition_target.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../observability/telemetry.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_icons.dart';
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

  /// Guest mode: there is no account yet, so the way on is making one to keep
  /// the plan, not the paywall. Set together with [onSignIn]; [onStartTrial]
  /// is then not used.
  final VoidCallback? onSavePlan;

  /// Guest mode: someone who already has an account signs in instead.
  final VoidCallback? onSignIn;

  /// The plan was just saved to the account made from this screen. A line
  /// says so, in the page itself: a snackbar would sit on the docked action.
  final bool saved;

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
    this.onSavePlan,
    this.onSignIn,
    this.saved = false,
    this.trialDays,
  });

  bool get _guest => onSavePlan != null;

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
            if (_guest) ...[
              PrimaryButton(
                l.planReadySavePlan,
                expand: true,
                onPressed: isBusy ? null : onSavePlan,
              ),
              if (onSignIn case final signIn?) ...[
                const SizedBox(height: Insets.sm),
                GhostButton(
                  l.startHaveAccount,
                  expand: true,
                  onPressed: isBusy ? null : signIn,
                ),
              ],
            ] else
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
              if (saved) ...[
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      const ExcludeSemantics(
                        child: Icon(
                          AppIconsFill.checkCircle,
                          size: IconSizes.row,
                          color: AppColors.positive,
                        ),
                      ),
                      const SizedBox(width: Insets.sm),
                      Expanded(
                        child: Text(
                          l.planReadySaved,
                          style: AppType.subhead(
                            weight: FontWeight.w700,
                            color: AppColors.positive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.md),
              ],
              Text(
                l.planReadyTitle,
                style: AppType.largeTitle(),
              ),
              const SizedBox(height: Insets.md),
              Text(
                l.planReadyExplanation,
                style: AppType.callout(color: AppColors.textSecondary),
              ),
              if (_guest) ...[
                const SizedBox(height: Insets.sm),
                Text(
                  l.planReadyGuestNote,
                  style: AppType.callout(color: AppColors.textSecondary),
                ),
              ],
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
