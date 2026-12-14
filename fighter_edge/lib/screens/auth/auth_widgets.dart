import 'package:flutter/material.dart';
import '../../theme/app_icons.dart';

import '../../auth/auth_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/press_scale.dart';

/// Shows a branded error snackbar for an auth failure.
void showAuthError(BuildContext context, Object error) {
  final message =
      error is AuthException ? error.message : L.of(context).authGenericError;
  showAuthMessage(context, message);
}

/// Shows a branded snackbar with an explicit message.
void showAuthMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: AppColors.surfaceElevated,
      content: Row(
        children: [
          const Icon(AppIcons.warningCircle,
              color: AppColors.primary, size: IconSizes.row),
          const SizedBox(width: Insets.md),
          Expanded(
            child:
                Text(message, style: AppType.subhead(weight: FontWeight.w500)),
          ),
        ],
      ),
    ));
}

/// "or" divider between primary and social auth.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.md),
          child: Text(L.of(context).authOr,
              style: AppType.micro(
                  weight: FontWeight.w600, color: AppColors.textMuted)),
        ),
        const Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

/// The login photo under a dark wash, shared by the start and login screens.
///
/// Calm on purpose: the picture is a mood, not content, so the wash deepens to
/// the ground colour where the text and buttons sit.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/login_background.webp',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          // Decoded at the device's physical width instead of the source
          // asset's full resolution (audit P-7): this sits behind a dark
          // gradient, so nothing visible is lost.
          cacheWidth: (MediaQuery.sizeOf(context).width *
                  MediaQuery.devicePixelRatioOf(context))
              .round(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background.withValues(alpha: 0.55),
                AppColors.background.withValues(alpha: 0.88),
                AppColors.background,
              ],
              stops: const [0.0, 0.45, 0.85],
            ),
          ),
        ),
      ],
    );
  }
}

/// A full-height column with the actions pinned at the bottom of the screen
/// and the content scrolling above them (large text, a small phone). The
/// primary action never scrolls out of reach.
class AuthPinnedColumn extends StatelessWidget {
  final List<Widget> content;
  final List<Widget> actions;

  /// Centre the content in the room above the actions (the start screen), or
  /// start it at the top (a screen with a title and a paragraph).
  final bool centerContent;

  const AuthPinnedColumn({
    super.key,
    required this.content,
    required this.actions,
    this.centerContent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: LayoutTokens.authContentWidth),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      Insets.xl, Insets.xl, Insets.xl, Insets.lg),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      // The scroll view's padding eats into the room.
                      minHeight: (constraints.maxHeight - Insets.xl - Insets.lg)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Column(
                      mainAxisAlignment: centerContent
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: content,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Insets.xl, Insets.none, Insets.xl, Insets.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bar a form screen pins its one primary action in. It rides above the
/// keyboard, and the form scrolls above it. Solid: nothing scrolls under it.
class AuthActionBar extends StatelessWidget {
  final Widget child;
  const AuthActionBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        // With the keyboard up it already covers the home indicator.
        child: SafeArea(
          top: false,
          bottom: keyboard == 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Insets.xl, Insets.md, Insets.xl, Insets.md),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                    maxWidth: LayoutTokens.authContentWidth),
                // A Column hands its child unbounded height, so the button
                // keeps its own height instead of filling the bar's slot.
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [child],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined provider button (Google / Apple / email code). Google gets its own
/// dark-theme treatment: dark fill, grey outline, light text.
class SocialButton extends StatelessWidget {
  final IconData? icon;
  final bool google;
  final String label;
  final VoidCallback? onPressed;
  const SocialButton(
      {super.key,
      this.icon,
      this.google = false,
      required this.label,
      this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      child: PressScale(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: google ? AppColors.googleDarkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(Radii.button),
          ),
          child: Container(
            constraints:
                const BoxConstraints(minHeight: LayoutTokens.authButton),
            padding: const EdgeInsets.symmetric(
                horizontal: Insets.lg, vertical: Insets.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.button),
              border: Border.all(
                  color:
                      google ? AppColors.googleDarkBorder : AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (google)
                  Image.asset('assets/images/google_g.png',
                      width: LayoutTokens.googleMark,
                      height: LayoutTokens.googleMark,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true)
                else
                  Icon(icon, size: IconSizes.row, color: AppColors.textPrimary),
                const SizedBox(width: Insets.md),
                Flexible(
                    child: Text(label,
                        style: google
                            ? AppType.googleSignIn()
                            : AppType.callout(weight: FontWeight.w600))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
