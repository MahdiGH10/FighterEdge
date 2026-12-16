import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_icons.dart';

import '../../controllers/auth_controller.dart';
import '../../features/edge_fuel/data/edge_fuel_repository.dart';
import '../../features/edge_fuel/domain/calculators/nutrition_target_calculator.dart';
import '../../features/edge_fuel/domain/models/nutrition_enums.dart';
import '../../features/edge_fuel/domain/models/nutrition_profile.dart';
import '../../features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import '../../features/edge_fuel/domain/models/nutrition_target.dart';
import '../../features/edge_fuel/presentation/nutrition_copy.dart';
import '../../features/training_plan/presentation/plan_controller.dart';
import '../../models/app_user.dart';
import '../../observability/telemetry.dart';
import '../../privacy/data_consent.dart';
import '../../privacy/health_consent_screen.dart';
import '../../routing/app_navigation.dart';
import '../../routing/app_router.dart';
import '../../state/app_state.dart';
import '../../state/first_run_controller.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/premium_effects.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/skeleton.dart';
import '../auth/auth_widgets.dart';
import '../auth/login_screen.dart';
import '../auth/signup_screen.dart';
import '../paywall_screen.dart';

import 'onboarding_steps.dart';
import 'onboarding_draft_store.dart';
import 'onboarding_widgets.dart';
import 'plan_ready_view.dart';
import 'setup_progress.dart';
import 'welcome_pages.dart';

