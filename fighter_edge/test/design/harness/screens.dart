import 'dart:async';
import 'dart:math';

import 'package:fighter_edge/controllers/auth_controller.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/policies/nutrition_display_mode.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/recipe_library_screen.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/widgets/recipe_card.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_path_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_setup_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_week_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/widgets/fight_countdown_card.dart'
    show openFightSetup;
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/weekly_review/presentation/weekly_review_screen.dart';
import 'package:fighter_edge/main.dart' show FighterEdgeBootstrap;
import 'package:fighter_edge/notifications/domain/notification_channel.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/privacy/health_consent_screen.dart';
import 'package:fighter_edge/screens/auth/auth_gate.dart';
import 'package:fighter_edge/screens/auth/forgot_password_screen.dart';
import 'package:fighter_edge/screens/auth/login_screen.dart';
import 'package:fighter_edge/screens/auth/magic_link_screen.dart';
import 'package:fighter_edge/screens/auth/signup_screen.dart';
import 'package:fighter_edge/screens/auth/verify_email_screen.dart';
import 'package:fighter_edge/screens/first_run/first_win_sheet.dart';
import 'package:fighter_edge/screens/home_shell.dart';
import 'package:fighter_edge/screens/legal_screen.dart';
import 'package:fighter_edge/screens/notifications/auto_pause_sheet.dart';
import 'package:fighter_edge/screens/notifications/notification_primer_sheet.dart';
import 'package:fighter_edge/screens/notifications/notification_settings_screen.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_draft_store.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_screen.dart';
import 'package:fighter_edge/screens/paywall_screen.dart';
import 'package:fighter_edge/screens/reaction_drill_screen.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/screens/settings_screen.dart';
import 'package:fighter_edge/screens/weight_tracker_screen.dart';
import 'package:fighter_edge/state/sync_tracker.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:fighter_edge/training/reaction/reaction_drill.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';
import 'package:fighter_edge/widgets/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/published_recipes.dart';
import '../../helpers/test_harness.dart' show FakeReminderGateway;
import 'driver.dart';
import 'fakes.dart';
import 'world.dart';

/// How much a screen matters to someone who trains.
enum Use {
  /// During a session: sweaty hands, phone two metres away.
  midWorkout,

  /// Most days.
  daily,

  /// The first ten minutes with the app.
  firstRun,

  /// Now and then.
  sometimes,
}

/// One screen in one state.
class ScreenEntry {
  const ScreenEntry(
    this.id,
    this.title, {
    required this.screen,
    required this.source,
    required this.use,
    required this.from,
    required this.open,
  });

  /// `<screen>_<state>`, also the PNG's name.
  final String id;

  /// What the picture shows, in words.
  final String title;

  /// The screen the state belongs to.
  final String screen;

  /// Where it is built, from `lib/`.
  final String source;
  final Use use;

  /// How a person gets there.
  final String from;

  /// Mounts the app and walks to the state.
  final Future<void> Function(Driver d) open;

  String get state => title.contains(': ')
      ? title.substring(title.indexOf(': ') + 2)
      : 'normal';
}

typedef _Open = Future<void> Function(Driver d);

List<ScreenEntry> _screen(
  String screen,
  String source,
  Use use,
  String from,
  Map<String, (String, _Open)> states,
) =>
    [
      for (final MapEntry(:key, value: (title, open)) in states.entries)
        ScreenEntry(
          key,
          title.isEmpty ? screen : '$screen: $title',
          screen: screen,
          source: source,
          use: use,
          from: from,
          open: open,
        ),
    ];

// --- Steps shared by the walks ---------------------------------------------

enum _Tab { home, train, fuel, profile }

Future<void> _tab(Driver d, _Tab tab) => d.tap(find.descendant(
      of: find.byType(AppBottomNav),
      matching: d.label(switch (tab) {
        _Tab.home => d.l.navHome,
        _Tab.train => d.l.navTrain,
        _Tab.fuel => d.l.navFuel,
        _Tab.profile => d.l.navProfile,
      }),
    ));

/// The signed-in app on [tab].
Future<World> _shell(
  Driver d, {
  _Tab tab = _Tab.home,
  World? world,
  Scenario scenario = Scenario.trainingDay,
  ConsentController? consent,
}) async {
  final w = world ?? await World.build(scenario: scenario, lang: d.config.lang);
  await d.openWorld(w, const HomeShell(), consent: consent);
  if (tab != _Tab.home) await _tab(d, tab);
  return w;
}

_Open _home(Scenario scenario, {bool longText = false, bool trial = true}) =>
    (d) async => _shell(
          d,
          world: await World.build(
            scenario: scenario,
            longText: longText,
            trial: trial,
            foodToday: scenario != Scenario.firstWeek,
            lang: d.config.lang,
          ),
        );

_Open _homeWithFight(int days, double limit) => (d) async {
      final w = await World.build(lang: d.config.lang);
      await w.addFight(daysToWeighIn: days, limit: limit);
      await _shell(d, world: w);
    };

/// Train with a section of its segmented control open.
Future<void> _train(
  Driver d,
  String section, {
  bool trial = true,
  Scenario scenario = Scenario.trainingDay,
}) async {
  await _shell(
    d,
    tab: _Tab.train,
    world: await World.build(
        scenario: scenario, trial: trial, lang: d.config.lang),
  );
  if (section != d.l.trainTabWeek) await d.tap(d.label(section));
}

/// A screen on its own for a signed-in athlete.
Future<World> _alone(
  Driver d,
  Widget Function(World w) screen, {
  World? world,
  bool settle = true,
}) async {
  final w = world ?? await World.build(lang: d.config.lang);
  await d.openWorld(w, screen(w), settle: settle);
  return w;
}

Future<void> _player(
  Driver d, {
  bool guided = true,
  PlannedSession? session,
  bool trial = true,
}) async {
  await _alone(
    d,
    (w) => SessionPlayerScreen(
        session:
            session ?? (guided ? guidedSession : w.plan.todaySession!.session)),
    world: await World.build(trial: trial, lang: d.config.lang),
    settle: false,
  );
  await d.wait(const Duration(milliseconds: 600));
}

/// The player [seconds] into a session, paused there if [paused].
_Open _playing(
  int seconds, {
  PlannedSession? session,
  bool guided = true,
  bool trial = true,
  bool paused = false,
}) =>
    (d) async {
      await _player(d, guided: guided, session: session, trial: trial);
      if (seconds > 0) await d.wait(Duration(seconds: seconds));
      if (paused) await d.tap(d.label(d.l.sessionPlayerPause));
    };

