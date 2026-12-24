import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../screens/paywall_screen.dart';
import '../theme/app_theme.dart';
import 'mat_section.dart';

/// The account's subscription state on Home, in one line: "Trial · N days
/// left" during the store trial, or the read-only notice once access has
/// ended. Nothing for a paid or unconfirmed account.
///
/// Read-only concerns today and stands above it; a running trial does not and
/// is the last row, so Home asks for each part where it belongs.
///
/// It only reads [AuthController.accessState], so it can never show a state
/// the server has not confirmed.
class AccessStatus extends StatelessWidget {
  const AccessStatus({super.key})
      : _trial = true,
        _readOnly = true;
  const AccessStatus.trial({super.key})
      : _trial = true,
        _readOnly = false;
  const AccessStatus.readOnly({super.key})
      : _trial = false,
        _readOnly = true;

  final bool _trial;
  final bool _readOnly;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final access = auth.accessState;
    final effective = access.effective;
    if (effective == null) return const SizedBox.shrink();
    if (effective.isTrial) {
      final days = effective.trialDaysLeft(clock.now());
      if (days == null || !_trial) return const SizedBox.shrink();
      return MatLinkRow(
        title: L.of(context).trialChipDaysLeft(days),
        onTap: () => _openPaywall(context, PaywallTrigger.direct),
      );
    }
    // Read-only: but a purchase the store already accepted is "activating",
    // not "ended", while the server catches up.
    if (_readOnly && access.isReadOnly && !auth.billingState.isPro) {
      return const Padding(
        padding: EdgeInsets.only(bottom: Insets.lg),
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
    return MatNotice(
      text: l.readOnlyBanner,
      action: l.readOnlyBannerCta,
      onAction: () => _openPaywall(context, PaywallTrigger.readOnly),
    );
  }
}
