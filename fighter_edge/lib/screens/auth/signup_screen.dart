import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../theme/app_icons.dart';

import '../../auth/password_policy.dart';
import '../../controllers/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../routing/app_router.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_haptics.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/password_strength_meter.dart';
import '../../widgets/primary_button.dart';
import '../legal_screen.dart';
import 'auth_widgets.dart';
import 'social_auth_section.dart';
import '../../legal/legal_links.dart';

/// How the sign-up route is reached. [savingPlan] is the guest path: the
/// person already built a plan on this phone and is creating the account to
/// keep it.
class SignupRouteArgs {
  final bool savingPlan;
  const SignupRouteArgs({this.savingPlan = false});
}

class SignupScreen extends StatefulWidget {
  /// The account is being made to save a plan built as a guest, so the screen
  /// says so instead of starting a camp.
  final bool savingPlan;

  const SignupScreen({super.key, this.savingPlan = false});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  bool _obscure = true;
  bool _agreed = false;

  /// Errors stay hidden until the user has had a fair chance to finish a
  /// field. Shouting "invalid email" at the first keystroke is noise.
  bool _emailTouched = false;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      if (!_emailFocus.hasFocus && _email.text.isNotEmpty) {
        setState(() => _emailTouched = true);
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  String? get _emailError =>
      _emailTouched || _attempted ? validateEmailAddress(_email.text) : null;

  String? get _passwordError =>
      _attempted ? PasswordPolicy.validateNew(_password.text) : null;

  /// Shown as soon as the confirmation is as long as the password — by then a
  /// mismatch is a real mistake, not a half-typed word.
  String? get _confirmError {
    final settled = _attempted ||
        (_confirm.text.isNotEmpty &&
            _confirm.text.length >= _password.text.length);
    return settled
        ? PasswordPolicy.validateConfirmation(_password.text, _confirm.text)
        : null;
  }

  Future<void> _signUp() async {
    setState(() => _attempted = true);
    final invalid = validateEmailAddress(_email.text) != null ||
        PasswordPolicy.validateNew(_password.text) != null ||
        PasswordPolicy.validateConfirmation(_password.text, _confirm.text) !=
            null;
    if (invalid) {
      AppHaptics.warning();
      return;
    }
    if (!_agreed) {
      AppHaptics.warning();
      showAuthMessage(context, L.of(context).signupAcceptTerms);
      return;
    }
    final auth = context.read<AuthController>();
    try {
      // No navigation here. Once the session exists the router's auth
      // redirect takes the user off this screen to the gate, which shows
      // onboarding — this screen does not need to know what is underneath it.
      await auth.signUp(_email.text, _password.text, _name.text);
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) showAuthError(context, e);
    }
  }

