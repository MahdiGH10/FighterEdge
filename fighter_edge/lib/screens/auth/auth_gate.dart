import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/verification_gate.dart';
import '../../controllers/auth_controller.dart';
import '../../models/app_user.dart';
import '../../privacy/health_consent_screen.dart';
import '../../widgets/brand_logo.dart';
import '../home_shell.dart';
import '../onboarding/guest_draft_discarder.dart';
import '../onboarding/onboarding_screen.dart';
import 'start_screen.dart';
import 'verify_email_screen.dart';

/// Routes between the auth flow and the app based on [AuthController.status].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final status = auth.status;
    final user = auth.user;
    return switch (status) {
      AuthStatus.unknown => const _Splash(),
      AuthStatus.authenticated => _authenticated(auth, user),
      AuthStatus.unauthenticated => const StartScreen(),
    };
  }

  Widget _authenticated(AuthController auth, AppUser? user) {
    // Onboarding comes first even when verification is overdue: a brand-new
    // account cannot be overdue, and interrupting setup to demand an email
    // would strand the user with nothing to come back to.
    // Onboarding asks for health-data consent itself, after the welcome
    // pages and before the first question about the body.
    if (user == null || !user.onboardingComplete) {
      return const OnboardingScreen();
    }

    // An account that finished setup is never overwritten by answers given as
    // a guest on this phone: the discarder deletes them and says so.
    return GuestDraftDiscarder(child: _setUp(auth, user));
  }

  Widget _setUp(AuthController auth, AppUser user) {
    // Accounts that finished setup before the consent step existed are asked
    // once, before anything else (Art. 9 GDPR).
    if (!user.hasHealthDataConsent) {
      return const HealthConsentScreen(existingAccount: true);
    }

    // Long overdue. The free loop stayed open for a week; past that the app
    // asks the user to resolve it before continuing.
    if (auth.verificationStage == VerificationStage.blocking) {
      return const VerifyEmailScreen(blocking: true);
    }

    return const HomeShell();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    // The boot screen already played the entrance; this is the same picture,
    // held still while sign-in is checked.
    return const BrandSplash(animate: false);
  }
}
