import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../routing/app_navigation.dart';
import '../../routing/app_router.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import 'auth_widgets.dart';
import 'magic_link_screen.dart';

/// The one-tap ways in that sit under (login) or above (saving a plan) the
/// email form: Google first, then Apple, and on the login screen the email
/// code. Each only shows when this build supports it.
///
/// A failure is reported with the shared auth snackbar. Once the session
/// exists the router takes the person off the screen, so nothing navigates
/// here.
class SocialAuthSection extends StatefulWidget {
  /// Login keeps Apple and the email code behind "More ways to sign in", so
  /// the screen leads with one button. Saving a plan shows Apple at once and
  /// has no email code (the email form is right below).
  final bool collapseMoreWays;

  const SocialAuthSection({super.key, this.collapseMoreWays = true});

  /// Whether there is anything to show for [auth].
  static bool isAvailable(AuthController auth,
          {bool collapseMoreWays = true}) =>
      auth.supportsGoogle ||
      auth.supportsApple ||
      (collapseMoreWays && auth.supportsMagicLink);

  @override
  State<SocialAuthSection> createState() => _SocialAuthSectionState();
}

class _SocialAuthSectionState extends State<SocialAuthSection> {
  bool _moreWays = false;

  Future<void> _social(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) showAuthError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final auth = context.watch<AuthController>();
    final withMagicLink = widget.collapseMoreWays && auth.supportsMagicLink;
    final hasMoreWays = auth.supportsApple || withMagicLink;
    final showMore = !widget.collapseMoreWays || _moreWays;
    final quietLink = AppType.subhead(
        weight: FontWeight.w600,
        color: AppAccessibility.textSecondary(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (auth.supportsGoogle)
          SocialButton(
            google: true,
            label: l.authContinueGoogle,
            onPressed:
                auth.isBusy ? null : () => _social(auth.signInWithGoogle),
          ),
        if (hasMoreWays && !showMore)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _moreWays = true),
              child: Text(l.authMoreWays, style: quietLink),
            ),
          ),
        if (hasMoreWays && showMore) ...[
          if (auth.supportsApple) ...[
            if (auth.supportsGoogle) const SizedBox(height: Insets.md),
            SocialButton(
              icon: AppIcons.appleLogo,
              label: l.authContinueApple,
              onPressed:
                  auth.isBusy ? null : () => _social(auth.signInWithApple),
            ),
          ],
          if (withMagicLink) ...[
            if (auth.supportsGoogle || auth.supportsApple)
              const SizedBox(height: Insets.md),
            SocialButton(
              icon: AppIcons.envelopeSimple,
              label: l.authEmailCode,
              onPressed: auth.isBusy
                  ? null
                  : () => AppNavigation.push(
                        context,
                        AppRoutes.magicLink,
                        fallbackBuilder: (_) => const MagicLinkScreen(),
                      ),
            ),
          ],
        ],
      ],
    );
  }
}
