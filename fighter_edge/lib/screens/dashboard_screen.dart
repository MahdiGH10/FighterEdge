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
import '../theme/poster.dart';
import '../widgets/access_status.dart';
import '../widgets/dev_message_card.dart';
import '../widgets/poster_section.dart';
import '../widgets/poster_type.dart';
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
    final ended = AccessStatus.isEnded(auth);
    // The poster is up on a day with something to do, and down on days off,
    // once the session is done, and when nothing can be started.
    final ink = today.isUp && !ended ? PosterInk.up : PosterInk.wall;
    final fightWeek = today.state == TodayState.fightWeek;
    final verify =
        auth.supportsEmailVerification && user != null && !user.emailVerified;
    final urgent = verify && auth.verificationStage == VerificationStage.urgent;
    // Directly under the title's heavy rule the first part needs no rule.
    final underTitle = !today.hasBill && !fightWeek;
    // Home answers one question: what do I do today? The list holds the day
    // and what applies to it; the one action is pinned under it, above the
    // tab bar, so it never scrolls away.
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: ink.overlay,
      child: PosterWipe(
        ink: ink,
        child: Column(
          children: [
            Expanded(
              child: _SheetEdge(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                      Insets.lg,
                      MediaQuery.paddingOf(context).top + Insets.md,
                      Insets.lg,
                      Insets.lg),
                  // Home is one short sheet, laid out whole.
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Only while a change was refused by the server.
                        const SyncNotice(),
                        // The date is the heading of the day; no "Today" above it.
                        Builder(
                          builder: (context) {
                            final style = PosterType.dateline(
                                color: PosterInk.of(context).text);
                            return Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: Insets.lg,
                              children: [
                                Text(DateFormat.MMMEd(locale).format(state.now),
                                    style: style),
                                Text(
                                    user?.displayName.isNotEmpty == true
                                        ? user!.displayName
                                        : l.dashboardFighter,
                                    style: style),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: Insets.md),
                        if (urgent) ...[
                          _VerificationRow(auth: auth),
                          const SizedBox(height: Insets.md),
                        ],
                        if (ended) const AccessStatus(),
                        const DevMessageCard(),
                        TodayHero(today: today),
                        if (fightWeek) const FightCountdownSection(lead: true),
                        if (firstRun.isActive)
                          FirstWeekChecklist(
                              key: checklistKey,
                              compact: true,
                              ruled: !underTitle,
                              onStartTour: onStartTour ?? () {},
                              onLogMeal: () => onNavigate(2),
                              onTrain: () => onNavigate(1)),
                        WeeklyTargetCard(
                          completed: week.completed,
                          planned: week.planned,
                          target: week.target,
                          streakWeeks: streakWeeks,
                          ruled: !underTitle || firstRun.isActive,
                          showNext: today.state != TodayState.recovery ||
                              nextThisWeek == null,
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
                                      builder: (_) => WeeklyReviewScreen(
                                          weekStart: reviewWeek)))
                              : null,
                        ),
                        TodayFuel(today: today),
                        // One fight line: the countdown while a fight is ahead,
                        // otherwise the quiet row that adds one.
                        if (!fightWeek) const FightCountdownSection(),
                        const AddFightRow(),
                        if (verify && !urgent)
                          PosterSection(
                              space: Insets.sm,
                              child: _VerificationRow(auth: auth)),
                        if (!ended) const AccessStatus(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            TodayActionBar(today: today),
          ],
        ),
      ),
    );
    if (Scaffold.maybeOf(context) != null) return page;
    return Scaffold(backgroundColor: ink.ground, body: page);
  }
}

/// A rule at the foot of the list while there is more below it, so a line cut
/// off by the pinned action reads as "scroll", not as a mistake.
class _SheetEdge extends StatefulWidget {
  const _SheetEdge({required this.child});

  final Widget child;

  @override
  State<_SheetEdge> createState() => _SheetEdgeState();
}

class _SheetEdgeState extends State<_SheetEdge> {
  bool _more = false;

  bool _read(ScrollMetrics metrics) {
    final more = metrics.axis == Axis.vertical && metrics.extentAfter > 1;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => n.depth == 0 && _read(n.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) => n.depth == 0 && _read(n.metrics),
        child: Stack(
          children: [
            widget.child,
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Opacity(opacity: _more ? 1 : 0, child: const PosterRule()),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerificationRow extends StatelessWidget {
  final AuthController auth;
  const _VerificationRow({required this.auth});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ink = PosterInk.of(context);
    final urgent = auth.verificationStage == VerificationStage.urgent;
    // Colour never carries this alone: an icon and the words say it too.
    return PosterRow(
      leading: Icon(AppIcons.warning,
          size: IconSizes.row, color: urgent ? ink.alert : ink.text),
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