Future<void> _finishSheet(Driver d) async {
  await _player(d);
  await d.wait(const Duration(seconds: 480));
  await d.tap(d.label(d.l.sessionPlayerFinish));
}

Future<void> _pickEffort(Driver d, int effort) => d.tap(find.descendant(
      of: d.key('session-finish-effort'),
      matching: find.text('$effort'),
    ));

Future<void> _roundTimer(Driver d, [Duration into = Duration.zero]) async {
  await _alone(d, (_) => const RoundTimerScreen());
  if (into == Duration.zero) return;
  await d.tap(d.key('timer-toggle'));
  await d.wait(into);
}

Future<void> _reaction(Driver d, [Duration into = Duration.zero]) async {
  await _alone(
    d,
    (_) => ReactionDrillScreen(
      spec: ReactionDrillSpec.of(
          ReactionDiscipline.striking, ReactionLevel.beginner),
      randomFactory: () => Random(3),
    ),
    settle: false,
  );
  if (into == Duration.zero) {
    await d.wait(const Duration(milliseconds: 600));
    return;
  }
  // The countdown first: the round's own timers start when it ends.
  await d.wait(const Duration(seconds: 3));
  await d.wait(into);
}

Future<void> _addFood(
  Driver d, {
  Future<http.Response> Function(http.Request)? online,
  BarcodeScanner scanner = const FakeScanner(ScanCancelled()),
  String? search,
  bool remembered = true,
}) async {
  final foods = onlineFoods(online ?? (_) async => jsonResponse({'hits': []}));
  await foods.loadAll();
  final w = await World.build(foodToday: remembered, lang: d.config.lang);
  await d.openWorld(w, const HomeShell(), foods: foods, scanner: scanner);
  await _tab(d, _Tab.fuel);
  await d.tap(d.key('fuel-log-food'));
  if (search != null) {
    await d.type(find.byType(TextField), search);
    await d.wait(const Duration(milliseconds: 700));
    await d.settle();
  }
}

Future<void> _scan(
  Driver d,
  ScanOutcome outcome, {
  Future<http.Response> Function(http.Request)? online,
}) async {
  await _addFood(d, scanner: FakeScanner(outcome), online: online);
  await d.tap(d.key('food-scan'));
}

Future<http.Response> _barHits(http.Request _) async => jsonResponse({
      'hits': [
        packagedFood('4008400402222', 'Banana protein bar',
            kcal: 380, serving: 30),
        packagedFood('4008400402223', 'Banana chips',
            kcal: 519, brand: 'xx:northwind'),
        packagedFood(
            '4008400402224',
            'Organic whole grain oat drink with banana, vanilla and added '
                'calcium',
            kcal: 250,
            brand: 'xx:northwind-naturkost-manufaktur'),
      ],
    });

Future<void> _manualFood(Driver d) async {
  await _addFood(d);
  await d.tap(d.label(d.l.addFoodManual));
}

Future<void> _fuelStep(Driver d, int step,
    {NutritionGoal? goal = NutritionGoal.loseFat}) async {
  final w = await World.build(fuelSetup: false, lang: d.config.lang);
  await w.fuel.saveProfileDraft(
    w.uid,
    NutritionSetupDraft(
      currentStep: step,
      goal: goal,
      ageYears: step > 1 ? 28 : null,
      heightCm: step > 1 ? 178 : null,
      currentWeightKg: step > 1 ? 77.2 : null,
      targetWeightKg: step > 1 && goal == NutritionGoal.loseFat ? 74 : null,
      equationProfile: step > 1 ? EquationProfile.higherOffset : null,
      screeningStatus: step > 2
          ? NutritionScreeningStatus.completed
          : NutritionScreeningStatus.unanswered,
      normalActivityLevel: step > 3 ? ActivityLevel.moderate : null,
      weeklyTrainingDays: step > 4 ? 4 : null,
      goalPace: step > 4 && goal == NutritionGoal.loseFat
          ? GoalPace.values.first
          : null,
    ),
  );
  await _alone(d, (_) => const EdgeFuelSetupScreen(), world: w);
}

/// Setup as a guest (before any account), at question [step].
Future<void> _guestSetup(Driver d, {int? step, bool filled = true}) async {
  final repo = await fakeAccount(signedIn: false);
  if (step != null) {
    await const OnboardingDraftStore().writeGuest({
      ...guestDraft(step: step, filled: filled),
      'consent': OnboardingDraftStore.guestConsentRecord(),
    });
  }
  await d.open(const OnboardingScreen(), repo: repo, store: fakeStore());
}

Future<void> _welcome(Driver d, int page) async {
  await _guestSetup(d);
  for (var i = 1; i < page; i++) {
    await d.tap(d.label(d.l.setupContinue));
  }
}

Future<void> _weight(Driver d, {World? world}) =>
    _alone(d, (_) => const WeightTrackerScreen(), world: world);

Future<void> _fight(
  Driver d,
  Widget screen, {
  required int days,
  required double limit,
  bool weights = true,
}) async {
  final w = await World.build(weights: weights, lang: d.config.lang);
  await w.addFight(daysToWeighIn: days, limit: limit);
  await _alone(d, (_) => screen, world: w);
}

Future<void> _recipes(Driver d, {bool trial = true}) async {
  final recipes = publishedRecipeCatalog();
  await d.openWorld(
    await World.build(trial: trial, lang: d.config.lang),
    const RecipeLibraryScreen(),
    recipes: recipes,
  );
}

Future<void> _settings(Driver d, {World? world}) =>
    _alone(d, (_) => const SettingsScreen(), world: world);

Future<void> _paywall(
  Driver d, {
  bool trial = true,
  bool paid = false,
  PaywallTrigger trigger = PaywallTrigger.planReady,
  bool hanging = false,
}) async {
  final w = await World.build(
    trial: paid,
    store: hanging ? HangingStore() : fakeStore(trial: trial),
    lang: d.config.lang,
  );
  await _alone(d, (_) => PaywallScreen(trigger: trigger),
      world: w, settle: !hanging);
  if (hanging) await d.wait(const Duration(milliseconds: 600));
}

