import '../../theme/app_accessibility.dart';
import '../../auth/password_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../theme/app_icons.dart';

import '../../controllers/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../routing/app_navigation.dart';
import '../../routing/app_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/primary_button.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'magic_link_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscure = true;
  bool _attempted = false;

  /// Apple and the emailed code stay tucked away until asked for: Google is
  /// the one most people want, and three provider buttons beside a form is a
  /// wall of choices.
  bool _moreWays = false;

  String? get _emailError {
    if (!_attempted || validateEmailAddress(_email.text) == null) return null;
    final l = L.of(context);
    return _email.text.trim().isEmpty
        ? l.authEmailRequired
        : l.authEmailIncomplete;
  }

  String? get _passwordError => _attempted && _password.text.isEmpty
      ? L.of(context).authPasswordRequired
      : null;

  void _updateValidation(String _) {
    if (_attempted) setState(() {});
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final auth = context.read<AuthController>();
    if (auth.isBusy) return;
    setState(() => _attempted = true);
    if (_emailError != null || _passwordError != null) {
      (_emailError != null ? _emailFocus : _passwordFocus).requestFocus();
      return;
    }
    try {
      await auth.signIn(_email.text, _password.text);
      // Tells the password manager the sign-in worked, so it offers to save
      // or update the credentials.
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) showAuthError(context, e);
    }
  }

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
    final hasMoreWays = auth.supportsApple || auth.supportsMagicLink;
    final hasSecondaryAuth = auth.supportsGoogle || hasMoreWays;
    final quietLink = AppType.subhead(
        weight: FontWeight.w600,
        color: AppAccessibility.textSecondary(context));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuthBackdrop(),
          SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Insets.xl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: LayoutTokens.authContentWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: Insets.xl),
                          const BrandLogo(scale: 1.1),
                          const SizedBox(height: Insets.xxl),
                          Text(l.authWelcomeBack,
                              textAlign: TextAlign.center,
                              style: AppType.title1()),
                          const SizedBox(height: Insets.xs),
                          Text(l.authWelcomeBackSubtitle,
                              textAlign: TextAlign.center,
                              style: AppType.subhead(
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: Insets.xl),
                          // One autofill group so a password manager fills
                          // both fields from a single saved login.
                          AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppTextField(
                                  controller: _email,
                                  focusNode: _emailFocus,
                                  label: l.authEmail,
                                  errorText: _emailError,
                                  multilineError: true,
                                  onChanged: _updateValidation,
                                  icon: AppIcons.envelopeSimple,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [
                                    AutofillHints.email,
                                    AutofillHints.username,
                                  ],
                                ),
                                const SizedBox(height: Insets.md),
                                AppTextField(
                                  controller: _password,
                                  focusNode: _passwordFocus,
                                  label: l.authPassword,
                                  errorText: _passwordError,
                                  multilineError: true,
                                  onChanged: _updateValidation,
                                  icon: AppIcons.lockSimple,
                                  obscure: _obscure,
                                  autofillHints: const [AutofillHints.password],
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _signIn(),
                                  suffix: IconButton(
                                    tooltip: _obscure
                                        ? l.authShowPassword
                                        : l.authHidePassword,
                                    icon: Icon(
                                        _obscure
                                            ? AppIcons.eyeSlash
                                            : AppIcons.eye,
                                        color: AppColors.textMuted,
                                        size: IconSizes.row),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => AppNavigation.push(
                                context,
                                AppRoutes.forgotPassword,
                                fallbackBuilder: (_) =>
                                    const ForgotPasswordScreen(),
                              ),
                              child:
                                  Text(l.authForgotPassword, style: quietLink),
                            ),
                          ),
                          const SizedBox(height: Insets.sm),
                          PrimaryButton(
                            auth.isBusy ? l.authSignInProgress : l.authSignIn,
                            expand: true,
                            onPressed: auth.isBusy ? null : _signIn,
                          ),
                          if (hasSecondaryAuth) ...[
                            const SizedBox(height: Insets.xl),
                            const OrDivider(),
                            const SizedBox(height: Insets.xl),
                            if (auth.supportsGoogle)
                              SocialButton(
                                google: true,
                                label: l.authContinueGoogle,
                                onPressed: auth.isBusy
                                    ? null
                                    : () => _social(auth.signInWithGoogle),
                              ),
                            if (hasMoreWays && !_moreWays)
                              Center(
                                child: TextButton(
                                  onPressed: () =>
                                      setState(() => _moreWays = true),
                                  child: Text(l.authMoreWays, style: quietLink),
                                ),
                              ),
                            if (hasMoreWays && _moreWays) ...[
                              if (auth.supportsApple) ...[
                                if (auth.supportsGoogle)
                                  const SizedBox(height: Insets.md),
                                SocialButton(
                                  icon: AppIcons.appleLogo,
                                  label: l.authContinueApple,
                                  onPressed: auth.isBusy
                                      ? null
                                      : () => _social(auth.signInWithApple),
                                ),
                              ],
                              if (auth.supportsMagicLink) ...[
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
                                            fallbackBuilder: (_) =>
                                                const MagicLinkScreen(),
                                          ),
                                ),
                              ],
                            ],
                          ],
                          const SizedBox(height: Insets.xl),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('${l.authNoAccount} ',
                                  style: AppType.subhead(
                                      color: AppColors.textSecondary)),
                              PressScale(
                                onTap: () => AppNavigation.replace(
                                  context,
                                  AppRoutes.signup,
                                  fallbackBuilder: (_) => const SignupScreen(),
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                      minHeight:
                                          AppAccessibility.minTouchTarget),
                                  child: Center(
                                    widthFactor: 1,
                                    child: Text(
                                      l.authCreateAccount,
                                      style: AppType.subhead(
                                              weight: FontWeight.w700,
                                              color: AppColors.textPrimary)
                                          .copyWith(
                                              decoration:
                                                  TextDecoration.underline),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Reached from the start screen, so there is somewhere to go
                // back to. As the root of a bare test it has no route below.
                if (Navigator.of(context).canPop())
                  Positioned(
                    top: Insets.xs,
                    left: Insets.xs,
                    child: IconButton(
                      tooltip: l.authBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(AppIcons.caretLeft,
                          color: AppColors.textPrimary),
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
