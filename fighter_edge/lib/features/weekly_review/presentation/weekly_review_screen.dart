import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../l10n/decimal_format.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_accessibility.dart';
import '../../../theme/app_haptics.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/glass_surface.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/skeleton.dart';
import '../../../widgets/stat_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../theme/app_icons.dart';
import '../../edge_fuel/data/edge_fuel_repository.dart';
import '../../edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../../edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../../edge_fuel/presentation/widgets/fuel_week_card.dart';
import '../../fight_camp/presentation/fight_camp_controller.dart';
import '../../training_plan/presentation/plan_controller.dart';
import '../domain/weekly_review.dart';
import 'weekly_review_builder.dart';
import 'weekly_target_acceptance.dart';

/// The weekly review: what the week held, and one recommendation the athlete
/// accepts or declines. Nothing changes until they accept.
class WeeklyReviewScreen extends StatefulWidget {
  const WeeklyReviewScreen({super.key, required this.weekStart});

  /// The Monday of the week under review.
  final DateTime weekStart;

  @override
  State<WeeklyReviewScreen> createState() => _WeeklyReviewScreenState();
}

class _WeeklyReviewScreenState extends State<WeeklyReviewScreen> {
  Future<WeeklyReview>? _review;

  /// Whether the food and weight parts of the review are shown. Decided once,
  /// as soon as the athlete's nutrition choice is known (it is read at
  /// start-up, so this is usually the first frame). A paused review never
  /// reads the food log or the weigh-ins at all.
  bool _showNutrition = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final locale = Localizations.localeOf(context).toString();
    final mode = context.watch<NutritionModeController>();
    final plan = context.watch<PlanController>();
    final state = context.watch<AppState>();
    final fuel = context.watch<EdgeFuelController>();
    final includeNutrition = mode.loaded && mode.numbersVisible;
    final unavailable = plan.planRead.isFailed ||
        plan.planRead.isStale ||
        state.trainingLogRead.isFailed ||
        state.trainingLogRead.isStale ||
        (includeNutrition &&
            (state.weightRead.isFailed ||
                state.weightRead.isStale ||
                fuel.readsUnavailable));
    final loading = !mode.loaded ||
        plan.planRead.isLoading ||
        state.trainingLogRead.isLoading ||
        (includeNutrition && (state.weightRead.isLoading || fuel.readsLoading));
    if (unavailable) return _readError(l);
    if (loading) {
      return ScreenScaffold(
        title: l.reviewTitle,
        showBack: true,
        body: const _ReviewSkeleton(),
      );
    }
    if (_review == null) {
      _showNutrition = mode.numbersVisible;
      _review = buildWeeklyReview(
        includeNutrition: _showNutrition,
        weekStartDay: widget.weekStart,
        plan: plan,
        state: state,
        fuel: fuel,
        fightCamp: context.read<FightCampController>(),
      );
    }
    return FutureBuilder<WeeklyReview>(
      future: _review,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _readError(l);
        final review = snapshot.data;
        return ScreenScaffold(
          title: l.reviewTitle,
          showBack: true,
          bottomNav: review == null ? null : _ReviewActions(review: review),
          body: review == null
              ? const _ReviewSkeleton()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                      Insets.lg, Insets.none, Insets.lg, Insets.xxl),
                  children: [
                    Text(
                      l.reviewWeekOf(
                          DateFormat.MMMd(locale).format(review.weekStart)),
                      style: AppType.subhead(
                          color: AppAccessibility.textSecondary(context)),
                    ),
                    const SizedBox(height: Insets.md),
                    _TrainingSection(review: review),
                    const SizedBox(height: Insets.md),
                    if (_showNutrition) ...[
                      _FoodSection(review: review, weekStart: widget.weekStart),
                      const SizedBox(height: Insets.md),
                      _WeightSection(review: review),
                      const SizedBox(height: Insets.md),
                    ],
                    _RecommendationSection(
                        review: review, nutritionShown: _showNutrition),
                    const SizedBox(height: Insets.md),
                    if (_showNutrition)
                      Text(
                        l.reviewTargetsDisclaimer,
                        style: AppType.micro(
                            color: AppAccessibility.textSecondary(context)),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Widget _readError(L l) => ScreenScaffold(
        title: l.reviewTitle,
        showBack: true,
        body: ListView(children: [
          EmptyState(
            icon: AppIcons.warningCircle,
            title: l.reviewUnavailableTitle,
            message: l.reviewUnavailableBody,
            actionLabel: l.commonRetry,
            onAction: () {
              context.read<PlanController>().retryPlanRead();
              context.read<AppState>().retryReviewReads();
              if (context.read<NutritionModeController>().numbersVisible) {
                context.read<EdgeFuelController>().retryReads();
              }
              setState(() => _review = null);
            },
          ),
        ]),
      );
}

/// The review while its reads land: the week line, then the training, food,
/// weight and recommendation cards at roughly their real heights, so the page
/// does not jump when the review arrives.
class _ReviewSkeleton extends StatelessWidget {
  const _ReviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            Insets.lg, Insets.none, Insets.lg, Insets.xxl),
        // Clipped, never scrolled: a short screen or large text must not
        // overflow a placeholder.
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBox.line(width: 120),
              const SizedBox(height: Insets.md),
              for (final height in const [
                AppAccessibility.minTouchTarget + Insets.xl,
                AppAccessibility.minTouchTarget * 3,
                AppAccessibility.minTouchTarget + Insets.xl,
              ]) ...[
                SkeletonBox(height: height, radius: Radii.card),
                const SizedBox(height: Insets.md),
              ],
              const SkeletonBox(
                  height: AppAccessibility.minTouchTarget * 2,
                  radius: Radii.hero),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingSection extends StatelessWidget {
  const _TrainingSection({required this.review});
  final WeeklyReview review;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = review.training;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.reviewTraining, style: AppType.headline()),
          const SizedBox(height: Insets.xs),
          Text(
            t.planned == 0
                ? l.weeklyCardRestWeek
                : l.reviewSessionsDone(t.completed, t.planned),
            style: AppType.title1(),
          ),
          if (t.planned > 0 && t.target < t.planned) ...[
            const SizedBox(height: Insets.xs),
            Text(l.weeklyCardTarget(t.target),
                style: AppType.subhead(
                    color: AppAccessibility.textSecondary(context))),
          ],
        ],
      ),
    );
  }
}

