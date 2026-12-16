import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../routing/app_navigation.dart';
import '../../routing/app_router.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/primary_button.dart';
import '../onboarding/onboarding_screen.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

/// The first thing a signed-out person sees: the brand, one line on what the
/// app does, one way in for someone new and a quiet way in for someone who
/// already has an account.
///
/// New people are the ones who need a decision made for them, so "Get started"
/// is the only crimson control and sits at the bottom, under the thumb. It
/// opens the setup questions as a guest: the account comes after the plan, not
/// before it.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuthBackdrop(),
          SafeArea(
            child: AuthPinnedColumn(
              centerContent: true,
              content: [
                const BrandLogo(scale: 1.2, showTagline: false),
                const SizedBox(height: Insets.xxl),
                Text(
                  l.startPromise,
                  textAlign: TextAlign.center,
                  style: AppType.title1(),
                ),
              ],
              actions: [
                PrimaryButton(
                  l.startGetStarted,
                  expand: true,
                  onPressed: () => AppNavigation.push(
                    context,
                    AppRoutes.setup,
                    fallbackBuilder: (_) => const OnboardingScreen(),
                  ),
                ),
                const SizedBox(height: Insets.xs),
                TextButton(
                  onPressed: () => AppNavigation.push(
                    context,
                    AppRoutes.login,
                    fallbackBuilder: (_) => const LoginScreen(),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        minHeight: AppAccessibility.minTouchTarget),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        l.startHaveAccount,
                        style: AppType.callout(
                          weight: FontWeight.w600,
                          color: AppAccessibility.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
