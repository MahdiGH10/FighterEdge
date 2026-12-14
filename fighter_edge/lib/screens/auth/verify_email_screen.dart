import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_icons.dart';

import '../../auth/verification_gate.dart';
import '../../controllers/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_haptics.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/premium_effects.dart';
import '../../widgets/primary_button.dart';
import 'auth_widgets.dart';

/// The screen that asks the user to confirm their email address.
///
/// Appears in two situations: reached deliberately from the dashboard banner,
/// and — once the account is [VerificationStage.blocking] — as the thing
/// standing between the user and the app.
///
/// The user never comes back here to tell us they are done. They tap a link in
/// a mail app, which on modern Firebase cannot reliably deep-link back into a
/// running app (Dynamic Links shut down in 2025). So this screen watches
/// instead: while it is open it re-reads the account every few seconds and
/// advances by itself the moment the address goes verified. That is both
/// simpler than deep links and more reliable, because it works no matter where
/// the link was opened — desktop mail client, another phone, anywhere.
class VerifyEmailScreen extends StatefulWidget {
  /// When true the user cannot dismiss this screen; their only ways out are
  /// verifying or signing out. Set for [VerificationStage.blocking].
  final bool blocking;

  const VerifyEmailScreen({super.key, this.blocking = false});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  /// Fast enough that the app feels like it noticed, slow enough not to hammer
  /// the auth backend while someone hunts through their spam folder.
  static const _pollInterval = Duration(seconds: 3);

  Timer? _poll;
  Timer? _cooldownTicker;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimers();
  }

  void _startTimers() {
    _poll = Timer.periodic(_pollInterval, (_) => _check());
    // Drives the countdown label only; the cooldown itself is time-based, so a
    // missed tick cannot desynchronise it.
    _cooldownTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted &&
            context.read<AuthController>().resendCooldownSeconds > 0) {
          setState(() {});
        }
      },
    );
  }

  void _stopTimers() {
    _poll?.cancel();
    _poll = null;
    _cooldownTicker?.cancel();
    _cooldownTicker = null;
  }

  // Polling every 3 seconds is wasted battery and network while the app sits
  // in the background — nobody is watching this screen for the result (audit
  // P-9). Stop on the way out, and check once immediately on the way back in,
  // in case the link was confirmed while backgrounded.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_verified) return;
    if (state == AppLifecycleState.resumed) {
      if (_poll == null) {
        _startTimers();
        unawaited(_check());
      }
    } else if (state == AppLifecycleState.paused) {
      _stopTimers();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimers();
    super.dispose();
  }

  Future<void> _check() async {
    if (!mounted || _verified) return;
    final verified =
        await context.read<AuthController>().refreshVerificationStatus();
    if (!mounted || !verified) return;
    setState(() => _verified = true);
    _poll?.cancel();
    AppHaptics.success();
  }

  Future<void> _resend() async {
    final auth = context.read<AuthController>();
    try {
      await auth.sendEmailVerification();
      if (!mounted) return;
      showAuthMessage(context, L.of(context).verifyEmailSent);
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAuthError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final email = auth.user?.email ?? '';

    return PopScope(
      // A blocking prompt that a back gesture dismisses is not a prompt.
      canPop: !widget.blocking,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: AppBackground(
          child: SafeArea(
            child: _verified
                ? _VerifiedView(onContinue: _leave)
                : _WaitingView(
                    email: email,
                    blocking: widget.blocking,
                    isBusy: auth.isBusy,
                    cooldownSeconds: auth.resendCooldownSeconds,
                    onResend: auth.canResendVerification && !auth.isBusy
                        ? _resend
                        : null,
                    onCheckNow: _check,
                    onSignOut: () => auth.signOut(),
                    onNotNow: widget.blocking ? null : () => _leave(),
                  ),
          ),
        ),
      ),
    );
  }

  void _leave() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    // When this screen is the blocking gate it is not on a route of its own —
    // the gate rebuilds past it once the user is verified.
  }
}