class _FoodSection extends StatelessWidget {
  const _FoodSection({required this.review, required this.weekStart});
  final WeeklyReview review;
  final DateTime weekStart;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final n = review.nutrition;
    final secondary = AppAccessibility.textSecondary(context);
    final fuel = context.watch<EdgeFuelController>();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.reviewFood, style: AppType.headline()),
          const SizedBox(height: Insets.sm),
          if (n.targetCalories == null)
            Text(l.reviewFoodNoTarget, style: AppType.callout(color: secondary))
          else ...[
            FuelWeekCard(
              key: ValueKey('review-fuel-$weekStart'),
              edgeFuel: fuel,
              embedded: true,
              now: DateTime(weekStart.year, weekStart.month, weekStart.day + 6),
            ),
            const SizedBox(height: Insets.md),
            Text(
              n.averageCalories == null
                  ? l.reviewFoodNoLogs
                  : l.reviewFoodAverage(n.averageCalories!, n.targetCalories!),
              style: AppType.callout(color: secondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeightSection extends StatelessWidget {
  const _WeightSection({required this.review});
  final WeeklyReview review;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final state = context.watch<AppState>();
    final locale = Localizations.localeOf(context).toString();
    final w = review.weight;
    final secondary = AppAccessibility.textSecondary(context);
    String change(double kg) {
      final shown = state.displayWeight(kg);
      final sign = shown > 0 ? '+' : '';
      return '$sign${formatFixedDecimal(shown, locale)} ${state.weightUnitLabel}';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.reviewWeight, style: AppType.headline()),
          const SizedBox(height: Insets.xs),
          if (w.changeKg == null)
            Text(l.reviewWeightNoData, style: AppType.callout(color: secondary))
          else ...[
            Text(change(w.changeKg!), style: AppType.title1()),
            const SizedBox(height: Insets.xs),
            Text(
              w.expectedChangeKg == null
                  ? l.reviewWeightNoPath
                  : l.reviewWeightPath(change(w.expectedChangeKg!)),
              style: AppType.callout(color: secondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecommendationSection extends StatelessWidget {
  const _RecommendationSection({
    required this.review,
    required this.nutritionShown,
  });
  final WeeklyReview review;

  /// False while nutrition is paused: a hold then says nothing about food.
  final bool nutritionShown;

  String _sentence(L l) {
    final r = review.recommendation;
    switch (r.kind) {
      case RecommendationKind.moveSession:
        return l.reviewRecMoveSession;
      case RecommendationKind.adjustCalories:
        return r.calorieDelta < 0
            ? l.reviewRecLower(-r.calorieDelta)
            : l.reviewRecRaise(r.calorieDelta);
      case RecommendationKind.hold:
        if (!nutritionShown) return l.reviewHoldPaused;
        return switch (r.reason) {
          ReviewReason.onPath => l.reviewHoldOnPath,
          ReviewReason.noTarget => l.reviewHoldNoTarget,
          ReviewReason.needMoreLogs => l.reviewHoldNeedLogs,
          ReviewReason.intakeOffTarget => l.reviewHoldIntake,
          ReviewReason.noWeightPath => l.reviewHoldNoPath,
          ReviewReason.atFloor => l.reviewHoldFloor,
          _ => l.reviewHoldOnPath,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final plan = context.watch<PlanController>();
    final decision = plan.reviewDecision(review.weekStart);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.reviewRecommendation, style: AppType.headline()),
          const SizedBox(height: Insets.sm),
          Text(_sentence(l), style: AppType.title1()),
          if (decision != null)
            Padding(
              padding: const EdgeInsets.only(top: Insets.md),
              child: Text(
                decision == ReviewDecision.accepted
                    ? l.reviewAccepted
                    : l.reviewKept,
                style: AppType.subhead(
                    color: AppAccessibility.textSecondary(context)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The choice stays in reach while the athlete reads the week's evidence.
class _ReviewActions extends StatefulWidget {
  const _ReviewActions({required this.review});
  final WeeklyReview review;

  @override
  State<_ReviewActions> createState() => _ReviewActionsState();
}

class _ReviewActionsState extends State<_ReviewActions> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final decision =
        context.watch<PlanController>().reviewDecision(widget.review.weekStart);
    final actionable =
        widget.review.recommendation.kind != RecommendationKind.hold;
    final canWrite = context.watch<AppState>().canWrite;
    final largeText = AppAccessibility.isLargeText(context);
    final dockHeight = largeText && decision == null && actionable && canWrite
        ? AppAccessibility.minTouchTarget +
            AppAccessibility.minTouchTarget +
            Insets.lg +
            Insets.lg +
            Insets.sm +
            Insets.lg +
            Insets.lg
        : AppAccessibility.minTouchTarget + Insets.lg + Insets.lg;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: dockHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.backgroundRaised,
            border: Border(
                top: BorderSide(color: AppAccessibility.border(context))),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: decision != null || !canWrite
                ? PrimaryButton(l.reviewGotIt,
                    expand: true,
                    onPressed: () => Navigator.of(context).maybePop())
                : !actionable
                    ? PrimaryButton(l.reviewGotIt,
                        expand: true, onPressed: () => _keep(context))
                    : largeText
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PrimaryButton(l.reviewAccept,
                                  expand: true,
                                  onPressed:
                                      _saving ? null : () => _accept(context)),
                              const SizedBox(height: Insets.sm),
                              GhostButton(l.reviewKeepCurrent,
                                  expand: true,
                                  onPressed:
                                      _saving ? null : () => _keep(context)),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                  child: GhostButton(l.reviewKeepCurrent,
                                      expand: true,
                                      onPressed: _saving
                                          ? null
                                          : () => _keep(context))),
                              const SizedBox(width: Insets.sm),
                              Expanded(
                                  child: PrimaryButton(l.reviewAccept,
                                      expand: true,
                                      onPressed: _saving
                                          ? null
                                          : () => _accept(context))),
                            ],
                          ),
          ),
        ),
      ),
    );
  }

  void _keep(BuildContext context) {
    context
        .read<PlanController>()
        .recordReview(widget.review.weekStart, ReviewDecision.kept);
    Navigator.of(context).maybePop();
  }

  Future<void> _accept(BuildContext context) async {
    // A read-only account is sent to the paywall instead; the calorie change
    // below saves a target without going through the plan.
    if (!context.read<AppState>().requireWrite()) return;
    final plan = context.read<PlanController>();
    final r = widget.review.recommendation;
    switch (r.kind) {
      case RecommendationKind.moveSession:
        final row =
            plan.rows.where((row) => row.session.id == r.sessionId).firstOrNull;
        if (row != null && plan.canMoveToToday(row)) {
          plan.move(row.session, plan.today);
        }
      case RecommendationKind.adjustCalories:
        final fuel = context.read<EdgeFuelController>();
        final userId = context.read<AuthController>().user?.id;
        final target = fuel.target;
        final profile = fuel.draft?.toProfile();
        if (target == null || profile == null || userId == null) {
          _showSaveError(L.of(context).reviewCannotAdjust);
          return;
        }
        setState(() => _saving = true);
        try {
          final accepted = await WeeklyTargetAcceptance.accept(
            repository: context.read<EdgeFuelRepository>(),
            plan: plan,
            userId: userId,
            weekStart: widget.review.weekStart,
            target: target,
            profile: profile,
            deltaKcal: r.calorieDelta,
            now: context.read<AppState>().now,
          );
          if (!context.mounted) return;
          if (!accepted) {
            _showSaveError(L.of(context).reviewCannotAdjust);
            return;
          }
          AppHaptics.success();
          Navigator.of(context).maybePop();
        } catch (_) {
          if (context.mounted) {
            _showSaveError(L.of(context).reviewSaveFailed);
          }
        } finally {
          if (mounted) setState(() => _saving = false);
        }
        return;
      case RecommendationKind.hold:
        break;
    }
    if (!context.mounted) return;
    plan.recordReview(widget.review.weekStart, ReviewDecision.accepted);
    AppHaptics.success();
    Navigator.of(context).maybePop();
  }

  void _showSaveError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
