import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/screens/auth/login_screen.dart';
import 'package:fighter_edge/screens/auth/signup_screen.dart';
import 'package:fighter_edge/screens/auth/start_screen.dart';
import 'package:fighter_edge/screens/legal_screen.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/widgets/primary_button.dart';

import '../helpers/test_harness.dart';

/// Give tests a tall viewport so scrollable auth content is fully on-screen.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1400, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('StartScreen', () {
    testWidgets('offers one way in for new people and a quiet one for others',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const StartScreen(), repo: repo));
      await tester.pump();

      expect(find.textContaining('built around you'), findsOneWidget);
      // Exactly one crimson control; the account link is plain text.
      expect(find.byType(PrimaryButton), findsOneWidget);
      expect(find.widgetWithText(PrimaryButton, 'Get started'), findsOneWidget);
      expect(find.text('I already have an account'), findsOneWidget);
    });

    testWidgets('keeps the primary action in the bottom third', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const StartScreen(), repo: repo));
      await tester.pump();

      final top = tester.getTopLeft(find.byType(PrimaryButton)).dy;
      expect(top, greaterThan(844 * 2 / 3));
    });

    testWidgets('Get started opens the setup as a guest, not sign-up',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const StartScreen(), repo: repo));
      await tester.pump();

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Your camp, organised.'), findsOneWidget);
      expect(find.text('Start your camp'), findsNothing);
      expect(repo.currentUser, isNull);
    });

    testWidgets('I already have an account opens login, which can go back',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const StartScreen(), repo: repo));
      await tester.pump();

      await tester.tap(find.text('I already have an account'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Get started'), findsOneWidget);
    });
  });

  group('LoginScreen', () {
    testWidgets('renders and navigates to signup', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pump();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Start your camp'), findsOneWidget); // signup subtitle
    });

    testWidgets('Google uses the dark button and the links are not crimson',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pump();

      final google = find.ancestor(
        of: find.text('Continue with Google'),
        matching: find.byType(DecoratedBox),
      );
      final fills = tester
          .widgetList<DecoratedBox>(google)
          .map((d) => (d.decoration as BoxDecoration).color);
      expect(fills, contains(AppColors.googleDarkSurface));

      for (final label in ['Forgot password?', 'Create account']) {
        final style = tester.widget<Text>(find.text(label)).style!;
        expect(style.color, isNot(AppColors.accentText), reason: label);
        expect(style.color, isNot(AppColors.primary), reason: label);
      }
    });

    testWidgets('Apple and the emailed code wait behind "More ways"',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pump();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsNothing);
      expect(find.text('Email me a sign-in code'), findsNothing);

      await tester.tap(find.text('More ways to sign in'));
      await tester.pump();

      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.text('Email me a sign-in code'), findsOneWidget);
      expect(find.text('More ways to sign in'), findsNothing);
    });

    testWidgets('password managers can fill and save the login',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pumpAndSettle();

      expect(find.byType(AutofillGroup), findsOneWidget);
      final fields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      final email = fields
          .firstWhere((f) => f.keyboardType == TextInputType.emailAddress);
      final password = fields.firstWhere((f) => f.obscureText);
      expect(email.autofillHints, contains(AutofillHints.email));
      expect(password.autofillHints, contains(AutofillHints.password));
      // A keyboard must never "correct" an email or suggest a password.
      expect(email.autocorrect, isFalse);
      expect(password.enableSuggestions, isFalse);
    });

    testWidgets('shows an error on bad credentials', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pump();

      await tester.enterText(find.byType(TextField).at(0), 'nobody@test.com');
      await tester.enterText(find.byType(TextField).at(1), 'whatever');
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump(); // start async
      await tester.pump(const Duration(milliseconds: 50)); // finish + snackbar
      expect(find.text('No account found for this email.'), findsOneWidget);
    });

    testWidgets('hides auth methods the repository does not support',
        (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      final repo = GoogleOnlyLocalAuthRepository();
      await repo.init();

      await tester.pumpWidget(wrapApp(const LoginScreen(), repo: repo));
      await tester.pump();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsNothing);
      expect(find.text('Email me a sign-in code'), findsNothing);
      // Nothing left to reveal, so no button that reveals nothing.
      expect(find.text('More ways to sign in'), findsNothing);
    });
  });

  group('SignupScreen', () {
    Future<void> fillForm(
      WidgetTester tester, {
      String name = 'New Fighter',
      String email = 'new@fighter.com',
      String password = 'camp-ready-9',
      String? confirm,
    }) async {
      await tester.enterText(find.byType(TextField).at(0), name);
      await tester.enterText(find.byType(TextField).at(1), email);
      await tester.enterText(find.byType(TextField).at(2), password);
      await tester.enterText(find.byType(TextField).at(3), confirm ?? password);
      await tester.pump();
    }

    testWidgets('blocks submission until terms are accepted', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      await fillForm(tester);
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(find.text('Please accept the terms to create your account.'),
          findsOneWidget);
      expect(repo.currentUser, isNull);
    });

    testWidgets('shows inline errors instead of submitting a bad form',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      await fillForm(tester, email: 'not-an-email', password: 'short');
      await tester.tap(find.byType(Checkbox));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(find.text('That email looks incomplete.'), findsOneWidget);
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(repo.currentUser, isNull);
    });

    testWidgets('flags a confirmation that does not match', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      // Same length, different text: settled enough to be a real mismatch.
      await fillForm(tester, confirm: 'camp-ready-8');
      expect(find.text("Passwords don't match."), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(3), 'camp-ready-9');
      await tester.pump();
      expect(find.text("Passwords don't match."), findsNothing);
    });

    testWidgets('grades the password as it is typed', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      await tester.enterText(find.byType(TextField).at(2), 'abc');
      await tester.pump();
      expect(find.text('At least 8 characters'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(2), 'password');
      await tester.pump();
      expect(find.text('Weak — try a longer phrase'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(2), 'Southpaw-Jab-42');
      await tester.pump();
      expect(find.text('Strong'), findsOneWidget);
    });

    testWidgets('pins Create account above the keyboard', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      final bottomWithoutKeyboard =
          tester.getBottomLeft(find.byType(PrimaryButton)).dy;
      expect(bottomWithoutKeyboard, greaterThan(3200 * 2 / 3));

      // A keyboard 1000 px tall: the form shrinks, the button rides above it.
      tester.view.viewInsets = const FakeViewPadding(bottom: 1000);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(find.byType(PrimaryButton), findsOneWidget);
      final bottomWithKeyboard =
          tester.getBottomLeft(find.byType(PrimaryButton)).dy;
      expect(bottomWithKeyboard, lessThanOrEqualTo(3200 - 1000));
    });

    testWidgets('Terms and Privacy are white and underlined, the box neutral',
        (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      for (final label in ['Terms', 'Privacy Policy']) {
        final style = tester.widget<Text>(find.text(label)).style!;
        expect(style.color, AppColors.textPrimary, reason: label);
        expect(style.decoration, TextDecoration.underline, reason: label);
      }
      final box = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(box.activeColor, AppColors.textPrimary);
      expect(box.activeColor, isNot(AppColors.primary));
    });

    testWidgets('opens the Terms from the agreement line', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      await tester.tap(find.text('Terms'));
      await tester.pumpAndSettle();
      expect(find.byType(LegalScreen), findsOneWidget);
      expect(find.textContaining('full Terms of Service'), findsOneWidget);
    });

    testWidgets('creates an account when the form is valid', (tester) async {
      useTallScreen(tester);
      final repo = await makeRepo();
      await tester.pumpWidget(wrapApp(const SignupScreen(), repo: repo));
      await tester.pump();

      await fillForm(tester);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(repo.currentUser?.email, 'new@fighter.com');
    });
  });
}

class GoogleOnlyLocalAuthRepository extends LocalAuthRepository {
  @override
  bool get supportsApple => false;

  @override
  bool get supportsMagicLink => false;
}
