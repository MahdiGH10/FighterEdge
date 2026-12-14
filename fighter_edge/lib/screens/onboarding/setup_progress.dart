import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';

/// The shape of first-run setup, in one place.
///
/// The athlete sees ONE bar from the sign-up form to the last question:
/// account, welcome pages, health-data consent, then the onboarding questions.
/// Every screen in that run builds its [SetupProgressHeader] from these
/// numbers, so adding a question changes the total everywhere at once.
class SetupProgress {
  const SetupProgress._();

  /// Units on the bar: one each for the account, the welcome pages and the
  /// consent screen, then one per onboarding question.
  static const accountUnits = 1;
  static const welcomeUnits = 1;
  static const consentUnits = 1;

  /// The onboarding questions (goal ... review). `OnboardingScreen` takes its
  /// step count from here.
  static const questionUnits = 8;

  static const total =
      accountUnits + welcomeUnits + consentUnits + questionUnits;

  /// The welcome pages share their one unit between them.
  static const welcomePages = 3;

  /// A little fill on the sign-up form, so the bar reads as started.
  static const _accountStartFill = .5;

  /// 1-based step shown as "Step n of N".
  static const accountStep = 1;
  static const welcomeStep = accountStep + accountUnits;
  static const consentStep = welcomeStep + welcomeUnits;
  static const firstQuestionStep = consentStep + consentUnits;

  /// Fill (0..1) while the account form is on screen.
  static double accountFill() => _accountStartFill / total;

  /// Fill on welcome page [page] (0-based). The account is already done, and
  /// each page adds a third of the welcome unit.
  static double welcomeFill(int page) {
    final done = (page + 1).clamp(1, welcomePages) / welcomePages;
    return (accountUnits + welcomeUnits * done) / total;
  }

  /// Fill on the consent screen: everything before it, and the consent itself.
  static double consentFill() =>
      (accountUnits + welcomeUnits + consentUnits) / total;

  /// Fill on onboarding question [index] (0-based).
  static double questionFill(int index) =>
      (accountUnits + welcomeUnits + consentUnits + index + 1) / total;
}

/// "Step n of N" and the bar under it, for every screen of first-run setup.
///
/// Fills with the brand ramp (crimson to ember), not flat crimson: crimson
/// stays the colour of the one thing to do. The fill animates between values
/// when the header stays on screen (welcome pages, questions).
class SetupProgressHeader extends StatelessWidget {
  /// 1-based step, as the athlete reads it.
  final int step;

  /// Bar fill, 0..1.
  final double fill;

  const SetupProgressHeader({super.key, required this.step, required this.fill})
      : assert(fill >= 0 && fill <= 1);

  /// The sign-up form: step 1, a small starting fill.
  SetupProgressHeader.account({Key? key})
      : this(
            key: key,
            step: SetupProgress.accountStep,
            fill: SetupProgress.accountFill());

  /// Welcome page [page] (0-based): step 2, the bar advances in thirds.
  SetupProgressHeader.welcome({Key? key, required int page})
      : this(
            key: key,
            step: SetupProgress.welcomeStep,
            fill: SetupProgress.welcomeFill(page));

  /// The health-data consent screen.
  SetupProgressHeader.consent({Key? key})
      : this(
            key: key,
            step: SetupProgress.consentStep,
            fill: SetupProgress.consentFill());

  /// Onboarding question [index] (0-based).
  SetupProgressHeader.question({Key? key, required int index})
      : this(
            key: key,
            step: SetupProgress.firstQuestionStep + index,
            fill: SetupProgress.questionFill(index));

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : MotionTokens.standard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          L.of(context).onboardingStep(step, SetupProgress.total),
          style: AppType.micro(color: AppAccessibility.textMuted(context)),
        ),
        const SizedBox(height: Insets.sm),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.chip),
            child: SizedBox(
              height: Insets.xs,
              child: ColoredBox(
                color: AppColors.track,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: fill),
                  duration: duration,
                  curve: MotionTokens.settle,
                  builder: (context, value, _) => Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: value.clamp(0.0, 1.0),
                      heightFactor: 1,
                      child: const DecoratedBox(
                        decoration:
                            BoxDecoration(gradient: AppColors.progressRamp),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
