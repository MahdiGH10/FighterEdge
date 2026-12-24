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
import '../theme/bout_sheet.dart';
import '../widgets/access_status.dart';
import '../widgets/bout_sheet.dart';
import '../widgets/dev_message_card.dart';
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
    // The sheet is headed by the day itself: more use than the word "Home"
    // on the screen the bottom bar already calls that.
    final locale = Localizations.localeOf(context).toString();
    final today = TodayView.of(context, onNavigate: onNavigate);
    final verify =
        auth.supportsEmailVerification && user != null && !user.emailVerified;
    final urgent = verify && auth.verificationStage == VerificationStage.urgent;
    final content = AnnotatedRegion<SystemUiOverlayStyle>(
      value: BoutColors.barsOnPaper,
      child: ColoredBox(
        color: BoutColors.paper,
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(BoutSizes.margin,
                      BoutSizes.md, BoutSizes.margin, BoutSizes.xl),
                  children: [
                    _SheetHead(
                      date: DateFormat.MMMEd(locale).format(state.now),
                      name: user?.displayName.isNotEmpty == true
                          ? user!.displayName
                          : l.dashboardFighter,
                    ),
                    // Only while a change was refused by the server.
                    const SyncNotice(paper: true),
                    if (urgent) const _VerifyRow(urgent: true),
                    const AccessStatus(trial: false),
                    const DevMessageCard(),
                    TodayHero(onNavigate: onNavigate),
                    if (firstRun.isActive)
                      FirstWeekChecklist(
                          key: checklistKey,
                          compact: true,
                          onStartTour: onStartTour ?? () {},
                          onLogMeal: () => onNavigate(2),
                          onTrain: () => onNavigate(1)),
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
                      // On a day off the next session heads the sheet.
                      showNext: today.state != TodayState.recovery ||
                          today.session == null,
                      onOpenWeek: () => onNavigate(1),
                      onOpenReview: reviewReady
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => WeeklyReviewScreen(
                                      weekStart: reviewWeek)))
                          : null,
                    ),
                    const TodayFuel(),
                    // One fight line: the countdown while a fight is ahead,
                    // otherwise the quiet row that adds one. In fight week the
                    // countdown is at the top of the sheet.
                    if (today.state != TodayState.fightWeek)
                      const FightCountdownSection(),
                    const AddFightRow(),
                    if (verify && !urgent) const _VerifyRow(urgent: false),
                    const AccessStatus(readOnly: false),
                  ],
                ),
              ),
            ),
            TodayActionBar(onNavigate: onNavigate),
          ],
        ),
      ),
    );
    if (Scaffold.maybeOf(context) != null) return content;
    return Scaffold(backgroundColor: BoutColors.paper, body: content);
  }
}

/// The date, the athlete, and the heavy rule that starts the sheet.
class _SheetHead extends StatelessWidget {
  const _SheetHead({required this.date, required this.name});

  final String date;
  final String name;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A long name takes a line of its own.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: BoutSizes.lg,
            children: [
              Text(date, style: BoutType.date()),
              Text(name, style: BoutType.date(color: BoutColors.soft(context))),
            ],
          ),
          const SizedBox(height: BoutSizes.md),
          const BoutRule.thick(),
        ],
      );
}

/// Colour never carries this alone: an icon and the words say it too.
class _VerifyRow extends StatelessWidget {
  const _VerifyRow({required this.urgent});

  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final row = BoutLinkRow(
      title: urgent ? l.dashboardConfirmEmail : l.dashboardVerifyEmail,
      icon: AppIcons.warning,
      iconColor: BoutColors.warning,
      onTap: () => AppNavigation.push(context, AppRoutes.verifyEmail,
          fallbackBuilder: (_) => const VerifyEmailScreen()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children:
          urgent ? [row, const BoutRule.hair()] : [const BoutRule.hair(), row],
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
