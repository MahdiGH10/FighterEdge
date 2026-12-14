import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../theme/app_icons.dart';

import '../auth/verification_gate.dart';
import '../controllers/auth_controller.dart';
import '../features/fight_camp/domain/calendar.dart';
import '../features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import '../features/training_plan/presentation/plan_controller.dart';
import '../features/training_plan/presentation/plan_labels.dart';
import '../features/weekly_review/domain/review_window.dart';
import '../features/weekly_review/presentation/weekly_review_screen.dart';
import '../l10n/gen/app_localizations.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../state/app_state.dart';
import '../state/first_run_controller.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/access_status.dart';
import '../widgets/dev_message_card.dart';
import '../widgets/stat_card.dart';
import '../widgets/sync_notice.dart';
import '../widgets/weekly_target_card.dart';
import 'auth/verify_email_screen.dart';
import 'first_run/first_week_checklist.dart';
import 'home/today_hero.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  final GlobalKey? checklistKey;
  final VoidCallback? onStartTour;

  const DashboardScreen({
    super.key,
    required this.onNavigate,
    this.checklistKey,
    this.onStartTour,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final auth = context.watch<AuthController>();
    final state = context.watch<AppState>();
    final firstRun = context.watch<FirstRunController>();
    final plan = context.watch<PlanController>();
    final user = auth.user;
    final week = plan.thisWeek;
    final streakWeeks = plan.weeklyStreak.count;
    final reviewWeek = plan.hasPlan ? ReviewWindow.weekFor(plan.today) : null;
    final reviewReady =
        reviewWeek != null && plan.reviewDecision(reviewWeek) == null;
    final upcoming = plan.nextSession;
    final nextThisWeek =
        upcoming != null && daysBetween(plan.thisWeekStart, upcoming.date) < 7
            ? upcoming
            : null;
    // The header says what day it is, which is more use than the word
    // "Dashboard" on the screen the bottom bar already calls Home.
    final locale = Localizations.localeOf(context).toString();
    // Home answers one question: what do I do today? The list holds the day
    // and what applies to it; the one action is pinned under it, above the
    // tab bar, so it never scrolls away.
    return ScreenScaffold.tab(
      title: l.dashboardToday,
      scrollsUnderHeader: true,
      body: Builder(
        builder: (context) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(Insets.lg,
                    MediaQuery.paddingOf(context).top, Insets.lg, Insets.lg),
                children: [
                  // Only while a change was refused by the server.
                  const SyncNotice(),
                  Text(DateFormat.MMMEd(locale).format(state.now),
                      style: AppType.subhead(
                          color: AppAccessibility.textSecondary(context))),
                  Text(
                      user?.displayName.isNotEmpty == true
                          ? user!.displayName
                          : l.dashboardFighter,
                      style: AppType.title1()),
                  const SizedBox(height: Insets.lg),
                  const AccessStatus(),
                  if (auth.supportsEmailVerification &&
                      user != null &&
                      !user.emailVerified) ...[
                    _VerificationBanner(auth: auth),
                    const SizedBox(height: Insets.md),
                  ],
                  const DevMessageCard(),
                  if (firstRun.isActive) ...[
                    FirstWeekChecklist(
                        key: checklistKey,
                        compact: true,
                        onStartTour: onStartTour ?? () {},
                        onLogMeal: () => onNavigate(2),
                        onTrain: () => onNavigate(1)),
                    const SizedBox(height: Insets.md),
                  ],
                  TodayHero(onNavigate: onNavigate),
                  const SizedBox(height: Insets.md),
                  WeeklyTargetCard(
                    completed: week.completed,
                    planned: week.planned,
                    target: week.target,
                    streakWeeks: streakWeeks,
                    nextDay: nextThisWeek == null
                        ? null
                        : PlanLabels.weekday(context, nextThisWeek.date),
                    nextTitle: nextThisWeek == null
                        ? null
                        : PlanLabels.title(l, nextThisWeek.session),
                    onOpenWeek: () => onNavigate(1),
                    onOpenReview: reviewReady
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) =>
                                    WeeklyReviewScreen(weekStart: reviewWeek)))
                        : null,
                  ),
                  const SizedBox(height: Insets.md),
                  // One fight line: the countdown while a fight is ahead,
                  // otherwise the quiet row that adds one.
                  const FightCountdownSection(),
                  const AddFightRow(),
                ],
              ),
            ),
            TodayActionBar(onNavigate: onNavigate),
          ],
        ),
      ),
    );
  }
}

class _VerificationBanner extends StatelessWidget {
  final AuthController auth;
  const _VerificationBanner({required this.auth});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final urgent = auth.verificationStage == VerificationStage.urgent;
    final tone = urgent ? AppColors.negative : AppColors.warning;
    // Colour never carries this alone: an icon and the words say it too.
    return AppCard(
        accent: tone,
        padding: const EdgeInsets.all(Insets.md),
        onTap: () => AppNavigation.push(context, AppRoutes.verifyEmail,
            fallbackBuilder: (_) => const VerifyEmailScreen()),
        child: Row(children: [
          Icon(AppIcons.warning, size: IconSizes.row, color: tone),
          const SizedBox(width: Insets.md),
          Expanded(
              child: Text(
                  urgent ? l.dashboardConfirmEmail : l.dashboardVerifyEmail,
                  style: AppType.callout())),
          const Icon(AppIcons.caretRight,
              size: IconSizes.row, color: AppColors.textSecondary),
        ]));
  }
}

/// A local avatar; never requires a network image.
class FighterAvatar extends StatelessWidget {
  final double size;
  const FighterAvatar({super.key, this.size = AppAccessibility.minTouchTarget});
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
          shape: BoxShape.circle, color: AppColors.surfaceElevated),
      child: Icon(AppIcons.user,
          size: size * .55, color: AppColors.textSecondary));
}