class _WaitingView extends StatelessWidget {
  final String email;
  final bool blocking;
  final bool isBusy;
  final int cooldownSeconds;
  final VoidCallback? onResend;
  final VoidCallback onCheckNow;
  final VoidCallback onSignOut;
  final VoidCallback? onNotNow;

  const _WaitingView({
    required this.email,
    required this.blocking,
    required this.isBusy,
    required this.cooldownSeconds,
    required this.onResend,
    required this.onCheckNow,
    required this.onSignOut,
    required this.onNotNow,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AuthPinnedColumn(
      content: [
        const _StatusCircle(
          fill: AppColors.surfaceElevated,
          icon: AppIcons.envelopeSimple,
          iconColor: AppColors.textPrimary,
        ),
        const SizedBox(height: Insets.xl),
        Text(
          blocking ? l.verifyTitleBlocking : l.verifyTitle,
          style: AppType.title1(),
        ),
        const SizedBox(height: Insets.sm),
        Text(
          email.isEmpty ? l.verifyBodyNoEmail : l.verifyBodyWithEmail(email),
          style:
              AppType.callout(color: AppAccessibility.textSecondary(context)),
        ),
        if (blocking) ...[
          const SizedBox(height: Insets.md),
          Text(
            l.verifyBlockingNote,
            style: AppType.subhead(color: AppAccessibility.textMuted(context)),
          ),
        ],
        const SizedBox(height: Insets.xl),
        Row(
          children: [
            const SizedBox(
              width: Insets.lg,
              height: Insets.lg,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppColors.textMuted),
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: Text(l.verifyWaiting,
                  style: AppType.subhead(
                      color: AppAccessibility.textMuted(context))),
            ),
          ],
        ),
      ],
      actions: [
        PrimaryButton(
          l.verifyConfirmed,
          expand: true,
          onPressed: isBusy ? null : onCheckNow,
        ),
        const SizedBox(height: Insets.xs),
        // A link, not a button: resending is the exception, not the way
        // forward. While the cooldown runs it shows the time left instead.
        _QuietLink(
          label: cooldownSeconds > 0
              ? l.verifyResendIn(cooldownSeconds)
              : l.verifyResend,
          color: onResend == null
              ? AppAccessibility.textMuted(context)
              : AppAccessibility.textSecondary(context),
          onPressed: onResend,
        ),
        // Always available. Someone who mistyped their address needs a way
        // out that is not "delete the app".
        _QuietLink(
          label: l.verifySignOut,
          color: AppAccessibility.textSecondary(context),
          onPressed: onSignOut,
        ),
        if (onNotNow != null)
          _QuietLink(
            label: l.verifyNotNow,
            color: AppAccessibility.textMuted(context),
            onPressed: onNotNow,
          ),
      ],
    );
  }
}

class _VerifiedView extends StatelessWidget {
  final VoidCallback onContinue;

  const _VerifiedView({required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AuthPinnedColumn(
      content: [
        const _StatusCircle(
          fill: AppColors.positiveSoft,
          icon: AppIcons.check,
          iconColor: AppColors.positiveStrong,
        ),
        const SizedBox(height: Insets.xl),
        Text(l.verifiedTitle, style: AppType.title1()),
        const SizedBox(height: Insets.sm),
        Text(
          l.verifiedBody,
          style:
              AppType.callout(color: AppAccessibility.textSecondary(context)),
        ),
      ],
      actions: [
        PrimaryButton(
          l.verifiedContinue,
          expand: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

/// The round badge at the head of a full-screen message.
class _StatusCircle extends StatelessWidget {
  final Color fill;
  final IconData icon;
  final Color iconColor;

  const _StatusCircle({
    required this.fill,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: IconSizes.statusCircle,
        height: IconSizes.statusCircle,
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
        child: Icon(icon, color: iconColor, size: IconSizes.statusGlyph),
      ),
    );
  }
}

/// A text-only action under the primary button: full 48 pt target, no fill.
class _QuietLink extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  const _QuietLink({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(
              AppAccessibility.minTouchTarget, AppAccessibility.minTouchTarget),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppType.subhead(weight: FontWeight.w600, color: color),
        ),
      ),
    );
  }
}
