// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navTrain => 'Train';

  @override
  String get navFuel => 'Fuel';

  @override
  String get navProfile => 'Profile';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonToday => 'Today';

  @override
  String get commonSignOut => 'Sign out';

  @override
  String get commonSigningOut => 'Signing out...';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionApp => 'App';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsReduceTransparency => 'Reduce transparency';

  @override
  String get settingsReduceTransparencySubtitle =>
      'Solid backgrounds instead of frosted glass. High contrast does this too';

  @override
  String get settingsLanguageBeta =>
      'German is partly translated — the rest stays in English for now.';

  @override
  String get settingsSectionSubscription => 'Subscription';

  @override
  String get settingsManagePro => 'Manage Pro';

  @override
  String get settingsUpgradePro => 'Upgrade to Pro';

  @override
  String get settingsManageProSubtitle =>
      'Refresh status and manage billing once connected';

  @override
  String get settingsUpgradeProSubtitle =>
      'Drill library, corner cues, and training-day fuel';

  @override
  String get settingsSectionTraining => 'Training preferences';

  @override
  String get settingsMetricUnits => 'Metric units';

  @override
  String get settingsMetricUnitsKg => 'Weights show in kg';

  @override
  String get settingsMetricUnitsLb => 'Weights show in lb';

  @override
  String get settingsTimerHaptics => 'Timer haptics';

  @override
  String get settingsTimerHapticsSubtitle =>
      'Round alerts can use vibration feedback';

  @override
  String get settingsSectionSafety => 'Safety & trust';

  @override
  String get settingsSafeCut => 'Safe cut guidance';

  @override
  String get settingsSafeCutSubtitle =>
      'Show hydration and non-medical weight-cut reminders';

  @override
  String get settingsTrustNote =>
      'Fighter Edge guides training and nutrition decisions. It does not replace a coach, doctor, or licensed nutrition professional.';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsChangePassword => 'Change password';

  @override
  String get settingsChangePasswordSubtitle =>
      'Confirm your current password to set a new one';

  @override
  String get settingsChangePasswordGoogle =>
      'You sign in with Google — manage it in your Google account';

  @override
  String get settingsTerms => 'Terms of Service';

  @override
  String get settingsTermsSubtitle => 'The rules for using Fighter Edge';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsPrivacySubtitle => 'What we store and why';

  @override
  String get settingsEthics => 'Ethical Guidelines';

  @override
  String get settingsEthicsSubtitle => 'What Fighter Edge will never do';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get settingsDeleteAccountSubtitle =>
      'Permanently erase your account and all of your data';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardNextSession => 'Next session';

  @override
  String get dashboardStatCompleted => 'completed';

  @override
  String get fuelWeekTitle => 'Fuel this week';

  @override
  String fuelWeekLogged(int count) {
    return '$count/7 logged';
  }

  @override
  String get fuelWeekOnTarget => 'on target';

  @override
  String get fuelWeekProteinHit => 'protein hit';

  @override
  String get fuelWeekAvgKcal => 'avg kcal';

  @override
  String get fuelWeekEmpty =>
      'Log meals this week and your fuel trend builds here, day by day against your target.';

  @override
  String fuelLeftToday(int kcal) {
    return '$kcal kcal left today';
  }

  @override
  String get fuelLeftTodaySubtitle => 'Recipes that fit, highest protein first';

  @override
  String get nutritionTitle => 'Nutrition';

  @override
  String get nutritionTabToday => 'Today';

  @override
  String get nutritionTabMeals => 'Meals';

  @override
  String get nutritionTabRecipes => 'Recipes';

  @override
  String get nutritionCalories => 'Calories';

  @override
  String get nutritionMeals => 'Meals';

  @override
  String get nutritionAddFood => 'Add food';

  @override
  String get nutritionPreviousDay => 'Previous day';

  @override
  String get nutritionNextDay => 'Next day';

  @override
  String get trainingLogSession => 'Log session';

  @override
  String get trainingEditSessionLog => 'Edit session log';

  @override
  String get weightFieldLabel => 'Weight';

  @override
  String get weightAddWeighIn => 'Add weigh-in';

  @override
  String get weightEditWeighIn => 'Edit weigh-in';

  @override
  String get weightDeleteWeighIn => 'Delete weigh-in?';

  @override
  String get weightDeleteConfirm =>
      'This removes the weigh-in from your history and recalculates your trend.';

  @override
  String get weightWeighInActions => 'Weigh-in actions';

  @override
  String get nutritionSearchFoods => 'Search foods';

  @override
  String get nutritionLoggedToday => 'logged today';

  @override
  String get nutritionProtein => 'Protein';

  @override
  String get nutritionCarbs => 'Carbs';

  @override
  String get nutritionFats => 'Fats';

  @override
  String nutritionAddedSnack(String name, int kcal) {
    return '$name · $kcal kcal added';
  }

  @override
  String addFoodTitle(String day) {
    return 'Add to $day';
  }

  @override
  String get addFoodSaved => 'Saved';

  @override
  String get addFoodRecent => 'Recent';

  @override
  String get addFoodManual => 'Enter macros manually';

  @override
  String get addFoodManualSubtitle =>
      'For a meal out, a label, or anything not listed';

  @override
  String get addFoodEmptyHint =>
      'Search the food list and pick how much you had — the macros work themselves out. Foods you log show up here next time, one tap away.';

  @override
  String get addFoodNotFound => 'Not in the food list yet';

  @override
  String get addFoodNotFoundHint =>
      'Try a simpler word (\"rice\", \"chicken\"), or enter the macros yourself below.';

  @override
  String get addFoodNotFoundHintNoNumbers =>
      'Try a simpler word (\"rice\", \"chicken\").';

  @override
  String get addFoodScanNotFoundHintNoNumbers => 'Search by name instead.';

  @override
  String get addFoodHowMuch => 'How much?';

  @override
  String get addFoodGrams => 'Grams';

  @override
  String addFoodAddTo(String day) {
    return 'Add to $day';
  }

  @override
  String addFoodPerHundred(int kcal, String protein) {
    return '$kcal kcal · ${protein}g protein per 100 g';
  }

  @override
  String addFoodAllergenWarning(String allergens) {
    return 'Contains $allergens — on your allergen list.';
  }

  @override
  String get addFoodScan => 'Scan barcode';

  @override
  String get addFoodPackaged => 'Packaged foods';

  @override
  String get addFoodOnlineLoading => 'Looking for more foods';

  @override
  String get addFoodOnlineError => 'Couldn\'t reach the food database.';

  @override
  String get addFoodOnlineRetry => 'Try again';

  @override
  String get addFoodOffAttribution => 'Food data from Open Food Facts (ODbL)';

  @override
  String get addFoodOffAttributionHint => 'Opens the Open Food Facts website';

  @override
  String get addFoodOffCaution =>
      'Anyone can edit this data. Check the pack for allergens.';

  @override
  String addFoodServingAmount(int count, int grams) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count servings ($grams g)',
      one: '1 serving ($grams g)',
    );
    return '$_temp0';
  }

  @override
  String get addFoodScanTitle => 'Scan a barcode';

  @override
  String get addFoodScanHint => 'Point the camera at the barcode on the pack.';

  @override
  String get addFoodScanClose => 'Close scanner';

  @override
  String get addFoodScanLooking => 'Looking up the product';

  @override
  String get addFoodScanNotFoundTitle => 'That barcode isn\'t listed';

  @override
  String get addFoodScanNotFoundHint =>
      'Search by name, or enter the macros yourself.';

  @override
  String get addFoodScanOffline =>
      'Couldn\'t reach the food database to check that barcode. Check your connection, or search by name.';

  @override
  String get addFoodScanDeniedTitle => 'The camera is off';

  @override
  String get addFoodScanDeniedHint =>
      'Allow the camera for Fighter Edge in your phone\'s settings to scan barcodes. You can still search by name.';

  @override
  String get addFoodScanUnavailable =>
      'This phone can\'t scan barcodes here. Search by name instead.';

  @override
  String get addFoodScanOpenSettings => 'Open settings';

  @override
  String get addFoodScanDismiss => 'Dismiss';

  @override
  String get trainTitle => 'Train';

  @override
  String get trainTabWeek => 'Week';

  @override
  String get trainTabHistory => 'History';

  @override
  String get trainTabDrills => 'Drills';

  @override
  String trainWeekNumber(int number) {
    return 'WEEK $number';
  }

  @override
  String trainWeekDone(int completed, int target) {
    return '$completed of $target done';
  }

  @override
  String get trainRestHint => 'Rest days never count against you';

  @override
  String get trainTodayHeading => 'TODAY';

  @override
  String trainAboutMinutes(int minutes) {
    return 'About $minutes min';
  }

  @override
  String get trainStartSession => 'Start session';

  @override
  String get trainThisWeekHeading => 'THIS WEEK';

  @override
  String get trainEmptyWeek =>
      'No sessions planned yet. Your training week appears here once your camp is set up.';

  @override
  String get trainEmptyHistory => 'Complete or log a session to build history';

  @override
  String get trainHistoryTitle => 'Session history';

  @override
  String get profileAthleteFallback => 'Fighter';

  @override
  String get profileSubscriptionSection => 'Subscription';

  @override
  String get profileTrainingSection => 'Training';

  @override
  String get profileTrainingDays => 'Training days';

  @override
  String profileTrainingDaysValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days each week',
      one: '1 day each week',
    );
    return '$_temp0';
  }

  @override
  String get profileWeightTracker => 'Weight tracker';

  @override
  String get profileWeightTrackerHint => 'Your weigh-ins and weight history';

  @override
  String get profilePreferencesSection => 'Preferences, privacy and account';

  @override
  String get profileSettingsHint =>
      'Units, reminders, data and account controls';

  @override
  String get firstWeekPlanTitle => 'Build your plan';

  @override
  String get firstWeekPlanHint => 'Your target and training week are set.';

  @override
  String get firstWeekTourTitle => 'Take the 30-second tour';

  @override
  String get firstWeekTourHint => 'See where everything lives.';

  @override
  String get firstWeekMealTitle => 'Log your first meal';

  @override
  String get firstWeekMealHint =>
      'One tap from Fuel. It starts your day’s score.';

  @override
  String get firstWeekSessionTitle => 'Complete a session';

  @override
  String get firstWeekSessionHint =>
      'Complete one in Train to start building consistency.';

  @override
  String get firstWeekTitle => 'Your first week';

  @override
  String get firstWeekCompletedTitle => 'First week: set';

  @override
  String firstWeekProgress(int completed, int total) {
    return '$completed of $total';
  }

  @override
  String get firstWeekCompleteHint =>
      'Plan built, meal logged, first session done. That is a real start — keep training this week.';

  @override
  String get firstWeekDone => 'Done';

  @override
  String firstWeekSemanticsDone(String title) {
    return '$title, done';
  }

  @override
  String get firstWinTitle => 'First meal logged.';

  @override
  String get firstWinWithNumbers =>
      'You\'re on the board. Every meal you log shows how today stacks up against your target.';

  @override
  String get firstWinWithoutNumbers =>
      'You\'re on the board. Keep logging what you eat.';

  @override
  String get firstWinContinue => 'Keep going';

  @override
  String get timerTitle => 'Round Timer';

  @override
  String get timerRound => 'Round';

  @override
  String get timerWork => 'WORK';

  @override
  String get timerRest => 'REST';

  @override
  String get timerDone => 'DONE';

  @override
  String get timerStart => 'Start';

  @override
  String get timerPause => 'Pause';

  @override
  String get timerReset => 'Reset';

  @override
  String get timerRestart => 'Restart';

  @override
  String timerNext(String label) {
    return 'Next: $label';
  }

  @override
  String get timerYourCorner => 'Your corner';

  @override
  String get timerCornerTeaser =>
      'Pro puts a corner in your rest: a cue for the next round.';

  @override
  String get timerNextSessionComplete => 'Session complete';

  @override
  String get timerNextFinalRound => 'Final round';

  @override
  String get timerNextRest => 'Rest';

  @override
  String timerNextRound(int round) {
    return 'Round $round';
  }

  @override
  String get timerCallTime => 'Time';

  @override
  String get timerCallRest => 'Rest';

  @override
  String get timerCallTenSeconds => 'Ten seconds';

  @override
  String timerClockSemantics(int minutes, int seconds) {
    return '$minutes minutes $seconds seconds left';
  }

  @override
  String timerAnnounceWork(int round, int total) {
    return 'Round $round of $total. Work.';
  }

  @override
  String timerAnnounceRest(int round) {
    return 'Round $round done. Rest.';
  }

  @override
  String get timerAnnounceDone => 'Session complete.';

  @override
  String get paywallRenewalDisclosure =>
      'Subscriptions renew automatically at the price and period shown above unless cancelled at least 24 hours before the end of the current period. Payment is charged to your Apple ID or Google Play account when you confirm the purchase. You can manage or cancel your subscription at any time in your store account settings.';

  @override
  String get legalTermsLink => 'Terms of Use';

  @override
  String get legalPrivacyLink => 'Privacy Policy';

  @override
  String get legalOpenPublished => 'Open the published version';

  @override
  String get consentTitle => 'Help improve Fighter Edge';

  @override
  String get consentBody =>
      'With your permission we collect anonymous usage events and crash reports. They never include your meals, weight, measurements, messages or email address. Nothing is sent unless you allow it.';

  @override
  String get consentAllow => 'Allow';

  @override
  String get consentDecline => 'Don\'t allow';

  @override
  String get consentChangeLater => 'You can change this any time in Settings.';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsAnalytics => 'Usage analytics';

  @override
  String get settingsAnalyticsSubtitle =>
      'Anonymous events that show which features help. No health data.';

  @override
  String get settingsCrashReports => 'Crash reports';

  @override
  String get settingsCrashReportsSubtitle =>
      'Error details that help us fix bugs. No personal data.';

  @override
  String get healthConsentTitle => 'Your body data, your call';

  @override
  String get healthConsentIntro =>
      'To build your plan, Fighter Edge needs data about your body and health. The law treats this data as sensitive, so we ask for your explicit consent first.';

  @override
  String get healthConsentWhatTitle => 'What we store';

  @override
  String get healthConsentWhat =>
      'Age, height, weight and target weight, body fat if you add it, the energy profile you choose, activity level, diet, allergies and intolerances, and the food, weight and training you log.';

  @override
  String get healthConsentWhyTitle => 'What it\'s used for';

  @override
  String get healthConsentWhy =>
      'Only to calculate your targets, show your progress and guide you. Never for ads, and never sold.';

  @override
  String get healthConsentWhereTitle => 'Where it\'s kept';

  @override
  String get healthConsentWhere =>
      'In your account on Google Firebase. Only you can read it.';

  @override
  String get healthConsentWithdraw =>
      'You can withdraw your consent at any time in Settings > Privacy. The app can\'t work without this data, so withdrawing deletes your account and its data.';

  @override
  String get healthConsentStatement =>
      'I agree that Fighter Edge stores and uses my health data as described here and in the Privacy Policy.';

  @override
  String get healthConsentAgree => 'I agree';

  @override
  String get healthConsentSignOut => 'Not now, sign out';

  @override
  String get healthConsentDeleteAccount => 'Delete my account instead';

  @override
  String get healthConsentGuestWhere =>
      'On this phone only, until you save your plan in an account. Then in your account on Google Firebase. Only you can read it.';

  @override
  String get healthConsentGuestWithdraw =>
      'Nothing leaves this phone until you create an account. After that, you can withdraw your consent at any time in Settings > Privacy. The app can\'t work without this data, so withdrawing deletes your account and its data.';

  @override
  String get healthConsentGuestDecline => 'Not now';

  @override
  String get settingsHealthData => 'Health data';

  @override
  String settingsHealthDataGranted(String date) {
    return 'You agreed on $date';
  }

  @override
  String get settingsHealthDataGrantedNoDate => 'You agreed to its use';

  @override
  String get settingsHealthDataWithdrawTitle => 'Withdraw consent?';

  @override
  String get settingsHealthDataWithdrawBody =>
      'Fighter Edge can\'t calculate your plan or track your progress without your health data. Withdrawing your consent therefore means deleting your account and all its data.';

  @override
  String get settingsHealthDataWithdrawConfirm => 'Delete my account';

  @override
  String get deleteAccountSubscriptionWarning =>
      'Deleting your account doesn\'t cancel your subscription. Cancel it first in your App Store or Google Play account settings, or it keeps renewing.';

  @override
  String get trainTabReaction => 'Reaction';

  @override
  String get reactionTitle => 'Reaction Drill';

  @override
  String get reactionHeadline => 'The coach calls it. You react.';

  @override
  String get reactionSoundHint =>
      'Sound on. One move per call, shuffled every run.';

  @override
  String get reactionDisciplineGrappling => 'Wrestling';

  @override
  String get reactionDisciplineStriking => 'Striking';

  @override
  String get reactionDisciplineMma => 'MMA';

  @override
  String get reactionLevelBeginner => 'Beginner';

  @override
  String get reactionLevelIntermediate => 'Intermediate';

  @override
  String get reactionLevelAdvanced => 'Advanced';

  @override
  String get reactionLevelAdvancedPlus => 'Advanced+';

  @override
  String get reactionCoachVoice => 'Coach voice';

  @override
  String get reactionVoiceUsMale => 'US male';

  @override
  String get reactionVoiceUkMale => 'UK male';

  @override
  String get reactionVoiceUsFemale => 'US female';

  @override
  String get reactionVoicePhone => 'Phone voice';

  @override
  String get reactionPaceSteady => 'Steady';

  @override
  String get reactionPaceSprint => 'Sprint';

  @override
  String get reactionStatDuration => 'Duration';

  @override
  String get reactionStatReact => 'Reaction';

  @override
  String reactionInTheMix(int count) {
    return 'IN THE MIX · $count';
  }

  @override
  String get reactionStart => 'Start drill';

  @override
  String get reactionGetInStance => 'GET IN STANCE';

  @override
  String get reactionStop => 'Stop';

  @override
  String get reactionTimeUp => 'TIME';

  @override
  String reactionSummary(int calls, int moves) {
    return '$calls calls · $moves moves';
  }

  @override
  String get reactionAgain => 'Go again';

  @override
  String get reactionDone => 'Done';

  @override
  String get reactionNoVoice =>
      'No voice on this device. Follow the calls on screen.';

  @override
  String get reactionTestVoice => 'Test voice';

  @override
  String get reactionShowAll => 'Show all';

  @override
  String get reactionShowLess => 'Show less';

  @override
  String get reactionPause => 'Pause';

  @override
  String get reactionResume => 'Resume';

  @override
  String get reactionPaused => 'PAUSED';

  @override
  String reactionTimeLeft(String time) {
    return '$time left';
  }

  @override
  String reactionCallNumber(int n) {
    return 'CALL $n';
  }

  @override
  String reactionFinishedSummary(int calls, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      calls,
      locale: localeName,
      other: '$calls calls',
      one: '1 call',
    );
    return '$_temp0 in $time';
  }

  @override
  String reactionNextLevel(String level) {
    return 'Ready for $level?';
  }

  @override
  String reactionStopped(String time, int calls) {
    String _temp0 = intl.Intl.pluralLogic(
      calls,
      locale: localeName,
      other: '$calls calls',
      one: '1 call',
    );
    return 'Stopped at $time · $_temp0';
  }

  @override
  String get reactionLeaveTitle => 'Leave the drill?';

  @override
  String get reactionLeaveBody => 'This run will end.';

  @override
  String get reactionLeaveStay => 'Keep going';

  @override
  String get reactionLeaveConfirm => 'Leave';

  @override
  String reactionBlockRestNote(String time, int min, int max) {
    return '+$time s rest every $min–$max calls';
  }

  @override
  String devMessageFrom(String from) {
    return 'FROM $from';
  }

  @override
  String get devMessageGotIt => 'Got it';

  @override
  String get foodMarkEaten => 'Mark as eaten';

  @override
  String get foodMarkNotEaten => 'Mark as not eaten';

  @override
  String foodMarkedEaten(String name) {
    return '$name marked as eaten';
  }

  @override
  String foodMarkedNotEaten(String name) {
    return '$name marked as not eaten';
  }

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonSaveMeal => 'Save meal';

  @override
  String get commonUnsave => 'Unsave';

  @override
  String get commonDelete => 'Delete';

  @override
  String get authWelcomeBack => 'Welcome back';

  @override
  String get authWelcomeBackSubtitle => 'Sign in to continue your camp';

  @override
  String get authEmailRequired => 'Enter your email.';

  @override
  String get authEmailIncomplete => 'That email looks incomplete.';

  @override
  String get authPasswordRequired => 'Enter your password.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authSigningIn => 'Signing in...';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authNoAccount => 'New here?';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authGenericError => 'Something went wrong. Try again.';

  @override
  String get authOr => 'OR';

  @override
  String get authBack => 'Back';

  @override
  String get authSignInProgress => 'Signing in…';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authContinueApple => 'Continue with Apple';

  @override
  String get authEmailCode => 'Email me a sign-in code';

  @override
  String get authMoreWays => 'More ways to sign in';

  @override
  String get startPromise => 'Training, food and fight week, built around you.';

  @override
  String get startGetStarted => 'Get started';

  @override
  String get startHaveAccount => 'I already have an account';

  @override
  String get signupTitle => 'Start your camp';

  @override
  String get signupSubtitle => 'Track training, weight, nutrition and more.';

  @override
  String get signupSaveTitle => 'Save your plan';

  @override
  String get signupSaveSubtitle =>
      'Create an account to keep your plan and your progress.';

  @override
  String get signupName => 'Name';

  @override
  String get signupConfirmPassword => 'Confirm password';

  @override
  String get signupCreating => 'Creating…';

  @override
  String get signupAcceptTerms =>
      'Please accept the terms to create your account.';

  @override
  String get signupAgreeLabel =>
      'I agree to the Terms of Service and Privacy Policy';

  @override
  String get signupAgreePrefix => 'I agree to the ';

  @override
  String get signupTermsShort => 'Terms';

  @override
  String get signupAnd => ' & ';

  @override
  String get signupAgreeSuffix => '';

  @override
  String get verifyTitle => 'Check your inbox';

  @override
  String get verifyTitleBlocking => 'Confirm your email to continue';

  @override
  String get verifyBodyNoEmail =>
      'We sent you a verification link. Open it and this screen will continue on its own.';

  @override
  String verifyBodyWithEmail(String email) {
    return 'We sent a verification link to $email. Open it and this screen will continue on its own.';
  }

  @override
  String get verifyBlockingNote =>
      'Your training, weight and fuel logs are safe. Verifying keeps access to your account if you ever change device.';

  @override
  String get verifyWaiting => 'Waiting for confirmation…';

  @override
  String get verifyConfirmed => 'I\'ve confirmed';

  @override
  String get verifyResend => 'Resend email';

  @override
  String verifyResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get verifyEmailSent => 'Verification email sent.';

  @override
  String get verifySignOut => 'Sign out and use a different email';

  @override
  String get verifyNotNow => 'Not now';

  @override
  String get verifiedTitle => 'Email confirmed';

  @override
  String get verifiedBody => 'Your account is secured.';

  @override
  String get verifiedContinue => 'Continue';

  @override
  String get dashboardFighter => 'Fighter';

  @override
  String get dashboardToday => 'Today';

  @override
  String get dashboardNoPlan => 'No sessions planned';

  @override
  String get dashboardWeekDone => 'Week complete';

  @override
  String get dashboardRestDay => 'Rest day';

  @override
  String get dashboardRecovery =>
      'Your planned sessions are done. Take time to recover.';

  @override
  String get dashboardPlanHint => 'Open Train to set up your week.';

  @override
  String dashboardNextUp(String day, String session) {
    return 'Next: $day · $session';
  }

  @override
  String dashboardRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String dashboardSessionDone(String session) {
    return '$session done';
  }

  @override
  String get dashboardLogSession => 'Log session';

  @override
  String get dashboardOpenCamp => 'Open camp';

  @override
  String get weeklyCardTitle => 'This week';

  @override
  String get weeklyCardRestWeek => 'Rest week';

  @override
  String get weeklyCardRestWeekHint =>
      'No sessions planned. Rest is part of the plan.';

  @override
  String weeklyCardProgress(int done, int planned) {
    return '$done of $planned done';
  }

  @override
  String weeklyCardNext(String day, String session) {
    return 'Next: $day $session';
  }

  @override
  String get weeklyCardAllDone => 'All planned sessions done';

  @override
  String get weeklyCardNothingLeft => 'No more sessions planned this week';

  @override
  String weeklyCardTarget(int target) {
    return '$target needed to count this week';
  }

  @override
  String weeklyCardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks in a row',
      one: '1 week in a row',
    );
    return '$_temp0';
  }

  @override
  String get weeklyCardReview => 'Weekly review';

  @override
  String get reviewTitle => 'Weekly review';

  @override
  String reviewWeekOf(String date) {
    return 'Week of $date';
  }

  @override
  String get reviewTraining => 'Training';

  @override
  String reviewSessionsDone(int done, int planned) {
    return '$done of $planned sessions done';
  }

  @override
  String get reviewFood => 'Food';

  @override
  String get reviewFoodNoTarget =>
      'Set up Fuel to compare your week with a target.';

  @override
  String get reviewFoodNoLogs => 'No meals logged this week.';

  @override
  String reviewFoodAverage(int average, int target) {
    return 'Average $average kcal a day against a target of $target.';
  }

  @override
  String get reviewWeight => 'Weight';

  @override
  String get reviewWeightNoData => 'Not enough weigh-ins for a trend yet.';

  @override
  String get reviewWeightNoPath => 'No weight path to compare with.';

  @override
  String reviewWeightPath(String change) {
    return 'Path: $change this week';
  }

  @override
  String get reviewRecommendation => 'Recommendation';

  @override
  String get reviewRecMoveSession =>
      'You have a planned session left over. Move it to today?';

  @override
  String reviewRecLower(int kcal) {
    return 'Your weight is above your path and you ate to your target. Lower your daily target by $kcal kcal?';
  }

  @override
  String reviewRecRaise(int kcal) {
    return 'Your weight is below your path and you ate to your target. Raise your daily target by $kcal kcal?';
  }

  @override
  String get reviewHoldOnPath => 'You are on path. Keep your plan as it is.';

  @override
  String get reviewHoldNoTarget =>
      'Set up Fuel to get a calorie target before changes can be suggested.';

  @override
  String get reviewHoldNeedLogs =>
      'Log at least four days of food before your target is changed.';

  @override
  String get reviewHoldIntake =>
      'You were not close to your target this week, so it stays. Aim for it first.';

  @override
  String get reviewHoldNoPath =>
      'Not enough weigh-ins, or no path to judge the scale by. Your target stays.';

  @override
  String get reviewHoldFloor =>
      'Eating less would go under your resting energy estimate. Your target stays.';

  @override
  String get reviewAccept => 'Accept';

  @override
  String get reviewKeepCurrent => 'Keep current';

  @override
  String get reviewGotIt => 'Got it';

  @override
  String get reviewAccepted => 'You accepted this review.';

  @override
  String get reviewKept => 'You kept your current plan.';

  @override
  String get dashboardSetFuel => 'Set a fuel target';

  @override
  String get dashboardFuelInfo => 'Why this target matters';

  @override
  String get dashboardFuelExplanation =>
      'Calories support your goal. Protein supports recovery and muscle. Carbohydrates provide energy for training.';

  @override
  String get commonClose => 'Close';

  @override
  String get dashboardVerifyEmail => 'Verify your email';

  @override
  String get dashboardConfirmEmail => 'Confirm your email';

  @override
  String dashboardChecklistProgress(int done, int total) {
    return '$done of $total complete';
  }

  @override
  String get nutritionKcalLeft => 'kcal left';

  @override
  String nutritionOverTarget(int kcal) {
    return 'Today\'s target met, plus $kcal kcal';
  }

  @override
  String get nutritionViewPlan => 'View fuel plan';

  @override
  String get nutritionRecipesFit => 'Recipes that fit';

  @override
  String nutritionMacroGrams(int value, int target) {
    return '$value / $target g';
  }

  @override
  String nutritionGrams(int value) {
    return '$value g';
  }

  @override
  String get trainingSessionDone => 'Done';

  @override
  String get tplGenericSkill => 'Skill session';

  @override
  String get tplGenericSparring => 'Sparring session';

  @override
  String get tplGenericConditioning => 'Conditioning session';

  @override
  String get tplGenericStrength => 'Strength session';

  @override
  String get tplGenericRecovery => 'Recovery session';

  @override
  String get tplGenericGymClass => 'Gym class';

  @override
  String get planDisciplineBoxing => 'Boxing';

  @override
  String get planDisciplineKickboxing => 'Kickboxing';

  @override
  String get planDisciplineMuayThai => 'Muay Thai';

  @override
  String get planDisciplineWrestling => 'Wrestling';

  @override
  String get planDisciplineBjj => 'BJJ';

  @override
  String get planDisciplineMma => 'MMA';

  @override
  String planSessionMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String planSessionSubtitle(String discipline, int minutes) {
    return '$discipline · $minutes min';
  }

  @override
  String get planStatusSkipped => 'Skipped';

  @override
  String get planStatusNotDone => 'Not done';

  @override
  String planStatusMovedTo(String day) {
    return 'Moved to $day';
  }

  @override
  String planStatusMovedFrom(String day) {
    return 'Moved from $day';
  }

  @override
  String get planActionSkip => 'Skip';

  @override
  String get planActionMoveToToday => 'Move to today';

  @override
  String get planActionPutBack => 'Put back';

  @override
  String get planActionMore => 'More options';

  @override
  String trainingLogNamedSession(String session) {
    return 'Log $session';
  }

  @override
  String get trainTools => 'Tools';

  @override
  String get trainTimerToolSubtitle =>
      'Open intervals for sparring, MMA, boxing or BJJ';

  @override
  String get onboardingBack => 'Back';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String onboardingSummary(int days, String level, String goal) {
    return '$days days a week · $level · $goal';
  }

  @override
  String get onboardingLoseFat => 'Lose fat';

  @override
  String get onboardingMaintain => 'Maintain weight';

  @override
  String get onboardingGainMuscle => 'Gain muscle';

  @override
  String get onboardingBeginner => 'Beginner';

  @override
  String get onboardingIntermediate => 'Intermediate';

  @override
  String get onboardingAdvanced => 'Advanced';

  @override
  String get onboardingFighter => 'Fighter';

  @override
  String get welcomeProgressTitle => 'See your progress.';

  @override
  String get welcomeCampTitle => 'Your camp, organised.';

  @override
  String get welcomeCampBody =>
      'Training week, weight and fuel in one place — built around the days you can actually train.';

  @override
  String get welcomeFuelTitle => 'Fuel that matches the work.';

  @override
  String get welcomeFuelBody =>
      'EdgeFuel sets your calories and macros from your body and your training load, then keeps score as you log.';

  @override
  String get welcomeProgressBody =>
      'Your training rhythm, weight trend and session history show progress week over week — not just today.';

  @override
  String get welcomeWeeklyPlan => 'Weekly plan';

  @override
  String get welcomeSessionLog => 'Session log';

  @override
  String get welcomeWeighIns => 'Weigh-ins';

  @override
  String get welcomeDailyTarget => 'Daily target';

  @override
  String get welcomeMacroSplit => 'Macro split';

  @override
  String get welcomeMealLog => 'Meal log';

  @override
  String get welcomeStreaks => 'Consistency';

  @override
  String get welcomeWeightTrend => 'Weight trend';

  @override
  String get welcomeHistory => 'History';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeBuildPlan => 'Build my plan';

  @override
  String welcomeDuration(int count) {
    return 'About 2 minutes · $count quick questions';
  }

  @override
  String get setupCampEyebrow => 'Fresh account';

  @override
  String get setupCampQuestion => 'What should Fighter Edge build first?';

  @override
  String get setupCampHint =>
      'Pick the outcome that should shape your first training camp.';

  @override
  String get setupNutritionEyebrow => 'Nutrition goal';

  @override
  String get setupNutritionQuestion => 'What should EdgeFuel optimize for?';

  @override
  String get setupNutritionHint =>
      'This creates your first calorie and macro target. You can edit it later.';

  @override
  String get setupBodyEyebrow => 'Body basics';

  @override
  String get setupBodyQuestion => 'Tell us your starting point.';

  @override
  String get setupBodyHint =>
      'No weight class needed. Use normal body details so your target is personal.';

  @override
  String get setupEquationEyebrow => 'Calorie formula';

  @override
  String get setupEquationQuestion => 'Which formula fits your body?';

  @override
  String get setupEquationHint =>
      'Calorie formulas differ slightly between male and female physiology — about 80 kcal a day either way. It only fine-tunes your estimate, so skip it if you\'d rather.';

  @override
  String get setupActivityEyebrow => 'Daily activity';

  @override
  String get setupActivityQuestion => 'Outside the gym, how active are you?';

  @override
  String get setupActivityHint =>
      'This is separate from training days so calories are not double-counted.';

  @override
  String get setupRhythmEyebrow => 'Training rhythm';

  @override
  String get setupRhythmQuestion => 'How many days can you train?';

  @override
  String get setupRhythmHint =>
      'Choose a realistic week. Consistency beats an impossible plan.';

  @override
  String get setupReviewEyebrow => 'Review';

  @override
  String get setupReviewQuestion => 'Your first plan is ready.';

  @override
  String get setupReviewHint =>
      'Fighter Edge will start you fresh: clean dashboard, training week, and an EdgeFuel target.';

  @override
  String get setupCampStructure => 'Build fight-camp structure';

  @override
  String get setupCampLoseWeight => 'Lose weight safely';

  @override
  String get setupCampGainMuscle => 'Gain muscle';

  @override
  String get setupCampTechnique => 'Improve technique';

  @override
  String get setupCampCompetition => 'Get competition ready';

  @override
  String get setupGoalLoseDescription =>
      'Reduce body fat while preserving strength and training quality.';

  @override
  String get setupGoalMaintainLabel => 'Maintain';

  @override
  String get setupGoalMaintainDescription =>
      'Hold your current weight and support consistent performance.';

  @override
  String get setupGoalGainDescription =>
      'Build muscle with a controlled calorie surplus.';

  @override
  String get setupEquationHigher => 'Male physiology';

  @override
  String get setupEquationLower => 'Female physiology';

  @override
  String get setupEquationNeutral => 'Prefer not to say';

  @override
  String get setupEquationHigherHint => 'The standard formula for male bodies.';

  @override
  String get setupEquationLowerHint =>
      'The standard formula for female bodies.';

  @override
  String get setupEquationNeutralHint =>
      'We\'ll use the midpoint and show a slightly wider range.';

  @override
  String get setupActivityVeryLow => 'Very low';

  @override
  String get setupActivityLight => 'Light';

  @override
  String get setupActivityModerate => 'Moderate';

  @override
  String get setupActivityHigh => 'High';

  @override
  String get setupActivityVeryHigh => 'Very high';

  @override
  String get setupActivityVeryLowHint =>
      'Mostly sitting — desk job, minimal walking.';

  @override
  String get setupActivityLightHint =>
      'On your feet sometimes — teaching, light retail, short walks.';

  @override
  String get setupActivityModerateHint =>
      'Regularly active — physical job, daily walking, errands on foot.';

  @override
  String get setupActivityHighHint =>
      'Very active day-to-day — physical labor, long shifts on your feet.';

  @override
  String get setupActivityVeryHighHint =>
      'Constant movement — manual labor, courier work, farming.';

  @override
  String get setupAge => 'Age';

  @override
  String get setupHeight => 'Height cm';

  @override
  String get setupCurrentWeight => 'Current weight kg';

  @override
  String get setupTargetMilestone => 'Target milestone in kg';

  @override
  String get setupGainMilestone => 'Gain milestone in kg';

  @override
  String get setupOptionalMilestone =>
      'Optional: leave blank and Fighter Edge starts with a safe 5% milestone.';

  @override
  String get setupSummaryCamp => 'Camp';

  @override
  String get setupSummaryNutrition => 'Nutrition';

  @override
  String get setupSummaryExperience => 'Experience';

  @override
  String get setupSummaryTraining => 'Training';

  @override
  String get setupSummaryActivity => 'Daily activity';

  @override
  String setupDaysPerWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days per week',
      one: '1 day per week',
    );
    return '$_temp0';
  }

  @override
  String setupDaysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days per week',
      one: 'day per week',
    );
    return '$_temp0';
  }

  @override
  String get setupFewerDays => 'Fewer days';

  @override
  String get setupMoreDays => 'More days';

  @override
  String get setupCreatingPlan => 'Creating your plan...';

  @override
  String get setupStartPlan => 'Start my plan';

  @override
  String get setupContinue => 'Continue';

  @override
  String get setupSkipTarget => 'Skip detailed target for now';

  @override
  String get setupSaveError => 'Could not save setup. Try again.';

  @override
  String get setupBodyMissing => 'Complete your body details first.';

  @override
  String get setupReviewNeeded =>
      'These details need review before we create a target.';

  @override
  String get setupOpenError => 'Could not open your plan. Try again.';

  @override
  String get setupAgeError =>
      'Enter an age from 18 to 90 for automated targets.';

  @override
  String get setupHeightError => 'Enter height in cm, for example 178.';

  @override
  String get setupWeightError =>
      'Enter current weight in kg, from 35 to 220 (for example 78).';

  @override
  String get setupScreeningError =>
      'Review every health question before creating a target.';

  @override
  String get setupTargetError =>
      'Target weight should be a realistic kg value.';

  @override
  String get setupLossTargetError =>
      'For weight loss, target weight should be below current weight.';

  @override
  String get setupGainTargetError =>
      'For weight gain, target weight should be above current weight.';

  @override
  String get setupHealthTitle => 'Quick health check';

  @override
  String get setupHealthHint =>
      'We store only yes/no flags, never details. If any apply, we\'ll ask you to check with a qualified professional before showing an automated plan.';

  @override
  String get setupHealthPregnant => 'Pregnant or breastfeeding';

  @override
  String get setupHealthEatingDisorder => 'Eating-disorder history or symptoms';

  @override
  String get setupHealthDiabetes => 'Diabetes requiring medication';

  @override
  String get setupHealthKidney => 'Kidney disease';

  @override
  String get setupHealthLiver => 'Serious liver disease';

  @override
  String get setupHealthOtherDiet => 'Another clinician-managed diet';

  @override
  String get setupHealthReviewed => 'I reviewed every health question';

  @override
  String get setupReasonScreeningUnanswered =>
      'Review the health questions before an automated target can be shown.';

  @override
  String get setupReasonScreeningNeedsReview =>
      'Please check with a qualified professional before an automated plan.';

  @override
  String get setupReasonUnderAge =>
      'Automated plans are only available to adults 18 and over.';

  @override
  String get setupReasonInvalidVitals =>
      'Height, weight, or age don\'t look like valid numbers.';

  @override
  String get setupReasonUnderweight =>
      'Your current stats indicate an underweight range, so an automated fat-loss plan is blocked.';

  @override
  String get setupReasonInvalidFatLoss =>
      'Your target weight should be below your current weight for a fat-loss plan.';

  @override
  String get setupReasonInvalidMuscleGain =>
      'Your target weight should be above your current weight for a muscle-gain plan.';

  @override
  String get setupReasonMissingTarget =>
      'A target weight is needed for this goal.';

  @override
  String get setupReasonMissingPace => 'A pace is needed for this goal.';

  @override
  String get setupReasonRmrRange =>
      'Your inputs produced an estimate outside a safe range — double-check height, weight, and age.';

  @override
  String get fuelSetupTitle => 'Fuel setup';

  @override
  String get fuelSetupSignIn => 'Sign in to set up EdgeFuel.';

  @override
  String get fuelStepGoal => 'Goal';

  @override
  String get fuelStepBody => 'Body';

  @override
  String get fuelStepActivity => 'Activity';

  @override
  String get fuelStepTraining => 'Training';

  @override
  String get fuelStepFood => 'Food';

  @override
  String get fuelStepReview => 'Review';

  @override
  String fuelStepProgress(int current, int total, String title) {
    return 'Step $current of $total · $title';
  }

  @override
  String get fuelSetupNext => 'Next';

  @override
  String get fuelSetupSaveError => 'Could not save your Fuel plan. Try again.';

  @override
  String get fuelGoalQuestion => 'What are you training for?';

  @override
  String get fuelGoalHint =>
      'This sets the direction of your plan. You can adjust the pace later.';

  @override
  String get fuelBodyQuestion => 'Tell us about your body';

  @override
  String get fuelBodyHint =>
      'Used only to estimate your energy needs — never shown publicly.';

  @override
  String get fuelAge => 'Age in years';

  @override
  String get fuelHeight => 'Height in cm';

  @override
  String get fuelCurrentWeight => 'Current weight in kg';

  @override
  String get fuelTargetWeight => 'Target weight in kg';

  @override
  String get fuelActivityQuestion => 'Your normal activity';

  @override
  String get fuelActivityHint =>
      'Day-to-day movement outside training — Fighter Edge sessions are counted separately next.';

  @override
  String get fuelTrainingQuestion => 'Your training week';

  @override
  String get fuelTrainingHint =>
      'Fighter Edge sessions per week — used so we never double-count training inside your activity level.';

  @override
  String get fuelFewerDays => 'Fewer training days per week';

  @override
  String get fuelMoreDays => 'More training days per week';

  @override
  String fuelDaysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days / week',
      one: 'day / week',
    );
    return '$_temp0';
  }

  @override
  String get fuelPaceQuestion => 'How fast?';

  @override
  String get fuelPaceGentle => 'Gentle';

  @override
  String get fuelPaceStandard => 'Standard';

  @override
  String get fuelPaceUpper => 'Upper limit';

  @override
  String get fuelPaceConservative => 'Conservative';

  @override
  String get fuelPaceGentleHint => '~0.25% body weight per week.';

  @override
  String get fuelPaceStandardHint =>
      '~0.5% body weight per week — recommended.';

  @override
  String get fuelPaceUpperHint =>
      '~0.75% body weight per week, the automated limit.';

  @override
  String get fuelPaceConservativeHint => '~0.10–0.25% body weight per week.';

  @override
  String get fuelPaceGainHint =>
      '~0.25–0.50% body weight per week — recommended.';

  @override
  String get fuelFoodQuestion => 'Food preferences';

  @override
  String get fuelFoodHint =>
      'Optional. Used to leave out recipes that don\'t fit you.';

  @override
  String get fuelDietType => 'Diet type';

  @override
  String get fuelDietOmnivore => 'Omnivore';

  @override
  String get fuelDietVegetarian => 'Vegetarian';

  @override
  String get fuelDietVegan => 'Vegan';

  @override
  String get fuelDietPescatarian => 'Pescatarian';

  @override
  String get fuelDietHalal => 'Halal';

  @override
  String get fuelAllergens => 'Allergens (comma-separated)';

  @override
  String get fuelDislikes => 'Disliked foods (comma-separated)';

  @override
  String get fuelMealsPerDay => 'Meals per day';

  @override
  String get fuelFewerMeals => 'Fewer meals per day';

  @override
  String get fuelMoreMeals => 'More meals per day';

  @override
  String get fuelBudget => 'Budget';

  @override
  String get fuelBudgetLow => 'Low';

  @override
  String get fuelBudgetMedium => 'Medium';

  @override
  String get fuelBudgetHigh => 'High';

  @override
  String get fuelCookingTime => 'Cooking time available';

  @override
  String get fuelCookingQuick => 'Quick';

  @override
  String get fuelCookingModerate => 'Moderate';

  @override
  String get fuelCookingExtended => 'Extended';

  @override
  String get fuelReviewMoreSteps => 'A few steps left';

  @override
  String get fuelReviewMoreStepsHint =>
      'Finish the earlier steps to see your personalized plan.';

  @override
  String get fuelReviewUnsupported => 'We can\'t automate this yet';

  @override
  String get fuelReviewProfessional => 'Please check with a professional first';

  @override
  String get fuelReviewProfessionalIntro =>
      'Based on what you shared, an automated plan isn\'t appropriate here:';

  @override
  String get fuelReviewProfessionalOutro =>
      'Speak with a qualified professional before starting an automated plan. You can still track meals and habits without calorie targets.';

  @override
  String get fuelReviewTitle => 'Your plan';

  @override
  String get fuelReviewHint =>
      'An estimate, not a diagnosis. You can revisit this any time.';

  @override
  String get fuelReviewDailyTarget => 'Daily target';

  @override
  String fuelReviewMaintenanceRange(String low, String high) {
    return 'Maintenance range $low–$high kcal';
  }

  @override
  String get fuelReviewAssumptions => 'Assumptions';

  @override
  String get fuelReviewGoal => 'Goal';

  @override
  String get fuelReviewEquation => 'Equation';

  @override
  String get fuelReviewActivity => 'Daily activity';

  @override
  String get fuelReviewPace => 'Pace';

  @override
  String get fuelReviewProteinBasedOn => 'Protein based on';

  @override
  String get fuelReviewConfidence => 'Confidence';

  @override
  String get fuelReviewFiber => 'Fiber range';

  @override
  String get fuelReviewWorthKnowing => 'Worth knowing';

  @override
  String get fuelReviewConfirm => 'Confirm my plan';

  @override
  String get fuelReviewFooter =>
      'You can hide calorie numbers and use meal tracking only, or adjust these targets later in Fuel settings.';

  @override
  String get fuelConfidenceHigh => 'High confidence';

  @override
  String get fuelConfidenceMedium => 'Medium confidence';

  @override
  String get fuelConfidenceLow => 'Low confidence';

  @override
  String get fuelWarningRmr =>
      'Your pace was reduced so your target never drops below your estimated resting energy.';

  @override
  String get fuelWarningCarbs =>
      'Your deficit was reduced to keep enough carbohydrate for high training load.';

  @override
  String get fuelWarningProtein =>
      'Even at maintenance calories, this protein target leaves little room for carbohydrate — consider a lower protein target or lighter training load.';

  @override
  String get fuelWarningZeroCarbs =>
      'Carbohydrate grams were clamped to zero after fat and protein were allocated.';

  @override
  String get fuelPlanEmpty => 'No plan yet';

  @override
  String get fuelPlanEmptyHint =>
      'Run the EdgeFuel setup to get a personalized daily target.';

  @override
  String get fuelPlanStart => 'Start setup';

  @override
  String get fuelPlanCalculationTitle => 'How this was calculated';

  @override
  String get fuelPlanMidpoint => 'midpoint';

  @override
  String fuelPlanCalculation(String rmr, String equation) {
    return 'Estimated resting energy: $rmr kcal (Mifflin–St Jeor, $equation). Multiplied by your activity factor, then adjusted for your goal pace. This is an estimate, not a diagnosis — recalculate any time by revisiting setup.';
  }

  @override
  String get fuelPlanRedo => 'Redo setup';

  @override
  String get planReadyExplanation =>
      'Your plan is based on your goals and training days. You can adjust it as your training changes.';

  @override
  String get planReadyTitle => 'Your first Fighter Edge plan is ready';

  @override
  String get planReadyWeekTitle => 'Your first 7 days';

  @override
  String get planReadyWeekFootnote =>
      'The other days are rest. You can move or skip any session later.';

  @override
  String get planReadyReadOnly => 'Continue read-only';

  @override
  String get planReadyDisclaimer =>
      'Targets are estimates, not medical advice. Review your inputs anytime in EdgeFuel.';

  @override
  String get planReadyCalories => 'Daily calories';

  @override
  String get planReadyMissingTarget =>
      'Your training week is ready. Add body details in Fuel to calculate a daily target.';

  @override
  String get planReadyGuestNote =>
      'Save it in an account to keep it. Until then it stays on this phone.';

  @override
  String get planReadySavePlan => 'Save my plan';

  @override
  String get planReadySaved => 'Your plan is saved.';

  @override
  String get guestDraftDiscarded =>
      'This account already has a plan, so we kept it and deleted the answers you entered here.';

  @override
  String get profileFreePlan => 'Free plan';

  @override
  String get profileProActive => 'Pro subscription active';

  @override
  String get profileProDescription =>
      'Camp plans, corner cues, and the drill library';

  @override
  String get profileUpgrade => 'Upgrade';

  @override
  String get profileManage => 'Manage';

  @override
  String get settingsProPlan => 'Pro';

  @override
  String get settingsFreePlan => 'Free';

  @override
  String get paywallPlainTitle => 'Your camp, planned and fueled';

  @override
  String get paywallPlainSubtitle => 'One plan. Everything in Fighter Edge.';

  @override
  String get fuelRecipesTitle => 'Recipes for your day';

  @override
  String get paywallBenefitDrillsTitle => 'Drill library';

  @override
  String get paywallBenefitDrillsBody =>
      'Striking, wrestling, BJJ and clinch drills, each with key points, common mistakes and how to train it.';

  @override
  String get paywallAnnualPlan => 'Annual plan';

  @override
  String get paywallMonthlyPlan => 'Monthly plan';

  @override
  String get paywallBestValue => 'Best value';

  @override
  String get paywallContinueAnnual => 'Continue with annual plan';

  @override
  String get paywallContinueMonthly => 'Continue with monthly plan';

  @override
  String get paywallTrust =>
      'Secure checkout by Google Play or the App Store. Cancel anytime in your store account.';

  @override
  String get paywallRestore => 'Restore purchases';

  @override
  String get paywallRefreshStatus => 'Refresh purchase status';

  @override
  String get paywallManage => 'Manage or cancel subscription';

  @override
  String get paywallOnPro => 'You\'re on Pro';

  @override
  String get paywallOnProRefresh => 'Refresh status';

  @override
  String get paywallSync =>
      'Your store purchase is recognized. Pro unlocks after the secure account sync completes.';

  @override
  String get paywallPurchaseActive => 'Pro is active on your account.';

  @override
  String get paywallPurchasePending =>
      'Purchase received. We are confirming your Pro access securely.';

  @override
  String get paywallRestored => 'Your Pro access is restored.';

  @override
  String get paywallNothingToRestore => 'No active Pro access was found yet.';

  @override
  String paywallPerYear(String price) {
    return '$price / year';
  }

  @override
  String paywallPerMonth(String price) {
    return '$price / month';
  }

  @override
  String paywallAboutPerMonth(String price) {
    return 'About $price / month';
  }

  @override
  String paywallSave(int percent) {
    return 'Save about $percent%';
  }

  @override
  String fuelMealsLogged(int eaten, int total) {
    return 'Meals logged · $eaten/$total';
  }

  @override
  String get learningStart => 'Start here';

  @override
  String get learningChoose => 'Choose a discipline';

  @override
  String get learningChooseHint =>
      'We will remember your choice on this account. You can change it any time.';

  @override
  String get learningChange => 'Change path';

  @override
  String get learningStriking => 'Striking';

  @override
  String get learningWrestling => 'Wrestling';

  @override
  String get learningBjj => 'BJJ';

  @override
  String get learningClinch => 'Clinch';

  @override
  String get learningStrikingHint =>
      'Learn punches, defence and kicks in order.';

  @override
  String get learningWrestlingHint =>
      'Build your stance, then learn to take someone down and defend a takedown.';

  @override
  String get learningBjjHint =>
      'Brazilian jiu-jitsu: learn to move and escape when training on the ground.';

  @override
  String get learningClinchHint =>
      'Learn close-range holds, knees and control while standing.';

  @override
  String get learningFoundations => 'Foundations';

  @override
  String get learningBuilding => 'Building';

  @override
  String get learningSharp => 'Sharp';

  @override
  String learningCount(int completed, int total) {
    return '$completed of $total drills sharp';
  }

  @override
  String learningLearn(String drill) {
    return 'Learn: $drill';
  }

  @override
  String get learningLocked => 'Pro drill · path paused';

  @override
  String get learningViewPro => 'View Pro options';

  @override
  String get learningComplete => 'Path complete';

  @override
  String get learningCompleteHint =>
      'Keep practising these drills, or choose another discipline.';

  @override
  String get learningProgressHint =>
      'Sharp means you can repeat the drill with control.';

  @override
  String get learningNext => 'Next in your path';

  @override
  String learningAfter(String drill) {
    return 'After this drill: $drill';
  }

  @override
  String get learningKeepPractising =>
      'Keep practising this drill. Mark it Sharp when you can repeat it with control to advance your path.';

  @override
  String get learningPractiseLast =>
      'This is the last drill in your path. Keep practising, then mark it Sharp when you are ready.';

  @override
  String get fightAddTitle => 'Add your next fight';

  @override
  String get fightAddSubtitle => 'Countdown and a safe weight path';

  @override
  String get fightSetupTitle => 'Your fight';

  @override
  String get fightDateLabel => 'Fight date';

  @override
  String get fightDatePick => 'Choose date';

  @override
  String get fightWeighInLabel => 'Weigh-in';

  @override
  String get fightWeighInSameDay => 'Same day';

  @override
  String get fightWeighInDayBefore => 'Day before';

  @override
  String get fightWeighInTwoDays => '2 days before';

  @override
  String fightLimitLabel(String unit) {
    return 'Weight limit ($unit)';
  }

  @override
  String fightLimitError(String min, String max, String unit) {
    return 'Enter a limit between $min and $max $unit.';
  }

  @override
  String get fightCategoryLabel => 'Competition';

  @override
  String get fightCategoryWhy =>
      'This sets how much can safely come off in the final days.';

  @override
  String get fightCategoryGrappling => 'Wrestling and grappling';

  @override
  String get fightCategoryGrapplingHint => 'Wrestling, BJJ, ADCC';

  @override
  String get fightCategoryAmateur => 'Amateur striking';

  @override
  String get fightCategoryAmateurHint => 'Amateur boxing, amateur Muay Thai';

  @override
  String get fightCategoryOlympic => 'Olympic combat sports';

  @override
  String get fightCategoryOlympicHint => 'Judo, Olympic boxing, taekwondo';

  @override
  String get fightCategoryPro => 'Professional';

  @override
  String get fightCategoryProHint => 'Pro MMA, boxing, kickboxing, Muay Thai';

  @override
  String get fightCampLabel => 'Camp length';

  @override
  String fightCampWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get fightPathTitle => 'Your weight path';

  @override
  String get fightPathNow => 'Now';

  @override
  String get fightPathLimit => 'Limit';

  @override
  String get fightPathToGo => 'To go';

  @override
  String fightPathOnPace(String rate, String entry, String unit) {
    return 'On pace: lose $rate $unit a week to reach $entry $unit by fight week.';
  }

  @override
  String get fightPathHold =>
      'Within reach: hold your weight, and fight-week eating covers the rest.';

  @override
  String fightPathSupervision(String lightest, String unit) {
    return 'Only possible with a water cut in the last days, which needs a coach or dietitian. Your camp is planned at the fastest safe pace. On food alone, the lightest limit you can make by then is $lightest $unit.';
  }

  @override
  String fightPathNotSafe(String lightest, String unit) {
    return 'Not safe by this date. The lightest limit you can make safely is $lightest $unit: choose a heavier class or a later fight.';
  }

  @override
  String get fightPathAtWeight => 'You\'re at weight. Hold steady.';

  @override
  String get fightPathNeedsWeight =>
      'Log a weigh-in this week to see your path.';

  @override
  String get fightPathNeedsScreening =>
      'Complete Fuel setup to confirm adult eligibility and health screening before viewing weight guidance.';

  @override
  String get fightPathStartScreening => 'Complete Fuel setup';

  @override
  String get fightPathProfessionalReview =>
      'Your health answers need review by a qualified clinician or sports dietitian. Fighter Edge cannot plan a weight cut for you.';

  @override
  String get fightPathAdultsOnly =>
      'Weight cut plans are for adults. Plan your weight with your coach.';

  @override
  String get fightPathSource =>
      'Limits from the International Society of Sports Nutrition (2025).';

  @override
  String get fightSave => 'Save fight';

  @override
  String get fightRemove => 'Remove fight';

  @override
  String get fightRemoveTitle => 'Remove this fight?';

  @override
  String get fightRemoveBody =>
      'Your countdown and weight path are cleared. You can add a fight again any time.';

  @override
  String fightNight(String date) {
    return 'Fight night · $date';
  }

  @override
  String fightDaysToGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days to go',
      one: 'day to go',
    );
    return '$_temp0';
  }

  @override
  String fightPhaseCamp(int week, int total) {
    return 'Camp · week $week of $total';
  }

  @override
  String fightPhaseBeforeCamp(String date) {
    return 'Camp starts $date';
  }

  @override
  String fightPhaseFightWeek(int day) {
    return 'Fight week · day $day of 7';
  }

  @override
  String get fightPhaseWeighIn => 'Weigh-in today';

  @override
  String get fightPhaseRefuel => 'Weighed in: refuel';

  @override
  String get fightPhaseWeighedIn => 'Weighed in';

  @override
  String get fightPhaseFightDay => 'Fight day';

  @override
  String get fightDone => 'Fight done. Add your next one.';

  @override
  String get fightEdit => 'Edit fight';

  @override
  String get fightPathShortSupervision =>
      'Needs a supervised water cut. Tap to review.';

  @override
  String get fightPathShortNotSafe => 'Not safe by this date. Tap to review.';

  @override
  String get fightPathScreenTitle => 'Weight path';

  @override
  String get fightCheckpointsTitle => 'Weekly targets';

  @override
  String get fightCheckpointFightWeek => 'Fight week starts';

  @override
  String fightChartLimit(String value) {
    return 'Limit $value';
  }

  @override
  String get fightChartToday => 'Today';

  @override
  String get fightChartWeighIns => 'Weigh-ins';

  @override
  String get fightChartTrend => '7-day trend';

  @override
  String get fightChartPlan => 'Plan';

  @override
  String get fightChartEmpty => 'Log two weigh-ins to draw your trend.';

  @override
  String get fightWeekTitle => 'Fight week';

  @override
  String get fightWeekOpen => 'Fight week plan';

  @override
  String fightWeekStarts(String date) {
    return 'Starts $date';
  }

  @override
  String fightWeekWeighIn(String date) {
    return 'Weigh-in · $date';
  }

  @override
  String fightWeekCarbs(String kg, String unit, String date) {
    return 'Food takes about $kg $unit off in fight week: low fibre and fewer carbs from $date.';
  }

  @override
  String fightWeekFibre(String kg, String unit, String date) {
    return 'Food takes about $kg $unit off in fight week: low fibre from $date.';
  }

  @override
  String get fightWeekNoCut =>
      'No cut needed. Eat to your plan and hold your weight.';

  @override
  String fightWeekSupervision(String lightest, String unit) {
    return 'The food steps below cover part of it. The rest needs a water cut, which needs a coach or dietitian. On food alone, the lightest limit you can make is $lightest $unit.';
  }

  @override
  String get fightWeekNeedsWeight => 'Log a weigh-in to plan your fight week.';

  @override
  String get fightWeekWater =>
      'Drink normally all week. Fighter Edge never plans water cuts.';

  @override
  String get fightWeekToday => 'Today';

  @override
  String fightTodaySteps(String steps) {
    return 'Today: $steps';
  }

  @override
  String get fightWeekDays => 'Day by day';

  @override
  String get fightStepEat => 'Eat to plan';

  @override
  String get fightStepEatBody => 'Your usual camp targets.';

  @override
  String get fightStepFibre => 'Low fibre';

  @override
  String fightStepFibreBody(int grams) {
    return 'Under $grams g of fibre: white rice, white bread, eggs, meat and fish. Skip beans, wholegrains, nuts and raw vegetables.';
  }

  @override
  String get fightStepCarbs => 'Fewer carbs';

  @override
  String get fightStepCarbsBody =>
      'Smaller portions than usual of rice, bread, pasta and sweets. Keep protein up. If you feel dizzy or weak, eat.';

  @override
  String get fightStepWeighIn => 'Weigh-in';

  @override
  String get fightStepWeighInBody => 'Start your refuel straight after.';

  @override
  String get fightStepWeighInBodyNoRefuel =>
      'Weigh in. Afterwards, follow your coach\'s or dietitian\'s advice.';

  @override
  String get fightStepRefuel => 'Refuel';

  @override
  String get fightStepRefuelBody =>
      'Rehydration drink first, then fast carbs. Targets below.';

  @override
  String get fightStepFight => 'Fight';

  @override
  String get fightStepFightBody => 'Keep fibre low and eat foods you know.';

  @override
  String get fightRefuelTitle => 'After the weigh-in';

  @override
  String get fightRefuelDrink => 'Rehydration drink';

  @override
  String get fightRefuelDrinkWhen => 'Straight after the weigh-in';

  @override
  String fightRefuelPerHour(String amount) {
    return '$amount an hour';
  }

  @override
  String get fightRefuelCarbs => 'Fast carbs';

  @override
  String get fightRefuelCarbsWhen => 'After the drink';

  @override
  String fightRefuelUpTo(String amount) {
    return 'Up to $amount an hour';
  }

  @override
  String get fightRefuelTotal => 'Carbs in total';

  @override
  String get fightRefuelTotalWhen => 'Between weigh-in and fight';

  @override
  String get fightRefuelFibre => 'Fibre';

  @override
  String get fightRefuelFibreValue => 'Keep it low';

  @override
  String get fightRefuelFibreWhen => 'Until the fight';

  @override
  String get fightWeekSource =>
      'Steps and targets from the International Society of Sports Nutrition (2025).';

  @override
  String get fightWeekSourceSteps =>
      'Steps from the International Society of Sports Nutrition (2025).';

  @override
  String get fightRefuelOff =>
      'Refuel targets are not in this version. A sports dietitian has to review them first.';

  @override
  String get cornerBriefTitle => 'Corner Brief';

  @override
  String get cornerCueSeeProfessional =>
      'Your cut needs a coach or dietitian. Talk to one before fight week.';

  @override
  String get cornerCueSetUpFuel =>
      'Set up EdgeFuel and your corner can read your food too.';

  @override
  String get cornerCueFirstMeal =>
      'Log your first meal and your corner can read your day.';

  @override
  String cornerCueProtein(int grams) {
    return 'Protein is today\'s gap: $grams g to go.';
  }

  @override
  String cornerCueCarbsBeforeTraining(int grams) {
    return '$grams g of carbs to go. Get some in before you train.';
  }

  @override
  String cornerCueCarbs(int grams) {
    return 'Carbs are today\'s gap: $grams g to go.';
  }

  @override
  String cornerCueCalories(int kcal) {
    return '$kcal kcal left today. Plan your next meal.';
  }

  @override
  String get cornerCueOnTrack => 'On track today. Keep the next meal balanced.';

  @override
  String get deleteAccountFailed =>
      'Couldn\'t delete your account. Check your connection and try again.';

  @override
  String get syncNotSaved => 'Some changes weren\'t saved to your account.';

  @override
  String get syncRetry => 'Retry';

  @override
  String get syncRetrying => 'Retrying…';

  @override
  String get reactionRest => 'REST';

  @override
  String reactionRoundOf(int n, int total) {
    return 'ROUND $n OF $total';
  }

  @override
  String reactionRoundRestNote(String time) {
    return '$time rest between rounds';
  }

  @override
  String get reactionMoveTimeNote => 'Plus the time the move itself takes.';

  @override
  String get paywallBenefitCampTitle => 'Your camp week';

  @override
  String get paywallBenefitCampBody =>
      'Dated sessions for your week, built around your level and your fight date.';

  @override
  String get paywallBenefitFuelTitle => 'Fuel for training days';

  @override
  String get paywallBenefitFuelBody =>
      'Calorie and protein targets that move with the week you train.';

  @override
  String get paywallBenefitReviewTitle => 'Weekly review';

  @override
  String get paywallBenefitReviewBody =>
      'Each Sunday: what you did and what to change. You decide.';

  @override
  String get paywallBenefitWeightTitle => 'Safe weight path';

  @override
  String get paywallBenefitWeightBody =>
      'A weight path to your fight date, with safety limits.';

  @override
  String paywallTrialBadge(int days) {
    return '$days-day free trial';
  }

  @override
  String paywallTrialThen(int days, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days free, then $price',
      one: '1 day free, then $price',
    );
    return '$_temp0';
  }

  @override
  String get paywallStartTrial => 'Start free trial';

  @override
  String paywallTrialRenewalDisclosure(int days, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Free for $_temp0, then $price, renewing automatically until you cancel. Cancel at least 24 hours before the trial ends in your store account settings to avoid being charged. Payment is charged to your Apple ID or Google Play account at the end of the trial.';
  }

  @override
  String get paywallTrialActiveTitle => 'Your free trial is running';

  @override
  String get paywallTrialActiveBody =>
      'It becomes a paid plan when the trial ends unless you cancel in your store account.';

  @override
  String get paywallUnavailableTitle =>
      'Subscriptions aren\'t available here yet';

  @override
  String get paywallUnavailableBody =>
      'This version can\'t start a subscription yet. Your data stays saved.';

  @override
  String get readOnlyBanner =>
      'Your data is saved. Subscribe to keep training.';

  @override
  String get readOnlyBannerCta => 'See plans';

  @override
  String trialChipDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Trial · $days days left',
      one: 'Trial · 1 day left',
      zero: 'Trial · ends today',
    );
    return '$_temp0';
  }

  @override
  String get trialReminderTitle => 'Your free trial ends in 2 days';

  @override
  String get trialReminderBody =>
      'It renews unless you cancel in your store account. Your data stays saved either way.';

  @override
  String get planReadyStartFreeWeek => 'Start your free week';

  @override
  String planReadyStartTrialDays(int days) {
    return 'Start your $days-day free trial';
  }

  @override
  String get planReadyViewPlans => 'See plans';

  @override
  String get planReadyNotNowNote =>
      'Your plan stays saved. Logging needs a subscription.';

  @override
  String get paywallTrialCancelNote =>
      'Cancel in your store settings before the trial ends and you pay nothing.';

  @override
  String get paywallAfterTrialNote =>
      'If you don\'t subscribe after the trial, your plan and logs stay readable. Logging and sessions need a subscription.';

  @override
  String get paywallBenefitSessionTitle => 'Guided sessions';

  @override
  String get paywallBenefitSessionBody =>
      'Warm-up, timed rounds and cool-down in your planned sessions, with a corner cue on every drill break.';

  @override
  String get paywallContinue => 'Continue';

  @override
  String get fuelLogFood => 'Log food';

  @override
  String get fuelRecentFoods => 'Recent foods';

  @override
  String get fuelQuickAdd => 'Quick add';

  @override
  String get fuelEmptyLog =>
      'Nothing logged yet. Use Log food to add your first meal.';

  @override
  String fuelGramsLeft(int grams) {
    return '$grams g left';
  }

  @override
  String fuelConsumedKcal(int kcal) {
    return '$kcal kcal logged';
  }

  @override
  String fuelRemovedSnack(String name) {
    return '$name removed';
  }

  @override
  String fuelRepeatFood(String name) {
    return 'Log $name again';
  }

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationsOff => 'All off';

  @override
  String get settingsNotificationsPaused => 'Paused';

  @override
  String settingsNotificationsOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders on',
      one: '1 reminder on',
    );
    return '$_temp0';
  }

  @override
  String get notifScreenIntro =>
      'Reminders stay on this device. You pick each one, and you get at most one a day.';

  @override
  String get notifPermissionOffAndroid =>
      'Notifications are turned off for Fighter Edge in your phone settings. To get reminders, open Settings, Apps, Fighter Edge, Notifications and turn them on.';

  @override
  String get notifPermissionOffIos =>
      'Notifications are turned off for Fighter Edge in your phone settings. To get reminders, open Settings, Notifications, Fighter Edge and turn on Allow Notifications.';

  @override
  String get notifSectionReminders => 'Reminders';

  @override
  String get notifSessionTitle => 'Session reminder';

  @override
  String get notifSessionSubtitle =>
      'A short note before your usual training time';

  @override
  String get notifReviewTitle => 'Weekly review';

  @override
  String get notifReviewSubtitle => 'A Sunday evening look back at your week';

  @override
  String get notifSectionTiming => 'Timing';

  @override
  String get notifUsualTime => 'Usual training time';

  @override
  String get notifSessionLead => 'Remind me';

  @override
  String notifLeadOption(int minutes) {
    return '$minutes min before';
  }

  @override
  String get notifQuietStart => 'Quiet hours start';

  @override
  String get notifQuietEnd => 'Quiet hours end';

  @override
  String get notifQuietNote => 'Nothing is sent during quiet hours.';

  @override
  String get notifPauseAll => 'Pause all';

  @override
  String get notifPauseAllSubtitle =>
      'Silence every reminder until you turn this off';

  @override
  String get notifHelpTitle => 'Reminders not arriving?';

  @override
  String get notifHelpBody =>
      'Some phones stop apps in the background to save battery. If reminders come late or not at all, let Fighter Edge run in the background in your battery settings.';

  @override
  String get notifPrimerTitle => 'Want a reminder before your next session?';

  @override
  String get notifPrimerBody =>
      'One short note on the days you train, about an hour before. Never at night. You can change or stop it in Settings.';

  @override
  String get notifPrimerYes => 'Yes, remind me';

  @override
  String get notifPrimerNo => 'Not now';

  @override
  String get notifAutoPauseTitle => 'Keep these reminders?';

  @override
  String get notifAutoPauseBodySession =>
      'The last few session reminders went unopened, so we paused them. Keep them coming, or turn them off.';

  @override
  String get notifAutoPauseBodyReview =>
      'The last few weekly reviews went unopened, so we paused them. Keep them coming, or turn them off.';

  @override
  String get notifAutoPauseBodyGeneric =>
      'The last few of these reminders went unopened, so we paused them. Keep them coming, or turn them off.';

  @override
  String get notifAutoPauseKeep => 'Keep them';

  @override
  String get notifAutoPauseOff => 'Turn off';

  @override
  String get notifSessionSoonTitle => 'Your session is coming up';

  @override
  String notifSessionSoonBody(String time) {
    return 'Training at $time. A short warm-up first helps you start well.';
  }

  @override
  String notifSessionSoonFuelTitle(String time) {
    return 'Session at $time';
  }

  @override
  String get notifSessionSoonFuelBody =>
      'Your fuel window is open. Eat what sits well with you, then get your gear ready.';

  @override
  String get notifFuelWindowTitle => 'Fuel window is open';

  @override
  String notifFuelWindowBody(String time) {
    return 'Your $time session is coming. Eat what sits well with you, then train.';
  }

  @override
  String get notifReviewWeeklyTitle => 'Your week in review';

  @override
  String get notifReviewWeeklyBody =>
      'Take a minute to see how the week went and set up the next one.';

  @override
  String get notifFightWeekTitle => 'One week to fight day';

  @override
  String get notifFightWeekBody =>
      'Keep your sessions steady and your routine simple. Your camp plan has what is next.';

  @override
  String get notifFightTomorrowTitle => 'Fight day is tomorrow';

  @override
  String get notifFightTomorrowBody =>
      'Rest up and keep your routine. The work is done.';

  @override
  String get notifWeighInTitle => 'Weight check-in';

  @override
  String get notifWeighInBody =>
      'Log your weight if you track it. Skip it if today is not the day.';

  @override
  String get notifProteinTitle => 'Dinner tonight';

  @override
  String get notifProteinBody =>
      'A protein-rich meal after training helps you recover.';

  @override
  String get notifTipTitle => 'Fighter tip';

  @override
  String get notifTip0Body =>
      'Sleep is part of training. A steady bedtime this week pays off in your next session.';

  @override
  String get notifTip1Body =>
      'Five easy minutes of warm-up make the first round of any session better.';

  @override
  String get notifTip2Body =>
      'Pick one technique to sharpen today. A small focus beats a big plan.';

  @override
  String get notifTip3Body =>
      'After a hard session, eat a proper meal. Recovery starts on your plate.';

  @override
  String get notifTip4Body =>
      'Light mobility between sessions keeps your hips and shoulders ready.';

  @override
  String get notifTip5Body =>
      'Breathe slowly for a minute before sparring. A calm start sets up your rounds.';

  @override
  String get notifFuelTitle => 'Fuel window';

  @override
  String get notifFuelSubtitle =>
      'A heads-up before a hard session, when it is time to eat';

  @override
  String get notifFightTitle => 'Fight countdown';

  @override
  String get notifFightSubtitle => 'A note a week and a day before your fight';

  @override
  String get nutritionPausedTitle => 'Nutrition is paused';

  @override
  String get nutritionPausedBody =>
      'Food logging, nutrition numbers, weight tools and nutrition reminders are off. Training goes on as normal. Turn it back on whenever you like.';

  @override
  String get nutritionPausedResume => 'Turn nutrition back on';

  @override
  String get settingsSectionNutrition => 'Nutrition';

  @override
  String get settingsNutritionDisplay => 'Nutrition display';

  @override
  String get settingsNutritionDisplayNormal => 'Everything on';

  @override
  String get settingsNutritionDisplayPaused => 'Paused';

  @override
  String get nutritionModeNormalTitle => 'Show everything';

  @override
  String get nutritionModeNormalSubtitle =>
      'Targets, food log, weight and nutrition reminders.';

  @override
  String get nutritionModePausedTitle => 'Pause nutrition';

  @override
  String get nutritionModePausedSubtitle =>
      'Hides food, nutrition numbers, weight tools and nutrition reminders. Training continues.';

  @override
  String get reviewHoldPaused =>
      'Nothing to change this week. Keep your plan as it is.';

  @override
  String get nutritionNumbersHiddenTitle => 'Numbers are hidden';

  @override
  String get nutritionNumbersHiddenBody =>
      'Calories, grams, targets and weights are hidden. You can still log what you eat by name. Show them again whenever you like.';

  @override
  String get nutritionNumbersHiddenShow => 'Show numbers';

  @override
  String get nutritionModeHideTitle => 'Hide numbers';

  @override
  String get nutritionModeHideSubtitle =>
      'Hides calories, grams, targets and weight. You can still log foods by name.';

  @override
  String get settingsNutritionDisplayHidden => 'Numbers hidden';

  @override
  String nutritionAddedSnackNoNumbers(String name) {
    return '$name added';
  }

  @override
  String get nutritionLoggedByName =>
      'Log what you eat. The numbers stay hidden.';

  @override
  String get dayOneTitle => 'Day 1 of your camp';

  @override
  String get dayOneIntro => 'Here is where your camp begins.';

  @override
  String get dayOneToday => 'Today';

  @override
  String get dayOneNextUp => 'Up next';

  @override
  String dayOneSessionLine(String day, String title) {
    return '$day · $title';
  }

  @override
  String get dayOneUnlocked => 'Now unlocked';

  @override
  String get dayOneUnlockSession =>
      'Corner cues on every rest in the round timer';

  @override
  String get dayOneUnlockDrills =>
      'Striking, wrestling, BJJ and clinch drills, each with how to train it';

  @override
  String get dayOneUnlockReview =>
      'A weekly review each Sunday. You decide what changes.';

  @override
  String get dayOneStart => 'Let\'s go';

  @override
  String get sessionPlayerClose => 'Close session';

  @override
  String get sessionPlayerFinish => 'Finish';

  @override
  String get sessionPlayerSkip => 'Skip';

  @override
  String get sessionPlayerPause => 'Pause';

  @override
  String get sessionPlayerResume => 'Resume';

  @override
  String get sessionPlayerRest => 'Rest';

  @override
  String get sessionPlayerWarmUp => 'Warm-up';

  @override
  String sessionPlayerRoundOf(int round, int rounds) {
    return 'Round $round of $rounds';
  }

  @override
  String get sessionPlayerConditioning => 'Conditioning';

  @override
  String get sessionPlayerStrength => 'Strength';

  @override
  String get sessionPlayerMain => 'Session';

  @override
  String get sessionPlayerCoolDown => 'Cool-down';

  @override
  String get sessionPlayerDone => 'Done';

  @override
  String get sessionPlayerStatusDone => 'Session timer finished';

  @override
  String get sessionPlayerStatusRunning => 'In progress';

  @override
  String get sessionPlayerStatusPaused => 'Paused';

  @override
  String get sessionPlayerLeaveTitle => 'Leave the session?';

  @override
  String get sessionPlayerLeaveBody => 'It ends here and is not logged.';

  @override
  String get sessionPlayerTimeTrained => 'Time trained';

  @override
  String get sessionPlayerComingUp => 'Coming up';

  @override
  String get sessionPlayerFinishHint => 'Finish and record your effort.';

  @override
  String get sessionPlayerCallStrikes => 'Call strikes';

  @override
  String get sessionPlayerCallStrikesHint =>
      'Your corner calls moves out loud during rounds, in English.';

  @override
  String sessionPlayerTimeLeft(String time) {
    return 'Time left $time';
  }

  @override
  String get sessionPlayerProgress => 'Session progress';

  @override
  String sessionPlayerDrillRoundOf(int round, int rounds) {
    return 'Drill round $round of $rounds';
  }

  @override
  String sessionPlayerConditioningRoundOf(int round, int rounds) {
    return 'Conditioning $round of $rounds';
  }

  @override
  String sessionPlayerStrengthRoundOf(int round, int rounds) {
    return 'Strength $round of $rounds';
  }

  @override
  String get sessionPlayerEasyCardio => 'Easy cardio';

  @override
  String get sessionPlayerMobility => 'Mobility';

  @override
  String get sessionPlayerBreathing => 'Breathing';

  @override
  String sessionPlayerNextUp(String what) {
    return 'Next up: $what';
  }

  @override
  String sessionPlayerOpenDrill(String title) {
    return 'Open drill: $title';
  }

  @override
  String get cueWarmUpEasy =>
      'Get warm: Jog, skip or jump rope at an easy pace. Build up slowly until you feel warm and loose.';

  @override
  String get cueWarmUpMobility =>
      'Loosen up: Arm circles, hip circles, leg swings and torso twists. Use the full range, never force it.';

  @override
  String get cueFinisherCore =>
      'Core finisher: Plank, side plank on each side, dead bug, glute bridge. 40 seconds each, then go around again until time is up.';

  @override
  String get cueFinisherForm =>
      'Keep it clean: Stop a hold the moment your form goes. Breathe steadily and never hold your breath.';

  @override
  String get cueCoolDownWalk =>
      'Come down: Walk around and let your breathing settle. Take a few sips of water.';

  @override
  String get cueCoolDownStretch =>
      'Stretch: Hips, hamstrings, calves, shoulders and chest. Hold each for 30 seconds, breathe slowly and don’t bounce.';

  @override
  String get cueCondBag =>
      'Fight pace on the bag: Hit in combinations, then move your feet. Keep your hands up.';

  @override
  String get cueCondShadow =>
      'Fight pace, shadow: Move your feet and throw your techniques fast and clean. Finish every rep.';

  @override
  String get cueIntervalSprawl =>
      'Sprawls: Hips down, legs back, pop up fast. Pick a pace you can hold for the full two minutes.';

  @override
  String get cueIntervalBag =>
      'Bag burst: Hit the bag as hard and fast as you can, in combinations. Don’t pace yourself, you rest next.';

  @override
  String get cueIntervalShadow =>
      'Shadow burst: Shadowbox or shadow your moves at full speed. Big movement, fast hands, never stand still.';

  @override
  String get cueStrengthSquat =>
      'Goblet squat: Hold a dumbbell at your chest. Sit down between your hips, chest up, then stand tall. No weight needed.';

  @override
  String get cueStrengthPushUp =>
      'Push-up: Body in one straight line. Lower your chest to the floor and press back up. Drop to your knees if you need to.';

  @override
  String get cueStrengthRow =>
      'One-arm row: One hand and knee on a bench, a dumbbell in the other hand. Pull your elbow to your hip. Switch arms halfway through the round.';

  @override
  String get cueStrengthHinge =>
      'Hip hinge (RDL): Dumbbells in front of your thighs, soft knees. Push your hips back, keep your back flat, then stand tall.';

  @override
  String get cueStrengthSplitSquat =>
      'Split squat: One foot forward, one back. Lower straight down, back knee toward the floor, then push up. Switch legs halfway through the round.';

  @override
  String get cueStrengthPlank =>
      'Plank: Forearms on the floor, body in a straight line, glutes and belly tight. Hold it.';

  @override
  String get cueRecoveryCardio =>
      'Easy cardio: Walk, cycle or jog slowly. You should be able to talk the whole time.';

  @override
  String get cueRecoveryHips =>
      'Hips and back: Cat-cow, a deep lunge with a reach, and a seated figure-four stretch. Move slowly and breathe.';

  @override
  String get cueRecoveryShoulders =>
      'Shoulders and legs: Arm circles, a doorway chest stretch, hamstring and calf stretches. Hold each for 30 seconds.';

  @override
  String get cueRecoveryBreathing =>
      'Breathe: Lie on your back. Breathe in through your nose for 4 seconds, out slowly for 6. Let your body get heavy.';

  @override
  String get sessionFinishTitle => 'How hard was it?';

  @override
  String get sessionFinishEffortHint => '6 steady · 10 all out';

  @override
  String sessionFinishEffortLabel(int value) {
    return 'Effort $value of 10';
  }

  @override
  String get sessionFinishNoteLabel => 'Note (optional)';

  @override
  String get sessionFinishNotNow => 'Not now';

  @override
  String get sessionFinishSavedTitle => 'Session logged';

  @override
  String sessionFinishRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String sessionFinishWeekProgress(int completed, int target) {
    return '$completed of $target this week';
  }

  @override
  String get sessionFinishDone => 'Done';

  @override
  String get timerResetSemantics => 'Reset the timer';

  @override
  String get drillsFilterAll => 'All';

  @override
  String get drillsFilterSaved => 'Saved';

  @override
  String get drillsSearch => 'Search drills';

  @override
  String get drillsBrowse => 'Browse by path';

  @override
  String get drillsFilters => 'Filters';

  @override
  String get drillsExplorePaths => 'Explore technique paths';

  @override
  String get drillsNoSavedTitle => 'No saved drills yet';

  @override
  String get drillsNoSavedBody =>
      'Tap the bookmark on any drill to keep it here for your next session.';

  @override
  String get drillsNoMatchTitle => 'No drills match';

  @override
  String get drillsNoMatchBody => 'Try a different word or clear the filter.';

  @override
  String drillsPathCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count technique paths',
      one: '1 technique path',
    );
    return '$_temp0';
  }

  @override
  String drillsTechniqueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count techniques',
      one: '1 technique',
    );
    return '$_temp0';
  }

  @override
  String get drillsCurriculumMapped => 'Curriculum mapped';

  @override
  String drillsWrittenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count written drills',
      one: '1 written drill',
    );
    return '$_temp0';
  }

  @override
  String drillsWrittenInPath(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count written drills in this path.',
      one: '1 written drill in this path.',
    );
    return '$_temp0';
  }

  @override
  String get drillsClear => 'Clear';

  @override
  String get drillsClearSemantics => 'Clear selected technique path';

  @override
  String get drillsCurriculumNote =>
      'Coach-mapped curriculum. Written drills are coming.';

  @override
  String drillsMappedTitle(String path) {
    return '$path is mapped';
  }

  @override
  String get drillsMappedBody =>
      'The coach\'s curriculum is here. Written drills are being added to this path.';

  @override
  String get drillsPartner => 'Partner';

  @override
  String get drillsSolo => 'Solo';

  @override
  String get drillsPro => 'Pro';

  @override
  String get drillsSave => 'Save drill';

  @override
  String get drillsKeyPoints => 'Key points';

  @override
  String get drillsMistakes => 'Common mistakes';

  @override
  String get drillsHowTo => 'How to drill it';

  @override
  String get drillsWhereAreYou => 'Where are you with it?';

  @override
  String drillsLockedBody(int count) {
    return 'Pro unlocks all $count drills: key points, common mistakes and a round-by-round way to drill each one.';
  }

  @override
  String get drillsUnlock => 'Unlock the full library';

  @override
  String get reactionChange => 'Change';

  @override
  String get reactionChangeSemantics => 'Change the drill setup';

  @override
  String get reactionSetupSport => 'Sport';

  @override
  String get reactionSetupLevel => 'Level';

  @override
  String get reactionSetupPace => 'Pace';

  @override
  String get fuelStepHealth => 'Health check';

  @override
  String get manualFoodAddTitle => 'Add food';

  @override
  String get manualFoodEditTitle => 'Edit food';

  @override
  String get manualFoodNameLabel => 'Food or meal name';

  @override
  String get manualFoodCaloriesLabel => 'Calories';

  @override
  String get manualFoodAddMacros => 'Add protein, carbs and fat';

  @override
  String get manualFoodNameError => 'Enter a name.';

  @override
  String manualFoodCaloriesError(int max) {
    return 'Enter 0 to $max kcal.';
  }

  @override
  String manualFoodMacroError(int max) {
    return 'Enter 0 to $max g.';
  }

  @override
  String get commonRetry => 'Retry';

  @override
  String get fuelUnavailableTitle => 'Fuel unavailable';

  @override
  String get fuelUnavailableStale =>
      'Fuel data may be out of date. Retry to refresh it.';

  @override
  String get fuelUnavailableBody =>
      'Could not load Fuel data. Check your connection and retry.';

  @override
  String get fuelQuickStartTitle => 'Start with something simple';

  @override
  String get fuelQuickStartBody =>
      'Log a realistic meal now and your target becomes useful immediately.';

  @override
  String get fuelBrowseRecipes => 'Browse recipes';

  @override
  String fuelQuickMealAdded(String name) {
    return '$name added to today';
  }

  @override
  String get weightTrackerTitle => 'Weight tracker';

  @override
  String weightRangeError(int low, int high, String unit) {
    return 'Enter a weight from $low to $high $unit.';
  }

  @override
  String get weightSevenDayAvg => '7-day avg';

  @override
  String get weightGoalLabel => 'Goal';

  @override
  String get weightGoalGap => 'Goal gap';

  @override
  String get weightSetInFuel => 'Set in EdgeFuel';

  @override
  String get weightAtGoal => 'At goal';

  @override
  String weightToGoal(String value, String unit) {
    return 'To $value $unit';
  }

  @override
  String weightVsLast(String value, String unit) {
    return '$value $unit vs last weigh-in';
  }

  @override
  String get weightAddMore => 'Add more weigh-ins to see a trend';

  @override
  String weightChartGoal(String value) {
    return 'Goal $value';
  }

  @override
  String get reviewUnavailableTitle => 'Weekly review unavailable';

  @override
  String get reviewUnavailableBody =>
      'Could not load this week’s data. Check your connection and retry.';

  @override
  String get reviewTargetsDisclaimer =>
      'Targets are estimates, not medical advice.';

  @override
  String get reviewCannotAdjust =>
      'This target cannot be adjusted safely. Keep the current plan.';

  @override
  String get reviewSaveFailed => 'Could not save the review. Try again.';

  @override
  String get fuelWeekLoadError => 'Could not load this fuel week. Retry';
}
