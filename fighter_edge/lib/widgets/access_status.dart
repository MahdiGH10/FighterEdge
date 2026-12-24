import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../screens/paywall_screen.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'poster_section.dart';
import 'trial_chip.dart';

/// The account's subscription state on Home, in one line: a quiet
/// "Trial · N days left" row during the store trial, or the read-only banner
/// once access has ended. Nothing for a paid or unconfirmed account.
///
/// It only reads [AuthController.accessState], so it can never show a state
/// the server has not confirmed.
class AccessStatus extends StatelessWidget {
  const AccessStatus({super.key});

  /// Whether [AccessStatus] shows the read-only banner, which belongs at the
  /// top of a screen; the trial row belongs at its end.
  static bool isEnded(AuthController auth) {
    final access = auth.accessState;
    return access.effective != null &&
        !access.effective!.isTrial &&
        access.isReadOnly &&
        !auth.billingState.isPro;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final access = auth.accessState;
    final effective = access.effective;
    if (effective == null) return const SizedBox.shrink();
    if (effective.isTrial) {
      final days = effective.trialDaysLeft(clock.now());
      if (days == null) return const SizedBox.shrink();
      return PosterSection(
        space: Insets.sm,
        child: TrialChip(
          daysLeft: days,
          onTap: () => _openPaywall(context, PaywallTrigger.direct),
        ),
      );
    }
    // Read-only: but a purchase the store already accepted is "activating",
    // not "ended", while the server catches up.
    if (isEnded(auth)) {
      return const Padding(
        padding: EdgeInsets.only(bottom: Insets.xl),
        child: ReadOnlyBanner(),
      );
    }
    return const SizedBox.shrink();
  }
}

void _openPaywall(BuildContext context, PaywallTrigger trigger) {
  AppNavigation.push<void>(
    context,
    AppRoutes.paywall,
    extra: PaywallRouteArgs(trigger: trigger),
    fallbackBuilder: (_) => PaywallScreen(trigger: trigger),
  );
}

/// "Your data is saved. Subscribe to keep training." with a way to the
/// paywall. Calm, not an error: nothing was lost.
class ReadOnlyBanner extends StatelessWidget {
  const ReadOnlyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return PosterNotice(
      icon: AppIcons.lockSimple,
      message: l.readOnlyBanner,
      action: l.readOnlyBannerCta,
      onAction: () => _openPaywall(context, PaywallTrigger.readOnly),
    );
  }
}
