import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_icons.dart';

import '../controllers/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import '../legal/legal_links.dart';
import '../screens/delete_account_flow.dart';
import '../screens/auth/auth_widgets.dart';
import '../screens/legal_screen.dart';
import '../screens/onboarding/setup_progress.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/premium_effects.dart';
import '../widgets/primary_button.dart';
import '../widgets/stat_card.dart';
import 'data_consent.dart';

/// Asks for explicit consent to process health data (Art. 9(2)(a) GDPR)
/// before the app collects any of it: new accounts see it before onboarding
/// asks for body data, and accounts created before it existed see it once
/// before the home screen.
///
/// There is no "continue without" path, because every plan is built from
/// this data. Declining is still one tap: sign out, or, for an account that
/// already holds data, delete it.
///
/// A guest (setup before any account) sees the same screen with [onGuestAgree]
/// and [onGuestDecline]: agreeing is recorded on the phone only, and it moves
/// to the account when one is created. There is no account to sign out of or
/// delete, so declining just leaves setup.
class HealthConsentScreen extends StatelessWidget {
  /// Whether the account may already hold health data (it finished setup
  /// before this screen existed), so deleting it is offered.
  final bool existingAccount;

  /// Set when there is no account yet: called instead of writing the consent
  /// to an account.
  final VoidCallback? onGuestAgree;

  /// Leaves setup without agreeing. Used with [onGuestAgree].
  final VoidCallback? onGuestDecline;

  const HealthConsentScreen({
    super.key,
    this.existingAccount = false,
    this.onGuestAgree,
    this.onGuestDecline,
  }) : assert((onGuestAgree == null) == (onGuestDecline == null));

  bool get _guest => onGuestAgree != null;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final auth = context.watch<AuthController>();
    final secondary = AppAccessibility.textSecondary(context);

    return Scaffold(
      key: const ValueKey('health-consent-screen'),
      backgroundColor: AppColors.background,
      // The one decision stays in reach however long the explanation runs.
      // Declining stays one tap, but quiet: the way out is a link under the
      // button, the way on is the button.
      bottomNavigationBar: AuthActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryButton(
              l.healthConsentAgree,
              icon: AppIcons.check,
              expand: true,
              onPressed: _guest
                  ? onGuestAgree
                  : auth.isBusy
                      ? null
                      : () => auth.setDataConsent(
                            DataConsentPurpose.healthData,
                            granted: true,
                          ),
            ),
            TextButton(
              onPressed: _guest
                  ? onGuestDecline
                  : auth.isBusy
                      ? null
                      : auth.signOut,
              style: TextButton.styleFrom(
                foregroundColor: secondary,
                minimumSize: const Size(0, AppAccessibility.minTouchTarget),
              ),
              child: Text(_guest
                  ? l.healthConsentGuestDecline
                  : l.healthConsentSignOut),
            ),
          ],
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                Insets.lg, Insets.lg, Insets.lg, Insets.xl),
            children: [
              // An account that finished setup long ago is not in first-run
              // setup, so it has no bar.
              if (!existingAccount) ...[
                SetupProgressHeader.consent(),
                const SizedBox(height: Insets.xl),
              ],
              Icon(AppIcons.firstAid,
                  size: IconSizes.statusGlyph, color: AppColors.textPrimary),
              const SizedBox(height: Insets.md),
              Semantics(
                header: true,
                child: Text(l.healthConsentTitle, style: AppType.title1()),
              ),
              const SizedBox(height: Insets.sm),
              Text(l.healthConsentIntro, style: AppType.body(color: secondary)),
              const SizedBox(height: Insets.lg),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Point(
                      title: l.healthConsentWhatTitle,
                      body: l.healthConsentWhat,
                    ),
                    _Point(
                      title: l.healthConsentWhyTitle,
                      body: l.healthConsentWhy,
                    ),
                    _Point(
                      title: l.healthConsentWhereTitle,
                      body: _guest
                          ? l.healthConsentGuestWhere
                          : l.healthConsentWhere,
                      last: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Insets.md),
              Text(
                _guest ? l.healthConsentGuestWithdraw : l.healthConsentWithdraw,
                style: AppType.subhead(color: secondary),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      LegalLinks.open(context, LegalDocument.privacy),
                  // No side padding, so the link lines up with the text above
                  // and below it; the tap target keeps its full height.
                  style: TextButton.styleFrom(
                    // White and underlined, like the sign-up links: crimson is
                    // for the one button.
                    foregroundColor: AppColors.textPrimary,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, AppAccessibility.minTouchTarget),
                  ),
                  child: Text(
                    l.legalPrivacyLink,
                    style:
                        const TextStyle(decoration: TextDecoration.underline),
                  ),
                ),
              ),
              const SizedBox(height: Insets.md),
              Text(
                l.healthConsentStatement,
                style: AppType.subhead(weight: FontWeight.w700),
              ),
              const SizedBox(height: Insets.md),
              if (existingAccount)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: auth.isBusy
                        ? null
                        : () => confirmAndDeleteAccount(context),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.negative,
                      padding: EdgeInsets.zero,
                      minimumSize:
                          const Size(0, AppAccessibility.minTouchTarget),
                    ),
                    icon:
                        const Icon(AppIcons.warningCircle, size: IconSizes.row),
                    label: Text(l.healthConsentDeleteAccount),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final String title;
  final String body;
  final bool last;

  const _Point({required this.title, required this.body, this.last = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? Insets.none : Insets.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.headline()),
          const SizedBox(height: Insets.xs),
          Text(
            body,
            style:
                AppType.subhead(color: AppAccessibility.textSecondary(context)),
          ),
        ],
      ),
    );
  }
}