/// First-run setup: welcome pages, health-data consent, the questions, then
/// the plan reveal and the paywall.
///
/// It runs in two modes, told apart by whether an account exists:
///
/// * **Guest** (no account yet): everything runs on the phone. Consent is
///   recorded locally, the answers are kept in the guest draft, and the plan
///   is built in memory. Nothing health-related is sent anywhere. The reveal
///   ends in "Save my plan", which creates the account.
/// * **Signed in**: as it has always been. If a guest draft is waiting on the
///   phone (the account was just created from the reveal), it is moved into
///   the account first: consent, then the answers, then the guest draft is
///   deleted. An account that already finished setup is never touched.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _currentWeight = TextEditingController();
  final _targetWeight = TextEditingController();

  /// The value pages come first, once per visit to setup.
  bool _showWelcome = true;
  int _step = 0;
  String _campGoal = 'Build fight-camp structure';
  NutritionGoal _nutritionGoal = NutritionGoal.maintain;
  String _level = 'Beginner';
  int _days = 4;
  ActivityLevel _activity = ActivityLevel.moderate;
  EquationProfile _equationProfile = EquationProfile.neutral;
  NutritionSafetyFlags _safetyFlags = const NutritionSafetyFlags();
  NutritionScreeningStatus _screeningStatus =
      NutritionScreeningStatus.unanswered;
  String? _error;
  CompletedOnboardingPlan? _completedPlan;
  final _draftStore = const OnboardingDraftStore();
  String? _draftUserId;
  bool _draftAccountInitialized = false;
  int _draftGeneration = 0;
  bool _draftLoaded = false;

  /// Guest mode: the person agreed to health-data use on this phone. It
  /// becomes the account's consent record when the account is created.
  bool _guestConsent = false;

  /// A guest draft waits here until the new account's profile has been read,
  /// so an existing account is never mistaken for an empty one.
  Map<String, dynamic>? _pendingGuestDraft;

  /// The guest draft is being moved into the account.
  bool _adopting = false;

  /// The plan from the guest draft is now saved to the account.
  bool _planSaved = false;
  bool _submitting = false;
  bool _finishing = false;
  bool _trialOpening = false;
  Future<void> _draftWrites = Future.value();

  static const _campGoals = [
    'Build fight-camp structure',
    'Lose weight safely',
    'Gain muscle',
    'Improve technique',
    'Get competition ready',
  ];

  static const _levels = ['Beginner', 'Intermediate', 'Advanced', 'Fighter'];

  /// Goal, nutrition goal, body, health check, formula, activity, rhythm,
  /// review. The setup bar's total is built from the same number.
  static const _stepCount = SetupProgress.questionUnits;

  static const _bodyStep = 2;
  static const _healthStep = 3;

  @override
  void initState() {
    super.initState();
    for (final field in [_age, _height, _currentWeight, _targetWeight]) {
      field.addListener(_persistDraft);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<AuthController>(context).user;
    final userId = user?.id;
    if (_draftAccountInitialized && userId == _draftUserId) {
      final pending = _pendingGuestDraft;
      if (pending != null && user != null && user.entitlementConfirmed) {
        _pendingGuestDraft = null;
        _restoreAccountDraft(user.id, _draftGeneration, guest: pending);
      }
      return;
    }
    _draftAccountInitialized = true;
    _draftUserId = userId;
    _draftLoaded = false;
    _adopting = false;
    _pendingGuestDraft = null;
    _resetDraft();
    final generation = ++_draftGeneration;
    if (userId == null) {
      _restoreGuestDraft(generation);
    } else {
      _restoreAccountDraft(userId, generation);
    }
  }

  void _resetDraft() {
    _showWelcome = true;
    _step = 0;
    _campGoal = _campGoals.first;
    _nutritionGoal = NutritionGoal.maintain;
    _level = _levels.first;
    _days = 4;
    _activity = ActivityLevel.moderate;
    _equationProfile = EquationProfile.neutral;
    _safetyFlags = const NutritionSafetyFlags();
    _screeningStatus = NutritionScreeningStatus.unanswered;
    _completedPlan = null;
    _planSaved = false;
    _guestConsent = false;
    _error = null;
    _age.clear();
    _height.clear();
    _currentWeight.clear();
    _targetWeight.clear();
  }

  /// No account: pick up where the guest left off. A draft only exists once
  /// consent was given on this phone, so one without it is not resumed.
  Future<void> _restoreGuestDraft(int generation) async {
    final draft = await _draftStore.readGuest();
    if (!mounted || generation != _draftGeneration) return;
    final consented = OnboardingDraftStore.coversCurrentConsent(draft);
    setState(() {
      _guestConsent = consented;
      if (draft != null && consented) _applyDraft(draft);
      _draftLoaded = true;
    });
    _showGuestPlan();
  }

  /// The plan reveal reads the training week from [PlanController]. A guest
  /// has no account to load it from, so it is rebuilt in memory from the
  /// answers (the generator is deterministic).
  void _showGuestPlan() {
    final plan = _completedPlan;
    if (plan == null || !mounted) return;
    context.read<PlanController>().startFresh(
          weeklyTrainingDays: plan.days,
          goal: plan.campGoal,
          level: plan.level,
        );
  }

  Future<void> _restoreAccountDraft(
    String userId,
    int generation, {
    Map<String, dynamic>? guest,
  }) async {
    final guestDraft = guest ?? await _draftStore.readGuest();
    if (!mounted || generation != _draftGeneration) return;
    if (guestDraft != null) {
      final user = context.read<AuthController>().user;
      if (user == null || user.id != userId) return;
      if (!user.entitlementConfirmed) {
        // The profile has not been read yet: it may be an account that is
        // already set up. Wait for it (see didChangeDependencies).
        _pendingGuestDraft = guestDraft;
        return;
      }
      if (await _adoptGuestDraft(user, guestDraft, generation)) return;
      if (!mounted || generation != _draftGeneration) return;
    }
    final draft = await _draftStore.read(userId);
    if (!mounted || generation != _draftGeneration) return;
    setState(() {
      if (draft != null) _applyDraft(draft);
      _draftLoaded = true;
    });
  }

  /// Moves the guest's answers into the account that was just created or
  /// signed into: consent first (with the server's time), then the same
  /// writes the signed-in setup makes, then the guest draft is deleted.
  ///
  /// Returns false when the draft was not used: the account already finished
  /// setup, so it is left exactly as it is, or the draft's consent no longer
  /// covers the wording shown today. The guest draft is deleted either way.
  Future<bool> _adoptGuestDraft(
    AppUser user,
    Map<String, dynamic> guest,
    int generation,
  ) async {
    if (user.onboardingComplete ||
        !OnboardingDraftStore.coversCurrentConsent(guest)) {
      await _draftStore.clearGuest();
      return false;
    }
    final auth = context.read<AuthController>();
    setState(() {
      _applyDraft(guest);
      _draftLoaded = true;
      _adopting = true;
    });
    final wasReady = _completedPlan != null;
    final detailed = _completedPlan?.target != null;
    // The plan is made again below, against the account.
    _completedPlan = null;
    try {
      if (!user.hasHealthDataConsent) {
        await auth.setDataConsent(DataConsentPurpose.healthData, granted: true);
      }
      if (!mounted || generation != _draftGeneration) return true;
      await _persistDraft();
      // The account's own copy is on the phone; only now is the guest draft
      // redundant.
      await _draftStore.clearGuest();
      if (wasReady) {
        await _submit(createNutritionTarget: detailed);
        if (mounted && _completedPlan != null) _planSaved = true;
      }
    } catch (_) {
      // The draft stays on the phone; the consent screen or the review step
      // asks again.
    } finally {
      if (mounted && generation == _draftGeneration) {
        setState(() => _adopting = false);
      }
    }
    return true;
  }

  T _savedEnum<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.firstWhere((value) => value.name == name, orElse: () => fallback);

  void _applyDraft(Map<String, dynamic> draft) {
    _showWelcome = draft['showWelcome'] == true;
    _step = ((draft['step'] as num?)?.toInt() ?? 0).clamp(0, _stepCount - 1);
    _campGoal = _campGoals.contains(draft['campGoal'])
        ? draft['campGoal'] as String
        : _campGoals.first;
    _nutritionGoal = _savedEnum(
        NutritionGoal.values, draft['nutritionGoal'], NutritionGoal.maintain);
    _level = _levels.contains(draft['level'])
        ? draft['level'] as String
        : _levels.first;
    _days = ((draft['days'] as num?)?.toInt() ?? 4).clamp(1, 7);
    _activity = _savedEnum(
        ActivityLevel.values, draft['activity'], ActivityLevel.moderate);
    _equationProfile = _savedEnum(EquationProfile.values,
        draft['equationProfile'], EquationProfile.neutral);
    _screeningStatus = _savedEnum(NutritionScreeningStatus.values,
        draft['screeningStatus'], NutritionScreeningStatus.unanswered);
    if (draft['safetyFlags'] is Map) {
      _safetyFlags = NutritionSafetyFlags.fromJson(
          Map<String, dynamic>.from(draft['safetyFlags'] as Map));
    }
    _age.text = draft['age'] as String? ?? '';
    _height.text = draft['height'] as String? ?? '';
    _currentWeight.text = draft['currentWeight'] as String? ?? '';
    _targetWeight.text = draft['targetWeight'] as String? ?? '';
    if (draft['ready'] == true) {
      final target = draft['target'];
      _completedPlan = CompletedOnboardingPlan(
        target: target is Map
            ? NutritionTarget.fromJson(Map<String, dynamic>.from(target))
            : null,
        nutritionGoal: _nutritionGoal,
        campGoal: _campGoal,
        level: _level,
        days: _days,
      );
    }
  }

  Future<void> _persistDraft() {
    final userId = _draftUserId;
    // Nothing about the body is stored before explicit consent: for an
    // account that is its own record, for a guest the local one.
    final consented = userId == null
        ? _guestConsent
        : context.read<AuthController>().user?.hasHealthDataConsent == true;
    if (!_draftLoaded || !consented) return _draftWrites;
    final draft = <String, dynamic>{
      if (userId == null) 'consent': OnboardingDraftStore.guestConsentRecord(),
      'showWelcome': _showWelcome,
      'step': _step,
      'campGoal': _campGoal,
      'nutritionGoal': _nutritionGoal.name,
      'level': _level,
      'days': _days,
      'activity': _activity.name,
      'equationProfile': _equationProfile.name,
      'screeningStatus': _screeningStatus.name,
      'safetyFlags': _safetyFlags.toJson(),
      'age': _age.text,
      'height': _height.text,
      'currentWeight': _currentWeight.text,
      'targetWeight': _targetWeight.text,
      'ready': _completedPlan != null,
      'target': _completedPlan?.target?.toJson(),
    };
    _draftWrites = _draftWrites.then((_) => userId == null
        ? _draftStore.writeGuest(draft)
        : _draftStore.write(userId, draft));
    return _draftWrites;
  }

  @override
  void dispose() {
    _draftGeneration++;
    _age.dispose();
    _height.dispose();
    _currentWeight.dispose();
    _targetWeight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final guest = _draftUserId == null;
    if (!_draftLoaded || _adopting) {
      // A question step in outline, not a bare spinner: the page does not
      // jump when the saved draft lands.
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: AppBackground(
          child: SafeArea(child: SetupStepSkeleton(pinnedAction: true)),
        ),
      );
    }
    if (_showWelcome) {
      return WelcomePages(
        onDone: () {
          setState(() => _showWelcome = false);
          _persistDraft();
          _trackStepViewed();
        },
      );
    }
    // Every step after this one asks about the body, so nothing is collected
    // before explicit consent (Art. 9 GDPR).
    if (guest ? !_guestConsent : !(auth.user?.hasHealthDataConsent ?? false)) {
      return guest
          ? HealthConsentScreen(
              onGuestAgree: _agreeAsGuest,
              onGuestDecline: _leaveSetup,
            )
          : const HealthConsentScreen();
    }
    final completedPlan = _completedPlan;
    if (completedPlan != null) {
      return PlanReadyView(
        plan: completedPlan,
        isBusy: auth.isBusy || _submitting || _finishing || _trialOpening,
        onContinueReadOnly:
            guest || auth.billingAvailable ? null : _finishOnboarding,
        trialDays: TrialGate.offeredDays(auth.billingProducts),
        onStartTrial: _startTrial,
        saved: _planSaved,
        onSavePlan: guest ? _savePlan : null,
        onSignIn: guest ? _signIn : null,
      );
    }
    final step = OnboardingStepContent.fromIndex(
      l: L.of(context),
      index: _step,
      campGoal: _campGoal,
      nutritionGoal: _nutritionGoal,
      level: _level,
      days: _days,
      activity: _activity,
      equationProfile: _equationProfile,
      age: _age,
      height: _height,
      currentWeight: _currentWeight,
      targetWeight: _targetWeight,
      safetyFlags: _safetyFlags,
      screeningStatus: _screeningStatus,
      bodyError: _step == _bodyStep ? _error : null,
      healthError: _step == _healthStep ? _error : null,
      campGoals: _campGoals,
      levels: _levels,
      onCampGoal: (value) => _change(() {
        _campGoal = value;
        _syncNutritionGoalFromCampGoal(value);
      }),
      onNutritionGoal: (value) => _change(() {
        _nutritionGoal = value;
        _error = null;
      }),
      onLevel: (value) => _change(() => _level = value),
      onDays: (value) => _change(() => _days = value),
      onActivity: (value) => _change(() => _activity = value),
      onEquationProfile: (value) => _change(() => _equationProfile = value),
      onSafetyFlags: (flags) => _change(() {
        _safetyFlags = flags;
        _screeningStatus = NutritionScreeningStatus.unanswered;
      }),
      onScreeningReviewed: (reviewed) => _change(() {
        _screeningStatus = !reviewed
            ? NutritionScreeningStatus.unanswered
            : _safetyFlags.any
                ? NutritionScreeningStatus.needsReview
                : NutritionScreeningStatus.completed;
        _error = null;
      }),
    );
    final isLastStep = _step == _stepCount - 1;

    final busy = auth.isBusy || _submitting;
    final l = L.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      // Back and Continue stay where the thumb is; the question scrolls above.
      bottomNavigationBar: AuthActionBar(
        child: Row(
          children: [
            if (_step > 0) ...[
              GhostButton(
                l.onboardingBack,
                icon: AppIcons.caretLeft,
                onPressed: busy ? null : _back,
              ),
              const SizedBox(width: Insets.md),
            ],
            Expanded(
              child: PrimaryButton(
                busy
                    ? l.setupCreatingPlan
                    : isLastStep
                        ? l.setupStartPlan
                        : l.setupContinue,
                icon: isLastStep ? AppIconsFill.flag : AppIcons.arrowRight,
                expand: true,
                onPressed: busy ? null : _continue,
              ),
            ),
          ],
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              Insets.lg,
              Insets.lg,
              Insets.lg,
              Insets.xl,
            ),
            children: [
              SetupProgressHeader.question(index: _step),
              const SizedBox(height: Insets.xxl),
              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : MotionTokens.standard,
                switchInCurve: MotionTokens.settle,
                switchOutCurve: MotionTokens.snap,
                child: QuestionStep(
                  key: ValueKey(_step),
                  title: step.title,
                  subtitle: step.subtitle,
                  child: step.child,
                ),
              ),
              const SizedBox(height: Insets.xl),
              if (_error != null &&
                  _step != _bodyStep &&
                  _step != _healthStep) ...[
                Text(
                  _error!,
                  style: AppType.subhead(
                    weight: FontWeight.w700,
                    color: AppColors.negative,
                  ),
                ),
                const SizedBox(height: Insets.md),
              ],
              PlanPreviewCard(
                campGoal: _campGoal,
                nutritionGoal: _nutritionGoal,
                level: _level,
                days: _days,
              ),
              const SizedBox(height: Insets.md),
              // A quiet way out for anyone who wants the plan without the
              // detailed nutrition target; the buttons below stay the one
              // loud thing on the screen.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: busy ? null : _skipDetailedNutrition,
                  style: TextButton.styleFrom(
                    foregroundColor: AppAccessibility.textMuted(context),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, AppAccessibility.minTouchTarget),
                  ),
                  child: Text(
                    l.setupSkipTarget,
                    style: AppType.subhead(
                      weight: FontWeight.w700,
                      color: AppAccessibility.textMuted(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Guest mode: consent is recorded on the phone only. It is written to the
  /// account, with the server's time, once the account exists.
  void _agreeAsGuest() {
    setState(() => _guestConsent = true);
    _persistDraft();
  }

  /// Guest mode: leaves setup without agreeing. Nothing was stored.
  void _leaveSetup() => Navigator.of(context).maybePop();

  /// Guest mode: "Save my plan" creates the account the plan is kept in.
  void _savePlan() {
    AppNavigation.push<void>(
      context,
      AppRoutes.signup,
      extra: const SignupRouteArgs(savingPlan: true),
      fallbackBuilder: (_) => const SignupScreen(savingPlan: true),
    );
  }

  /// Guest mode: signing in to an account that exists. If that account has
  /// not finished setup it takes the answers given here.
  void _signIn() {
    AppNavigation.push<void>(
      context,
      AppRoutes.login,
      fallbackBuilder: (_) => const LoginScreen(),
    );
  }

  void _continue() {
    if (!_validateCurrentStep()) return;
    if (_step < _stepCount - 1) {
      setState(() {
        _step += 1;
        _error = null;
      });
      _persistDraft();
      _trackStepViewed();
      return;
    }
    _submit(createNutritionTarget: true);
  }

  void _back() {
    if (_step == 0) return;
    setState(() {
      _step -= 1;
      _error = null;
    });
    _persistDraft();
    _trackStepViewed();
  }

  Telemetry get _telemetry => Telemetry.fromContext(context);

  /// Question steps are reported 1-based (the first question is step 1),
  /// independent of where the setup bar counts them.
  void _trackStepViewed() => _telemetry.track(
        TelemetryEvent.onboardingStepViewed,
        parameters: {'step': _step + 1},
      );

  /// Takes the [Telemetry] captured before `completeOnboarding`: completing
  /// replaces this screen with the app, so its context is gone by then.
  static void _trackCompleted(
    Telemetry telemetry, {
    required String goal,
    required int days,
    required bool detailed,
  }) =>
      telemetry.track(
        TelemetryEvent.onboardingCompleted,
        parameters: {
          'goal': _goalCode(goal),
          'days_per_week': days,
          'detailed': detailed ? 1 : 0,
        },
      );

  /// A fixed short code per camp goal, so analytics never carries the label
  /// text (and would not break if the label is reworded or translated).
  static String _goalCode(String goal) => switch (goal) {
        'Build fight-camp structure' => 'camp_structure',
        'Lose weight safely' => 'lose_weight',
        'Gain muscle' => 'gain_muscle',
        'Improve technique' => 'technique',
        'Get competition ready' => 'competition',
        _ => 'other',
      };

  void _change(VoidCallback update) {
    setState(update);
    _persistDraft();
  }

  void _syncNutritionGoalFromCampGoal(String value) {
    if (value == 'Lose weight safely') {
      _nutritionGoal = NutritionGoal.loseFat;
    } else if (value == 'Gain muscle') {
      _nutritionGoal = NutritionGoal.gainMuscle;
    }
    _error = null;
  }

  Future<void> _skipDetailedNutrition() async {
    await _submit(createNutritionTarget: false);
  }

  Future<void> _submit({required bool createNutritionTarget}) async {
    if (_submitting || _completedPlan != null) return;
    if (createNutritionTarget && !_validateAll()) return;

    setState(() {
      _error = null;
      _submitting = true;
    });
    final auth = context.read<AuthController>();
    final state = context.read<AppState>();
    final plan = context.read<PlanController>();
    final telemetry = _telemetry;
    final userId = auth.user?.id;
    final currentWeight = createNutritionTarget
        ? _parseDouble(_currentWeight.text)
        : _optionalStartingWeight();

    try {
      NutritionTarget? nutritionTarget;
      if (createNutritionTarget) {
        nutritionTarget = await _saveInitialEdgeFuelPlan(userId);
        if (nutritionTarget == null) return;
      } else if (userId != null) {
        // Skipping detailed targets still records the screening outcome. A
        // previous target cannot become eligible through unanswered flags.
        await context.read<EdgeFuelRepository>().saveProfileDraft(
              userId,
              NutritionSetupDraft(
                safetyFlags: _safetyFlags,
                screeningStatus: _screeningStatus,
              ),
            );
      }

      // A guest has no account to write to yet: the first weigh-in and the
      // empty meal day are written once the account exists. The plan itself
      // is only the training week, built in memory.
      if (userId != null) {
        await state.startFreshCamp(startingWeightKg: currentWeight);
      }
      plan.startFresh(
        weeklyTrainingDays: _days,
        goal: _campGoal,
        level: _level,
      );

      if (createNutritionTarget) {
        if (!mounted) return;
        setState(() {
          _completedPlan = CompletedOnboardingPlan(
            target: nutritionTarget,
            nutritionGoal: _nutritionGoal,
            campGoal: _campGoal,
            level: _level,
            days: _days,
          );
        });
        await _persistDraft();
        telemetry.track(TelemetryEvent.planRevealed);
        return;
      }

      if (!mounted) return;
      setState(() {
        _completedPlan = CompletedOnboardingPlan(
          target: null,
          nutritionGoal: _nutritionGoal,
          campGoal: _campGoal,
          level: _level,
          days: _days,
        );
      });
      await _persistDraft();
      telemetry.track(TelemetryEvent.planRevealed);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = L.of(context).setupSaveError);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Works out the confirmed target and, for an account, saves it. A guest
  /// ([userId] null) gets the target for the reveal and nothing is stored.
  Future<NutritionTarget?> _saveInitialEdgeFuelPlan(String? userId) async {
    final l = L.of(context);
    final profileDraft = _buildConfirmedNutritionDraft();
    final profile = profileDraft.toProfile();
    if (profile == null) {
      setState(() => _error = L.of(context).setupBodyMissing);
      return null;
    }

    final target = NutritionTargetCalculator.calculate(
      profile,
      now: DateTime.now(),
    );
    if (!target.isSuccess) {
      if (userId != null) {
        await context.read<EdgeFuelRepository>().saveProfileDraft(
              userId,
              profileDraft.copyWith(confirmed: false),
            );
      }
      final reason = target.reasons.isEmpty
          ? l.setupReviewNeeded
          : NutritionCopy.reasonL(l, target.reasons.first);
      setState(() => _error = reason);
      return null;
    }

    if (userId != null) {
      final repo = context.read<EdgeFuelRepository>();
      await repo.saveConfirmedPlan(userId, profileDraft, target);
    }
    return target;
  }

  /// The entry gate. A purchase the store accepted carries straight on into
  /// the app; backing out leaves the plan reveal as it was.
  Future<void> _startTrial() async {
    if (_trialOpening || _finishing) return;
    setState(() => _trialOpening = true);
    try {
      await _draftWrites;
      if (!mounted) return;
      final started = await TrialGate.open(context);
      if (started && mounted) await _finishOnboarding(trialStarted: true);
    } finally {
      if (mounted) setState(() => _trialOpening = false);
    }
  }

  /// [trialStarted]: the athlete got here through the store trial, so Home
  /// opens with the one-time "Day 1" welcome.
  Future<void> _finishOnboarding({bool trialStarted = false}) async {
    if (_finishing) return;
    final plan = _completedPlan;
    if (plan == null) return;

    setState(() => _finishing = true);

    final auth = context.read<AuthController>();
    final userId = auth.user?.id;
    final firstRun = context.read<FirstRunController>();
    final telemetry = _telemetry;
    final currentWeight = _parseDouble(_currentWeight.text);

    try {
      // Before completing: completing swaps this screen for the app, and the
      // first-week layer must already be on when the dashboard first builds.
      await firstRun.begin(dayOne: trialStarted);
      await auth.completeOnboarding(
        goal: plan.campGoal,
        experienceLevel: plan.level,
        weeklyTrainingDays: plan.days,
        startingWeightKg: currentWeight,
      );
      await _draftWrites;
      if (userId != null) await _draftStore.clear(userId);
      _trackCompleted(
        telemetry,
        goal: plan.campGoal,
        days: plan.days,
        detailed: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = L.of(context).setupOpenError);
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  NutritionSetupDraft _buildConfirmedNutritionDraft() {
    final currentWeight = _parseDouble(_currentWeight.text)!;
    final explicitTarget = _parseDouble(_targetWeight.text);
    final targetWeight = _nutritionGoal == NutritionGoal.maintain
        ? null
        : explicitTarget ?? _defaultTargetWeight(currentWeight);
    final goalPace = switch (_nutritionGoal) {
      NutritionGoal.loseFat => GoalPace.standard,
      NutritionGoal.gainMuscle => GoalPace.gainStandard,
      NutritionGoal.maintain => null,
    };

    return NutritionSetupDraft(
      // Index of the review step in Fuel setup. Fuel setup splits body and
      // health into two steps (7 steps), which puts review at index 6.
      currentStep: 6,
      confirmed: true,
      goal: _nutritionGoal,
      ageYears: int.parse(_age.text.trim()),
      heightCm: _parseDouble(_height.text)!,
      currentWeightKg: currentWeight,
      targetWeightKg: targetWeight,
      equationProfile: _equationProfile,
      normalActivityLevel: _activity,
      weeklyTrainingDays: _days,
      goalPace: goalPace,
      mealsPerDay: 3,
      safetyFlags: _safetyFlags,
      screeningStatus: _screeningStatus,
    );
  }

  bool _validateCurrentStep() {
    final error = switch (_step) {
      _bodyStep => _bodyError(),
      _healthStep => _healthError(),
      _ => null,
    };
    if (error == null) return true;
    setState(() => _error = error);
    return false;
  }

  bool _validateAll() {
    // The earliest step with a problem is the one to show.
    final (step, error) = switch ((_bodyError(), _healthError())) {
      (final body?, _) => (_bodyStep, body),
      (_, final health?) => (_healthStep, health),
      _ => (null, null),
    };
    if (step == null) return true;
    setState(() {
      _step = step;
      _error = error;
    });
    _trackStepViewed();
    return false;
  }

  String? _healthError() {
    if (_screeningStatus == NutritionScreeningStatus.unanswered) {
      return L.of(context).setupScreeningError;
    }
    return null;
  }

  String? _bodyError() {
    final l = L.of(context);
    final age = int.tryParse(_age.text.trim());
    final height = _parseDouble(_height.text);
    final currentWeight = _parseDouble(_currentWeight.text);
    final targetWeight = _parseDouble(_targetWeight.text);

    if (age == null || age < 18 || age > 90) {
      return l.setupAgeError;
    }
    if (height == null || height < 120 || height > 230) {
      return l.setupHeightError;
    }
    if (currentWeight == null || currentWeight < 35 || currentWeight > 220) {
      return l.setupWeightError;
    }
    if (_targetWeight.text.trim().isEmpty) return null;
    if (targetWeight == null || targetWeight < 35 || targetWeight > 220) {
      return l.setupTargetError;
    }
    if (_nutritionGoal == NutritionGoal.loseFat &&
        targetWeight >= currentWeight) {
      return l.setupLossTargetError;
    }
    if (_nutritionGoal == NutritionGoal.gainMuscle &&
        targetWeight <= currentWeight) {
      return l.setupGainTargetError;
    }
    return null;
  }

  double? _parseDouble(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  double? _optionalStartingWeight() {
    final weight = _parseDouble(_currentWeight.text);
    if (weight == null || weight < 35 || weight > 220) return null;
    return weight;
  }

  double _defaultTargetWeight(double currentWeight) {
    final multiplier = _nutritionGoal == NutritionGoal.loseFat ? 0.95 : 1.05;
    return double.parse((currentWeight * multiplier).toStringAsFixed(1));
  }
}