  void _openLegal(LegalDocument doc) {
    LegalLinks.open(context, doc);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final auth = context.watch<AuthController>();
    return ScreenScaffold(
      title: l.authCreateAccount,
      showBack: true,
      // The one primary action stays put above the keyboard; the form scrolls
      // above it.
      bottomNav: AuthActionBar(
        child: PrimaryButton(
          auth.isBusy ? l.signupCreating : l.authCreateAccount,
          expand: true,
          onPressed: auth.isBusy ? null : _signUp,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                  Insets.xl, Insets.none, Insets.xl, Insets.xl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                      maxWidth: LayoutTokens.authContentWidth),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: Insets.sm),
                        Text(
                            widget.savingPlan
                                ? l.signupSaveTitle
                                : l.signupTitle,
                            style: AppType.title1()),
                        const SizedBox(height: Insets.xs),
                        Text(
                            widget.savingPlan
                                ? l.signupSaveSubtitle
                                : l.signupSubtitle,
                            style: AppType.subhead(
                                color: AppColors.textSecondary)),
                        const SizedBox(height: Insets.xl),
                        // Saving a plan: the one-tap ways come first, the
                        // form is the fallback. Same accounts, same answers.
                        if (widget.savingPlan &&
                            SocialAuthSection.isAvailable(auth,
                                collapseMoreWays: false)) ...[
                          const SocialAuthSection(collapseMoreWays: false),
                          const SizedBox(height: Insets.xl),
                          const OrDivider(),
                          const SizedBox(height: Insets.xl),
                        ],
                        AppTextField(
                          controller: _name,
                          label: l.signupName,
                          icon: AppIcons.user,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                        ),
                        const SizedBox(height: Insets.md),
                        AppTextField(
                          controller: _email,
                          focusNode: _emailFocus,
                          label: l.authEmail,
                          icon: AppIcons.envelopeSimple,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          errorText: _emailError,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: Insets.md),
                        AppTextField(
                          controller: _password,
                          label: l.authPassword,
                          icon: AppIcons.lockSimple,
                          obscure: _obscure,
                          autofillHints: const [AutofillHints.newPassword],
                          errorText: _passwordError,
                          onChanged: (_) => setState(() {}),
                          suffix: IconButton(
                            tooltip: _obscure
                                ? l.authShowPassword
                                : l.authHidePassword,
                            icon: Icon(
                                _obscure ? AppIcons.eyeSlash : AppIcons.eye,
                                color: AppColors.textMuted,
                                size: IconSizes.row),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        PasswordStrengthMeter(password: _password.text),
                        const SizedBox(height: Insets.md),
                        AppTextField(
                          controller: _confirm,
                          label: l.signupConfirmPassword,
                          icon: AppIcons.lockSimple,
                          obscure: _obscure,
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.done,
                          errorText: _confirmError,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _signUp(),
                        ),
                        const SizedBox(height: Insets.sm),
                        _TermsAgreement(
                          agreed: _agreed,
                          onChanged: (v) => setState(() => _agreed = v),
                          onOpen: _openLegal,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Checkbox plus the two documents it refers to, each a real link.
///
/// The links are full-height buttons rather than tappable spans inside a
/// sentence: spans can't reach the 44pt target, and a miss would toggle the
/// checkbox instead of opening the page.
class _TermsAgreement extends StatelessWidget {
  final bool agreed;
  final ValueChanged<bool> onChanged;
  final ValueChanged<LegalDocument> onOpen;

  const _TermsAgreement({
    required this.agreed,
    required this.onChanged,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final textStyle =
        AppType.subhead(color: AppAccessibility.textSecondary(context));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Checkbox(
          value: agreed,
          // Neutral: ticking a box is not "the thing to do" on this screen,
          // the button below is.
          activeColor: AppColors.textPrimary,
          checkColor: AppColors.background,
          side: BorderSide(color: AppAccessibility.textSecondary(context)),
          semanticLabel: l.signupAgreeLabel,
          onChanged: (v) {
            AppHaptics.selection();
            onChanged(v ?? false);
          },
        ),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // The checkbox already carries the whole sentence for screen
              // readers; this is only a bigger visual hit area for it.
              ExcludeSemantics(
                child: GestureDetector(
                  onTap: () => onChanged(!agreed),
                  child: Text(l.signupAgreePrefix, style: textStyle),
                ),
              ),
              _LegalLink(
                label: l.signupTermsShort,
                path: AppRoutes.legal(LegalDocument.terms),
                onTap: () => onOpen(LegalDocument.terms),
              ),
              ExcludeSemantics(child: Text(l.signupAnd, style: textStyle)),
              _LegalLink(
                label: l.legalPrivacyLink,
                path: AppRoutes.legal(LegalDocument.privacy),
                onTap: () => onOpen(LegalDocument.privacy),
              ),
              if (l.signupAgreeSuffix.isNotEmpty)
                ExcludeSemantics(
                    child: Text(l.signupAgreeSuffix, style: textStyle)),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  final String label;
  final String path;
  final VoidCallback onTap;
  const _LegalLink({
    required this.label,
    required this.path,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      // Without a URL, Flutter web renders the link as plain text to
      // assistive tech rather than as a link.
      linkUrl: Uri.parse(path),
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.button),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppAccessibility.minTouchTarget,
          ),
          child: Align(
            widthFactor: 1,
            child: Text(
              label,
              style: AppType.subhead(
                color: AppColors.textPrimary,
                weight: FontWeight.w600,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ),
    );
  }
}
