import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../screens/paywall_screen.dart';
import 'bout_sheet.dart';

/// The account's subscription state on Home, in one row of the sheet:
/// "Trial · N days left" during the store trial, or the read-only line once
/// access has ended. Nothing for a paid or unconfirmed account. Home shows the
/// two in different places, so each can be left out.
///
/// It only reads [AuthController.accessState], so it can never show a state
/// the server has not confirmed.
class AccessStatus extends StatelessWidget {
  const AccessStatus({super.key, this.trial = true, this.readOnly = true});

  final bool trial;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final access = auth.accessState;
    final effective = access.effective;
    if (effective == null) return const SizedBox.shrink();
    if (effective.isTrial) {
      final days = effective.trialDaysLeft(clock.now());
      if (days == null || !trial) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BoutRule.hair(),
          BoutLinkRow(
            title: L.of(context).trialChipDaysLeft(days),
            onTap: () => _openPaywall(context, PaywallTrigger.direct),
          ),
        ],
      );
    }
    // Read-only: but a purchase the store already accepted is "activating",
    // not "ended", while the server catches up.
    if (readOnly && access.isReadOnly && !auth.billingState.isPro) {
      return const ReadOnlyBanner();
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
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BoutNotice(
            message: l.readOnlyBanner,
            action: l.readOnlyBannerCta,
            onAction: () => _openPaywall(context, PaywallTrigger.readOnly),
          ),
          const BoutRule.hair(),
        ],
      ),
    );
  }
}