Future<void> _reviewScreen(Driver d, {World? world}) async => _alone(
      d,
      (_) => WeeklyReviewScreen(weekStart: DateTime.utc(2026, 12, 7)),
      world: world ??
          await World.build(scenario: Scenario.reviewWeek, lang: d.config.lang),
    );

Future<void> _nutritionMode(Driver d, NutritionDisplayMode mode) async {
  await d.read<NutritionModeController>().setMode(mode);
  await d.settle();
}

/// Opens a sheet over Home the way the app does, without its trigger.
Future<void> _overHome(Driver d, Future<void> Function(BuildContext) show,
    {Scenario scenario = Scenario.trainingDay}) async {
  await _shell(d, scenario: scenario);
  unawaited(show(d.context));
  await d.settle();
}

// --- The catalogue ----------------------------------------------------------

/// Every screen in every state it has, most important first.
final List<ScreenEntry> screens = [
  // ---------------------------------------------------------- mid-workout
  ..._screen(
    'Session player',
    'screens/session_player_screen.dart',
    Use.midWorkout,
    'Train > Week > Start session',
    {
      'session_player_running': ('drill round running', _player),
      'session_player_warmup': (
        'first block of a planned session',
        (d) => _player(d, guided: false),
      ),
      'session_player_last10': (
        'last 10 seconds of a round',
        (d) async {
          await _player(d);
          await d.wait(const Duration(seconds: 171));
        },
      ),
      'session_player_rest': (
        'resting, corner cue',
        (d) async {
          await _player(d);
          await d.wait(const Duration(seconds: 190));
        },
      ),
      'session_player_paused': (
        'paused',
        (d) async {
          await _player(d);
          await d.wait(const Duration(seconds: 60));
          await d.tap(d.label(d.l.sessionPlayerPause));
        },
      ),
      'session_player_done': (
        'all blocks done',
        (d) async {
          await _player(d);
          await d.wait(const Duration(seconds: 700));
        },
      ),
      'session_player_conditioning': (
        'conditioning round',
        _playing(45, session: playedSession(const [conditioningRounds])),
      ),
      'session_player_strength': (
        'strength circuit',
        _playing(12, session: playedSession(const [strengthCircuit])),
      ),
      'session_player_strength_rest': (
        'resting in a circuit, no corner',
        _playing(45, session: playedSession(const [strengthCircuit])),
      ),
      'session_player_long': (
        'drill with a long name',
        _playing(20, session: playedSession(const [grapplingRounds])),
      ),
      'session_player_long_last10': (
        'last 10 seconds, long name',
        _playing(171, session: playedSession(const [grapplingRounds])),
      ),
      'session_player_long_rest': (
        'resting before a drill with a long name',
        _playing(190, session: playedSession(const [grapplingRounds])),
      ),
      'session_player_cooldown': (
        'cool-down',
        _playing(30,
            session: playedSession(const [
              PlannedBlock(
                kind: BlockKind.coolDown,
                minutes: 5,
                cueKeys: ['cueCoolDownWalk', 'cueCoolDownStretch'],
              ),
            ])),
      ),
      'session_player_cardio': (
        'easy cardio, a name of two words',
        _playing(30,
            session: playedSession(const [
              PlannedBlock(
                kind: BlockKind.easyCardio,
                minutes: 20,
                cueKeys: ['cueRecoveryCardio'],
              ),
            ])),
      ),
      'session_player_plain': (
        'no blocks, one timer',
        _playing(30, session: playedSession(const [])),
      ),
      'session_player_rest_paused': (
        'paused in a rest',
        _playing(190, paused: true),
      ),
      'session_player_rest_free': (
        'resting on a free, read-only account',
        _playing(190, trial: false),
      ),
      'session_player_last10_paused': (
        'paused in the last 10 seconds',
        _playing(171, paused: true),
      ),
      'session_player_leave': (
        'asked before leaving',
        (d) async {
          await _playing(60)(d);
          await d.tap(d.label(d.l.sessionPlayerClose));
        },
      ),
      'session_player_done_skipped': (
        'done, a round skipped',
        (d) async {
          await _playing(300)(d);
          for (var i = 0; i < 3; i++) {
            await d.tap(d.label(d.l.sessionPlayerSkip), settle: false);
          }
          await d.wait(const Duration(seconds: 1));
        },
      ),
    },
  ),
  ..._screen(
    'Finish sheet',
    'screens/session_finish_sheet.dart',
    Use.midWorkout,
    'Session player > Finish; Home > Log session; Train > Week > log a row',
    {
      'session_finish_effort': ('how hard was it', _finishSheet),
      'session_finish_picked': (
        'effort picked',
        (d) async {
          await _finishSheet(d);
          await _pickEffort(d, 8);
        },
      ),
      'session_finish_recap': (
        'saved, recap',
        (d) async {
          await _finishSheet(d);
          await _pickEffort(d, 8);
          await d.tap(d.key('session-finish-save'));
        },
      ),
    },
  ),
  ..._screen(
    'Round timer',
    'screens/round_timer_screen.dart',
    Use.midWorkout,
    'Train > Week > Tools > Round timer',
    {
      'round_timer_idle': ('ready to start', _roundTimer),
      'round_timer_running': (
        'work round running',
        (d) => _roundTimer(d, const Duration(seconds: 72)),
      ),
      'round_timer_last10': (
        'last 10 seconds',
        (d) => _roundTimer(d, const Duration(seconds: 292)),
      ),
      'round_timer_rest': (
        'rest, corner cue',
        (d) => _roundTimer(d, const Duration(seconds: 312)),
      ),
      'round_timer_paused': (
        'paused',
        (d) async {
          await _roundTimer(d, const Duration(seconds: 72));
          await d.tap(d.key('timer-toggle'));
        },
      ),
      'round_timer_done': (
        'finished',
        (d) => _roundTimer(d, const Duration(hours: 1)),
      ),
    },
  ),
  ..._screen(
    'Reaction drill',
    'screens/reaction_drill_screen.dart',
    Use.midWorkout,
    'Train > Reaction > Start drill',
    {
      'reaction_countdown': ('get in stance', _reaction),
      'reaction_live': (
        'live call',
        (d) => _reaction(d, const Duration(seconds: 6)),
      ),
      'reaction_rest': (
        'rest between rounds',
        (d) => _reaction(d, const Duration(seconds: 65)),
      ),
      'reaction_paused': (
        'paused',
        (d) async {
          await _reaction(d, const Duration(seconds: 6));
          await d.tap(d.key('reaction-pause'));
        },
      ),
      'reaction_leave': (
        'leave question',
        (d) async {
          await _reaction(d, const Duration(seconds: 6));
          await d.tester.binding.handlePopRoute();
          await d.settle();
        },
      ),
      'reaction_finished': (
        'finished',
        (d) async {
          await _reaction(d, const Duration(seconds: 60));
          await d.wait(const Duration(seconds: 241));
        },
      ),
    },
  ),

  // ---------------------------------------------------------------- daily
  ..._screen(
    'Home',
    'screens/dashboard_screen.dart',
    Use.daily,
    'App start; Home tab',
    {
      'home_training_day': (
        'training day',
        _home(Scenario.trainingDay),
      ),
      'home_first_week': (
        'first week, checklist',
        _home(Scenario.firstWeek),
      ),
      'home_done': ('session done', _home(Scenario.sessionDone)),
      'home_rest_day': ('rest day', _home(Scenario.restDay)),
      'home_empty': (
        'no plan yet',
        (d) async => _shell(
              d,
              world: await World.build(
                scenario: Scenario.empty,
                fuelSetup: false,
                weights: false,
                lang: d.config.lang,
              ),
            ),
      ),
      'home_fight_camp': ('fight in 40 days', _homeWithFight(40, 75)),
      'home_fight_week': ('fight week', _homeWithFight(3, 76.5)),
      'home_review_ready': (
        'weekly review ready',
        _home(Scenario.reviewWeek),
      ),
      'home_read_only': (
        'trial over, read-only',
        _home(Scenario.trainingDay, trial: false),
      ),
      'home_unverified': (
        'email not confirmed',
        (d) async => _shell(
              d,
              world: await World.build(
                simulateEmailVerification: true,
                lang: d.config.lang,
              ),
            ),
      ),
      'home_not_saved': (
        'a change was not saved',
        (d) async {
          await _shell(d);
          d.read<SyncTracker>().markFailed('shot', () async => false);
          await d.settle();
        },
      ),
      'home_long_text': (
        'long name',
        _home(Scenario.trainingDay, longText: true),
      ),
    },
  ),
  ..._screen(
    'Train, week',
    'screens/training_camp_screen.dart',
    Use.daily,
    'Train tab',
    {
      'train_week': ('', (d) => _train(d, d.l.trainTabWeek)),
      'train_week_empty': (
        'no plan yet',
        (d) => _train(d, d.l.trainTabWeek, scenario: Scenario.empty),
      ),
      'train_week_done': (
        "today's session done",
        (d) => _train(d, d.l.trainTabWeek, scenario: Scenario.sessionDone),
      ),
    },
  ),
  ..._screen(
    'Fuel, today',
    'screens/nutrition_screen.dart',
    Use.daily,
    'Fuel tab',
    {
      'fuel_today': ('', (d) => _shell(d, tab: _Tab.fuel)),
      'fuel_empty': (
        'nothing logged',
        (d) async => _shell(
              d,
              tab: _Tab.fuel,
              world: await World.build(foodToday: false, lang: d.config.lang),
            ),
      ),
      'fuel_no_target': (
        'no Fuel target yet',
        (d) async => _shell(
              d,
              tab: _Tab.fuel,
              world: await World.build(fuelSetup: false, lang: d.config.lang),
            ),
      ),
      'fuel_loading': (
        'loading',
        (d) async => _shell(
              d,
              tab: _Tab.fuel,
              world: await World.build(
                fuelSetup: false,
                fuel: HangingFuel(),
                lang: d.config.lang,
              ),
            ),
      ),
      'fuel_error': (
        'could not be read',
        (d) async => _shell(
              d,
              tab: _Tab.fuel,
              world: await World.build(
                fuelSetup: false,
                fuel: FailingFuel(),
                lang: d.config.lang,
              ),
            ),
      ),
      'fuel_long_text': (
        'long food names',
        (d) async => _shell(
              d,
              tab: _Tab.fuel,
              world: await World.build(longText: true, lang: d.config.lang),
            ),
      ),
      'fuel_meals': (
        'Meals tab',
        (d) async {
          await _shell(d, tab: _Tab.fuel);
          await d.tap(d.label(d.l.nutritionTabMeals));
        },
      ),
      'fuel_numbers_hidden': (
        'numbers hidden',
        (d) async {
          await _shell(d, tab: _Tab.fuel);
          await _nutritionMode(d, NutritionDisplayMode.hideNumbers);
        },
      ),
      'fuel_paused': (
        'nutrition paused',
        (d) async {
          await _shell(d, tab: _Tab.fuel);
          await _nutritionMode(d, NutritionDisplayMode.paused);
        },
      ),
    },
  ),
  ..._screen(
    'Add food sheet',
    'features/edge_fuel/presentation/widgets/add_food_sheet.dart',
    Use.daily,
    'Fuel > Log food',
    {
      'add_food_recent': ('recent foods', _addFood),
      'add_food_empty': (
        'nothing remembered',
        (d) => _addFood(d, remembered: false),
      ),
      'add_food_results': (
        'search results, bundled and online',
        (d) => _addFood(d, search: 'banana', online: _barHits),
      ),
      'add_food_searching': (
        'online search loading',
        (d) => _addFood(d, search: 'banana', online: neverAnswers),
      ),
      'add_food_offline': (
        'online search failed',
        (d) => _addFood(d, search: 'banana', online: offline),
      ),
      'add_food_none': (
        'no match',
        (d) => _addFood(d, search: 'zzzzzz'),
      ),
      'add_food_portion': (
        'how much, packaged food',
        (d) async {
          await _scan(
            d,
            const ScanFound('4008400402222'),
            online: (_) async => jsonResponse({
              'status': 1,
              'product': packagedFood('4008400402222', 'Hazelnut spread',
                  kcal: 539, serving: 15),
            }),
          );
        },
      ),
      'add_food_scan_looking': (
        'barcode lookup loading',
        (d) => _scan(d, const ScanFound('4008400402222'), online: neverAnswers),
      ),
      'add_food_scan_not_found': (
        'barcode not listed',
        (d) => _scan(d, const ScanFound('4008400402222'),
            online: (_) async => jsonResponse({'status': 0}, 404)),
      ),
      'add_food_scan_offline': (
        'barcode lookup offline',
        (d) => _scan(d, const ScanFound('4008400402222'), online: offline),
      ),
      'add_food_scan_denied': (
        'camera refused',
        (d) => _scan(d, const ScanPermissionDenied()),
      ),
      'add_food_keyboard': (
        'keyboard open',
        (d) async {
          await _addFood(d, search: 'banana', online: _barHits);
          await d.showKeyboard();
        },
      ),
    },
  ),
  ..._screen(
    'Manual food sheet',
    'features/edge_fuel/presentation/widgets/manual_food_sheet.dart',
    Use.daily,
    'Fuel > Log food > Enter macros manually',
    {
      'manual_food': ('', _manualFood),
      'manual_food_macros': (
        'macros revealed',
        (d) async {
          await _manualFood(d);
          await d.tap(d.key('manual-food-add-macros'));
        },
      ),
      'manual_food_error': (
        'saved with nothing typed',
        (d) async {
          await _manualFood(d);
          await d.tap(d.key('manual-food-save'));
        },
      ),
      'manual_food_keyboard': (
        'keyboard open',
        (d) async {
          await _manualFood(d);
          await d.showKeyboard();
        },
      ),
    },
  ),
  ..._screen(
    'Weight tracker',
    'screens/weight_tracker_screen.dart',
    Use.daily,
    'Profile > Weight tracker',
    {
      'weight': ('', _weight),
      'weight_empty': (
        'no weigh-ins',
        (d) async => _weight(
              d,
              world: await World.build(weights: false, lang: d.config.lang),
            ),
      ),
      'weight_add': (
        'add weigh-in',
        (d) async {
          await _weight(d);
          await d.tap(d.key('weight-add'));
        },
      ),
      'weight_add_keyboard': (
        'add weigh-in, keyboard open',
        (d) async {
          await _weight(d);
          await d.tap(d.key('weight-add'));
          await d.showKeyboard();
        },
      ),
      'weight_add_error': (
        'weight out of range',
        (d) async {
          await _weight(d);
          await d.tap(d.key('weight-add'));
          await d.type(find.byType(TextField).last, '5');
          await d.tap(d.key('weigh-in-save'));
        },
      ),
      'weight_delete': (
        'delete question',
        (d) async {
          await _weight(d);
          await d.tap(find.byWidgetPredicate((w) =>
              w is PopupMenuButton && '${w.key}'.contains('weight-actions-')));
          await d.tap(d.label(d.l.commonDelete));
        },
      ),
    },
  ),
  ..._screen(
    'Weekly review',
    'features/weekly_review/presentation/weekly_review_screen.dart',
    Use.daily,
    'Home > weekly review card (Sunday and Monday); notification',
    {
      'weekly_review': ('', _reviewScreen),
      'weekly_review_loading': (
        'loading',
        (d) async {
          final w = await World.build(
            scenario: Scenario.empty,
            fuelSetup: false,
            weights: false,
            data: HangingData(),
            lang: d.config.lang,
          );
          await _reviewScreen(d, world: w);
        },
      ),
      'weekly_review_error': (
        'could not be read',
        (d) async {
          final w = await World.build(
            scenario: Scenario.empty,
            fuelSetup: false,
            weights: false,
            data: FailingPlanData(),
            lang: d.config.lang,
          );
          await _reviewScreen(d, world: w);
        },
      ),
    },
  ),
  ..._screen(
    'Train, reaction setup',
    'screens/reaction_drill_picker.dart',
    Use.daily,
    'Train > Reaction',
    {
      'reaction_picker': ('', (d) => _train(d, d.l.trainTabReaction)),
      'reaction_change': (
        'change sheet',
        (d) async {
          await _train(d, d.l.trainTabReaction);
          await d.tap(d.key('reaction-change'));
        },
      ),
    },
  ),
  ..._screen(
    'Train, drills',
    'screens/drill_library_screen.dart',
    Use.daily,
    'Train > Drills',
    {
      'drills': ('Pro', (d) => _train(d, d.l.trainTabDrills)),
      'drills_free': (
        'read-only account, locks',
        (d) => _train(d, d.l.trainTabDrills, trial: false),
      ),
      'drills_path': (
        'path chosen',
        (d) async {
          await _train(d, d.l.trainTabDrills);
          await d.tap(d.key('choose-path-striking'));
        },
      ),
      'drills_browse': (
        'browse by path open',
        (d) async {
          await _train(d, d.l.trainTabDrills);
          await d.tap(d.key('drills-browse-toggle'));
          await d.show(d.key('training-system-striking'));
        },
      ),
      'drills_saved_empty': (
        'no saved drills',
        (d) async {
          await _train(d, d.l.trainTabDrills);
          await d.tap(d.key('drills-browse-toggle'));
          await d.tap(d.label(d.l.drillsFilterSaved));
          await d.show(d.label(d.l.drillsNoSavedTitle));
        },
      ),
      'drills_no_match': (
        'search without a match',
        (d) async {
          await _train(d, d.l.trainTabDrills);
          await d.type(find.byType(TextField), 'zzzz');
          await d.settle();
          await d.show(d.label(d.l.drillsNoMatchTitle));
        },
      ),
    },
  ),
  ..._screen(
    'Drill sheet',
    'screens/drill_library_screen.dart',
    Use.daily,
    'Train > Drills > a drill; session player > drill card',
    {
      'drill_sheet': (
        '',
        (d) async {
          await _train(d, d.l.trainTabDrills);
          await d.tap(d.label(DrillCatalog.all.first.title));
        },
      ),
      'drill_locked': (
        'locked drill',
        (d) async {
          await _train(d, d.l.trainTabDrills, trial: false);
          await d.tap(d.label(
              DrillCatalog.all.firstWhere((drill) => !drill.starter).title));
        },
      ),
    },
  ),
  ..._screen(
    'Train, history',
    'screens/training_camp_screen.dart',
    Use.daily,
    'Train > History',
    {
      'train_history': ('', (d) => _train(d, d.l.trainTabHistory)),
      'train_history_empty': (
        'nothing logged',
        (d) => _train(d, d.l.trainTabHistory, scenario: Scenario.empty),
      ),
    },
  ),
  ..._screen(
    'Profile',
    'screens/profile_screen.dart',
    Use.daily,
    'Profile tab',
    {
      'profile': ('trial', (d) => _shell(d, tab: _Tab.profile)),
      'profile_read_only': (
        'read-only account',
        (d) async => _shell(
              d,
              tab: _Tab.profile,
              world: await World.build(trial: false, lang: d.config.lang),
            ),
      ),
      'profile_long_text': (
        'long name',
        (d) async => _shell(
              d,
              tab: _Tab.profile,
              world: await World.build(longText: true, lang: d.config.lang),
            ),
      ),
    },
  ),

  // ------------------------------------------------------------ first run
  ..._screen(
    'Start',
    'screens/auth/start_screen.dart',
    Use.firstRun,
    'First launch',
    {
      'start': (
        '',
        (d) async =>
            d.open(const AuthGate(), repo: await fakeAccount(signedIn: false)),
      ),
    },
  ),
  ..._screen(
    'Welcome',
    'screens/onboarding/welcome_pages.dart',
    Use.firstRun,
    'Start > Get started',
    {
      'welcome_1': ('page 1', (d) => _welcome(d, 1)),
      'welcome_2': ('page 2', (d) => _welcome(d, 2)),
      'welcome_3': ('page 3', (d) => _welcome(d, 3)),
    },
  ),
  ..._screen(
    'Health data consent',
    'privacy/health_consent_screen.dart',
    Use.firstRun,
    'Welcome > Build my plan',
    {
      'health_consent': (
        'guest',
        (d) async {
          await _guestSetup(d);
          await d.tap(d.label(d.l.welcomeSkip));
        },
      ),
      'health_consent_existing': (
        'account from before consent existed',
        (d) async => d.open(
              const HealthConsentScreen(existingAccount: true),
              repo: await fakeAccount(healthConsent: false),
            ),
      ),
    },
  ),
  ..._screen(
    'Setup questions',
    'screens/onboarding/onboarding_screen.dart',
    Use.firstRun,
    'Health data consent > I agree',
    {
      'setup_1_goal': ('camp goal', (d) => _guestSetup(d, step: 0)),
      'setup_2_nutrition': ('nutrition goal', (d) => _guestSetup(d, step: 1)),
      'setup_3_body': ('your body', (d) => _guestSetup(d, step: 2)),
      'setup_3_body_empty': (
        'your body, empty',
        (d) => _guestSetup(d, step: 2, filled: false),
      ),
      'setup_3_body_error': (
        'your body, missing answers',
        (d) async {
          await _guestSetup(d, step: 2, filled: false);
          await d.tap(d.label(d.l.setupContinue));
        },
      ),
      'setup_4_health': ('health check', (d) => _guestSetup(d, step: 3)),
      'setup_4_health_error': (
        'health check, not reviewed',
        (d) async {
          await _guestSetup(d, step: 3);
          await d.tap(d.label(d.l.setupContinue));
        },
      ),
      'setup_5_formula': ('formula', (d) => _guestSetup(d, step: 4)),
      'setup_6_activity': ('activity', (d) => _guestSetup(d, step: 5)),
      'setup_7_rhythm': ('level and days', (d) => _guestSetup(d, step: 6)),
      'setup_8_review': ('review', (d) => _guestSetup(d, step: 7)),
      'setup_loading': (
        'saved answers loading',
        (d) async => d.open(const OnboardingScreen(),
            repo: await fakeAccount(signedIn: false), settle: false),
      ),
    },
  ),
  ..._screen(
    'Plan ready',
    'screens/onboarding/plan_ready_view.dart',
    Use.firstRun,
    'Setup > Start my plan',
    {
      'plan_ready_guest': (
        'guest',
        (d) async {
          await _guestSetup(d, step: 7);
          await d.tap(d.label(d.l.setupStartPlan));
        },
      ),
      'plan_ready_account': (
        'signed in, trial offered',
        (d) async {
          final repo = await fakeAccount(onboarded: false);
          await const OnboardingDraftStore()
              .write(repo.currentUser!.id, guestDraft(step: 7));
          await d.open(const OnboardingScreen(),
              repo: repo, store: fakeStore());
          await d.tap(d.label(d.l.setupStartPlan));
          await d.read<AuthController>().loadBillingProducts();
          await d.settle();
        },
      ),
    },
  ),
  ..._screen(
    'Sign up',
    'screens/auth/signup_screen.dart',
    Use.firstRun,
    'Plan ready > Save my plan; Log in > Create account',
    {
      'signup': (
        '',
        (d) async => d.open(const SignupScreen(),
            repo: await fakeAccount(signedIn: false)),
      ),
      'signup_save_plan': (
        'saving a guest plan',
        (d) async => d.open(const SignupScreen(savingPlan: true),
            repo: await fakeAccount(signedIn: false)),
      ),
      'signup_error': (
        'submitted empty',
        (d) async {
          await d.open(const SignupScreen(),
              repo: await fakeAccount(signedIn: false));
          await _tapAction(d, d.l.authCreateAccount);
        },
      ),
    },
  ),
  ..._screen(
    'Log in',
    'screens/auth/login_screen.dart',
    Use.firstRun,
    'Start > I already have an account',
    {
      'login': (
        '',
        (d) async => d.open(const LoginScreen(),
            repo: await fakeAccount(signedIn: false)),
      ),
      'login_error': (
        'submitted empty',
        (d) async {
          await d.open(const LoginScreen(),
              repo: await fakeAccount(signedIn: false));
          await _tapAction(d, d.l.authSignIn);
        },
      ),
      'login_wrong': (
        'unknown account',
        (d) async {
          await d.open(const LoginScreen(),
              repo: await fakeAccount(signedIn: false));
          await d.type(find.byType(TextField).at(0), shotEmail);
          await d.type(find.byType(TextField).at(1), shotPassword);
          await _tapAction(d, d.l.authSignIn);
        },
      ),
    },
  ),
  ..._screen(
    'Paywall',
    'screens/paywall_screen.dart',
    Use.firstRun,
    'Plan ready > Start your free week; Profile > Upgrade; any locked feature',
    {
      'paywall': ('trial offered', _paywall),
      'paywall_no_trial': ('no trial', (d) => _paywall(d, trial: false)),
      'paywall_loading': (
        'loading plans',
        (d) => _paywall(d, hanging: true),
      ),
      'paywall_unavailable': (
        'store not available',
        (d) async => d.open(
              const PaywallScreen(trigger: PaywallTrigger.settings),
              repo: await fakeAccount(),
            ),
      ),
      'paywall_read_only': (
        'read-only account',
        (d) => _paywall(d, trial: false, trigger: PaywallTrigger.readOnly),
      ),
      'paywall_active': (
        'trial running',
        (d) => _paywall(d, paid: true, trigger: PaywallTrigger.profile),
      ),
    },
  ),
  ..._screen(
    'First-week sheets',
    'screens/home_shell.dart',
    Use.firstRun,
    'Shown over Home once, at their moment',
    {
      'day_one': (
        'Day 1 welcome after the trial starts',
        (d) async {
          final w = await World.build(
            scenario: Scenario.firstWeek,
            foodToday: false,
            lang: d.config.lang,
          );
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('fe_first_run.${w.uid}.dayOnePending', true);
          await _shell(d, world: w);
        },
      ),
      'tour': (
        'coach marks, first step',
        (d) async {
          await _home(Scenario.firstWeek)(d);
          await d.tap(d.label(d.l.firstWeekTitle));
          await d.tap(d.label(d.l.firstWeekTourTitle));
        },
      ),
      'first_win': (
        'first meal logged',
        (d) => _overHome(d, showFirstWinSheet),
      ),
      'reminder_primer': (
        'reminder question',
        (d) => _overHome(d, showNotificationPrimer),
      ),
      'consent_sheet': (
        'analytics question',
        (d) async {
          final w = await World.build(lang: d.config.lang);
          final consent = ConsentController();
          await consent.load();
          await _shell(d, world: w, consent: consent);
        },
      ),
    },
  ),
  ..._screen(
    'Verify email',
    'screens/auth/verify_email_screen.dart',
    Use.firstRun,
    'Home > confirm your email; blocks the app after a week',
    {
      'verify_email': ('waiting', _verify),
      'verify_email_blocking': (
        'overdue, blocks the app',
        (d) => _verify(d, blocking: true),
      ),
      'verify_email_done': (
        'confirmed',
        (d) async {
          final w = await _verify(d);
          await w.debugMarkEmailVerified();
          await d.wait(const Duration(seconds: 4));
        },
      ),
    },
  ),
  ..._screen(
    'Forgot password',
    'screens/auth/forgot_password_screen.dart',
    Use.sometimes,
    'Log in > Forgot password?',
    {
      'forgot_password': (
        '',
        (d) async => d.open(const ForgotPasswordScreen(),
            repo: await fakeAccount(signedIn: false)),
      ),
      'forgot_password_sent': (
        'link sent',
        (d) async {
          await d.open(const ForgotPasswordScreen(),
              repo: await fakeAccount(signedIn: false));
          await d.type(find.byType(TextField), shotEmail);
          await d.tester.testTextInput.receiveAction(TextInputAction.done);
          await d.settle();
        },
      ),
    },
  ),
  ..._screen(
    'Email sign-in code',
    'screens/auth/magic_link_screen.dart',
    Use.sometimes,
    'Log in > More ways > Email me a sign-in code (demo builds)',
    {
      'magic_link': (
        '',
        (d) async => d.open(const MagicLinkScreen(),
            repo: await fakeAccount(signedIn: false)),
      ),
      'magic_link_code': (
        'enter the code',
        (d) async {
          await d.open(const MagicLinkScreen(),
              repo: await fakeAccount(signedIn: false));
          await d.type(find.byType(TextField), shotEmail);
          await d.tester.testTextInput.receiveAction(TextInputAction.done);
          await d.settle();
        },
      ),
    },
  ),

  // ------------------------------------------------------------ sometimes
  ..._screen(
    'Fight setup',
    'features/fight_camp/presentation/screens/fight_setup_screen.dart',
    Use.sometimes,
    'Home > Add your next fight',
    {
      'fight_setup': ('new fight', (d) => _alone(d, (_) => _fightSetup)),
      'fight_setup_edit': (
        'editing a fight',
        (d) async {
          // The form reads the fight once, when it opens.
          await _fight(d, const FightPathScreen(), days: 40, limit: 75);
          openFightSetup(d.context);
          await d.settle();
        },
      ),
    },
  ),
  ..._screen(
    'Weight path',
    'features/fight_camp/presentation/screens/fight_path_screen.dart',
    Use.sometimes,
    'Home > fight countdown',
    {
      'fight_path': (
        'on pace',
        (d) => _fight(d, const FightPathScreen(), days: 55, limit: 74),
      ),
      'fight_path_unsafe': (
        'not safe by the date',
        (d) => _fight(d, const FightPathScreen(), days: 40, limit: 64),
      ),
      'fight_path_no_weight': (
        'no weigh-ins',
        (d) => _fight(d, const FightPathScreen(),
            days: 40, limit: 75, weights: false),
      ),
    },
  ),
  ..._screen(
    'Fight week',
    'features/fight_camp/presentation/screens/fight_week_screen.dart',
    Use.sometimes,
    'Home > Fight week; weight path > Fight week plan',
    {
      'fight_week': (
        'mid-week',
        (d) => _fight(d, const FightWeekScreen(), days: 3, limit: 77.5),
      ),
      'fight_week_hard': (
        'food alone is not enough',
        (d) => _fight(d, const FightWeekScreen(), days: 3, limit: 76.5),
      ),
      'fight_week_before': (
        'before fight week',
        (d) => _fight(d, const FightWeekScreen(), days: 30, limit: 75.5),
      ),
      'fight_week_unsafe': (
        'not safe by the date',
        (d) => _fight(d, const FightWeekScreen(), days: 3, limit: 68),
      ),
    },
  ),
  ..._screen(
    'Fuel plan',
    'features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart',
    Use.sometimes,
    'Fuel > View plan',
    {
      'fuel_plan': ('', (d) => _alone(d, (_) => const EdgeFuelPlanScreen())),
      'fuel_plan_empty': (
        'no plan yet',
        (d) async => _alone(
              d,
              (_) => const EdgeFuelPlanScreen(),
              world: await World.build(fuelSetup: false, lang: d.config.lang),
            ),
      ),
    },
  ),
  ..._screen(
    'Fuel setup',
    'features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart',
    Use.sometimes,
    'Fuel > set up your target; Fuel plan > Redo setup',
    {
      'fuel_setup_1_goal': ('goal', (d) => _fuelStep(d, 0, goal: null)),
      'fuel_setup_2_body': ('body', (d) => _fuelStep(d, 1)),
      'fuel_setup_3_health': ('health check', (d) => _fuelStep(d, 2)),
      'fuel_setup_4_activity': ('activity', (d) => _fuelStep(d, 3)),
      'fuel_setup_5_training': ('training', (d) => _fuelStep(d, 4)),
      'fuel_setup_6_food': ('food', (d) => _fuelStep(d, 5)),
      'fuel_setup_7_review': ('review', (d) => _fuelStep(d, 6)),
      'fuel_setup_loading': (
        'loading',
        (d) async => _alone(
              d,
              (_) => const EdgeFuelSetupScreen(),
              world: await World.build(
                fuelSetup: false,
                fuel: HangingFuel(),
                lang: d.config.lang,
              ),
            ),
      ),
    },
  ),
  ..._screen(
    'Recipes',
    'features/edge_fuel/presentation/screens/recipe_library_screen.dart',
    Use.sometimes,
    'Fuel > Recipes (hidden until a recipe is published)',
    {
      'recipes': ('published recipes', _recipes),
      'recipes_empty': (
        'none published (today)',
        (d) => _alone(d, (_) => const RecipeLibraryScreen()),
      ),
      'recipes_no_match': (
        'search without a match',
        (d) async {
          await _recipes(d);
          await d.type(find.byType(TextField), 'zzzz');
          await d.settle();
        },
      ),
      'recipes_loading': (
        'loading',
        (d) async => d.openWorld(
              await World.build(lang: d.config.lang),
              const RecipeLibraryScreen(),
              recipes: hangingRecipes(),
            ),
      ),
      'recipes_error': (
        'could not be read',
        (d) async => d.openWorld(
              await World.build(lang: d.config.lang),
              const RecipeLibraryScreen(),
              recipes: brokenRecipes(),
            ),
      ),
    },
  ),
  ..._screen(
    'Recipe',
    'features/edge_fuel/presentation/screens/recipe_detail_screen.dart',
    Use.sometimes,
    'Recipes > a recipe',
    {
      'recipe_detail': (
        '',
        (d) async {
          await _recipes(d);
          await d.tap(find.byType(RecipeCard).first);
        },
      ),
      'recipe_locked': (
        'locked recipe',
        (d) async {
          await _recipes(d, trial: false);
          await d.tap(find.byWidgetPredicate((w) => w is RecipeCard && w.locked,
              description: 'a locked recipe card'));
        },
      ),
    },
  ),
  ..._screen(
    'Settings',
    'screens/settings_screen.dart',
    Use.sometimes,
    'Profile > Settings',
    {
      'settings': ('', _settings),
      'settings_language': (
        'language picker',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsLanguage));
        },
      ),
      'settings_nutrition': (
        'nutrition display picker',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsNutritionDisplay));
        },
      ),
      'settings_withdraw': (
        'withdraw health consent',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsHealthData));
        },
      ),
    },
  ),
  ..._screen(
    'Change password',
    'screens/change_password_sheet.dart',
    Use.sometimes,
    'Settings > Change password',
    {
      'change_password': (
        '',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsChangePassword));
        },
      ),
      'change_password_keyboard': (
        'keyboard open',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsChangePassword));
          await d.showKeyboard();
        },
      ),
    },
  ),
  ..._screen(
    'Delete account',
    'screens/delete_account_flow.dart',
    Use.sometimes,
    'Settings > Delete account',
    {
      'delete_account': (
        '',
        (d) async {
          await _settings(d);
          await d.tap(d.label(d.l.settingsDeleteAccount));
        },
      ),
    },
  ),
  ..._screen(
    'Notification settings',
    'screens/notifications/notification_settings_screen.dart',
    Use.sometimes,
    'Settings > Notifications',
    {
      'notifications': (
        '',
        (d) => _alone(d, (_) => const NotificationSettingsScreen()),
      ),
      'notifications_blocked': (
        'phone blocks notifications',
        (d) async {
          await d.openWorld(
            await World.build(lang: d.config.lang),
            const NotificationSettingsScreen(),
            reminders: FakeReminderGateway(permissionGranted: false),
          );
          await d.tap(find.byType(Switch).first);
        },
      ),
      'notifications_lead': (
        'how early picker',
        (d) async {
          await _alone(d, (_) => const NotificationSettingsScreen());
          await d.tap(d.label(d.l.notifSessionLead));
        },
      ),
      'notifications_time': (
        'usual time picker',
        (d) async {
          await _alone(d, (_) => const NotificationSettingsScreen());
          await d.tap(d.label(d.l.notifUsualTime));
        },
      ),
      'notifications_auto_pause': (
        'keep these reminders?',
        (d) => _overHome(
            d,
            (context) => showAutoPauseSheet(
                context, NotificationChannel.sessionReminder)),
      ),
    },
  ),
  ..._screen(
    'Legal page',
    'screens/legal_screen.dart',
    Use.sometimes,
    'Settings, sign-up and paywall links (when no web address is set)',
    {
      'legal_terms': (
        '',
        (d) =>
            _alone(d, (_) => const LegalScreen(document: LegalDocument.terms)),
      ),
    },
  ),
  ..._screen(
    'Barcode scanner',
    'features/edge_fuel/presentation/barcode_scanner.dart',
    Use.sometimes,
    'Add food sheet > scan button',
    {
      'barcode_scanner': (
        'camera view (no camera in tests)',
        (d) => _alone(d, (_) => const BarcodeScanScreen()),
      ),
    },
  ),
  ..._screen(
    'App start',
    'main.dart',
    Use.sometimes,
    'Every launch',
    {
      'boot': (
        'splash',
        (d) async => d.open(const BrandSplash(animate: false),
            repo: await fakeAccount(signedIn: false)),
      ),
      'boot_failed': (
        'could not start',
        (d) => d.openRaw(FighterEdgeBootstrap(
              initialize: () async => throw StateError('shot'),
            )),
      ),
    },
  ),
];

const _fightSetup = FightSetupScreen();

/// Taps the button called [text]. Some screens use the same words as a
/// heading, so the button wins.
Future<void> _tapAction(Driver d, String text) => d.tap(find
    .ancestor(
      of: d.label(text),
      matching: find.byWidgetPredicate((w) =>
          w is Semantics && (w.properties.button ?? false) ||
          w is ButtonStyleButton),
    )
    .first);

Future<dynamic> _verify(Driver d, {bool blocking = false}) async {
  final repo = await fakeAccount(
    onboarded: false,
    healthConsent: false,
    simulateEmailVerification: true,
  );
  await d.open(VerifyEmailScreen(blocking: blocking),
      repo: repo, settle: false);
  await d.wait(const Duration(milliseconds: 600));
  return repo;
}
