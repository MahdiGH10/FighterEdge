import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../theme/mat_theme.dart';
import '../widgets/access_status.dart';
import '../widgets/dev_message_card.dart';
import '../widgets/mat_section.dart';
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
    final locale = Localizations.localeOf(context).toString();
    final today = TodayView.of(context, onNavigate: onNavigate);
    // An email that must be confirmed now stands above the day; until then it
    // is one of the last rows.
    final verify =
        auth.supportsEmailVerification && user != null && !user.emailVerified
            ? MatMargin(child: _VerificationRow(auth: auth))
            : null;
    final urgent = auth.verificationStage == VerificationStage.urgent;
    const gap = SizedBox(height: MatSizes.section);
    // Home answers one question: what do I do today? The day comes first, as
    // a floor to walk; the one action is pinned under it, above the tab bar,
    // so it never scrolls away.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: MatField.floor.overlay,
      child: MatGround(
        field: MatField.floor,
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(
                        top: Insets.md, bottom: Insets.xxl),
                    children: [
                      MatMargin(
                        child: _DateLine(
                          date: DateFormat.MMMEd(locale).format(state.now),
                          name: user?.displayName.isNotEmpty == true
                              ? user!.displayName
                              : l.dashboardFighter,
                        ),
                      ),
                      const SizedBox(height: Insets.lg),
                      // Only while a change was refused by the server.
                      const MatMargin(
                          child: SyncNotice(bottomSpacing: Insets.lg)),
                      const MatMargin(child: AccessStatus.readOnly()),
                      if (verify != null && urgent) ...[
                        verify,
                        const SizedBox(height: Insets.lg),
                      ],
                      const MatMargin(child: DevMessageCard()),
                      TodayHero(onNavigate: onNavigate),
                      if (firstRun.isActive) ...[
                        const SizedBox(height: Insets.lg),
                        FirstWeekChecklist(
                            key: checklistKey,
                            compact: true,
                            onStartTour: onStartTour ?? () {},
                            onLogMeal: () => onNavigate(2),
                            onTrain: () => onNavigate(1)),
                        const SizedBox(height: Insets.lg),
                      ] else
                        gap,
                      MatMargin(
                        child: WeeklyTargetCard(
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
                          showNext: switch (today.state) {
                            TodayState.recovery => nextThisWeek == null,
                            TodayState.noPlan => false,
                            _ => true,
                          },
                          onOpenWeek: () => onNavigate(1),
                          onOpenReview: reviewReady
                              ? () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) => WeeklyReviewScreen(
                                          weekStart: reviewWeek)))
                              : null,
                        ),
                      ),
                      const SizedBox(height: Insets.xl),
                      MatMargin(child: TodayFuel(onNavigate: onNavigate)),
                      // One fight line: the countdown while a fight is ahead
                      // (in fight week it is part of the day above),
                      // otherwise the quiet row that adds one.
                      if (today.state != TodayState.fightWeek)
                        const FightCountdownSection(top: MatSizes.section),
                      const MatMargin(child: AddFightRow()),
                      if (verify != null && !urgent) ...[
                        const SizedBox(height: Insets.sm),
                        verify,
                      ],
                      const MatMargin(child: AccessStatus.trial()),
                    ],
                  ),
                ),
                TodayActionBar(onNavigate: onNavigate),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The date, and whose day it is. A long name goes to a second line.
class _DateLine extends StatelessWidget {
  const _DateLine({required this.date, required this.name});

  final String date;
  final String name;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Insets.lg,
          children: [
            Text(date, style: MatType.small()),
            Text(name, style: MatType.small(color: MatColors.soft)),
          ],
        ),
      );
}

class _VerificationRow extends StatelessWidget {
  final AuthController auth;
  const _VerificationRow({required this.auth});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final urgent = auth.verificationStage == VerificationStage.urgent;
    // Colour never carries this alone: an icon and the words say it too.
    return MatLinkRow(
      icon: AppIcons.warning,
      iconColor: urgent ? MatColors.error : MatColors.warning,
      title: urgent ? l.dashboardConfirmEmail : l.dashboardVerifyEmail,
      onTap: () => AppNavigation.push(context, AppRoutes.verifyEmail,
          fallbackBuilder: (_) => const VerifyEmailScreen()),
    );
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
