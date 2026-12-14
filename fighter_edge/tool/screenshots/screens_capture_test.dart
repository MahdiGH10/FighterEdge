// Screens capture tool: renders the app's screens as PNGs, for before/after UX
// reviews. It lives outside `test/`, so a normal `flutter test` never runs it.
//
// Run (from fighter_edge/, Flutter on PATH):
//
//   flutter test tool/screenshots/screens_capture_test.dart \
//     --dart-define=SHOTS_DIR=C:/Users/Me/Downloads/report/before
//
// One PNG per screen (`<id>.png`, 390x844 logical px at 2x = 780x1688, dark
// theme, English, real fonts) plus `manifest.json` ({id, title, file}) in
// SHOTS_DIR (default `tool/screenshots/out`, git-ignored). Run one screen with
// `--plain-name s14_home`.
//
// Adapting it after a UI change: each screen is one `_shot(...)` at the bottom
// of `main`, built from small step helpers (`_toWelcome`, `_toConsent`,
// `_tapTab`, ...). Change the taps in the helper (the finders are plain text
// or keys) and every screen that walks through it follows. Fixed state: "Ayoub",
// onboarded, a 4-day plan, and a clock pinned to December 2026 (Fuel reads the
// real day, so the date line on that tab is today's).
//
// Skipped on purpose: none. Every screen in the list below is captured.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/billing_gateway.dart';
import 'package:fighter_edge/billing/fake_billing_gateway.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/controllers/auth_controller.dart';
import 'package:fighter_edge/data/data_repository.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_log_entry.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_day.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import 'package:fighter_edge/features/fight_camp/data/fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/data/in_memory_fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/presentation/fight_camp_controller.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_setup_screen.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_labels.dart';
import 'package:fighter_edge/features/weekly_review/presentation/weekly_review_screen.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/models/training_log_entry.dart';
import 'package:fighter_edge/models/weight_entry.dart';
import 'package:fighter_edge/notifications/notification_controller.dart';
import 'package:fighter_edge/notifications/reminder_gateway.dart';
import 'package:fighter_edge/notifications/unavailable_reminder_gateway.dart';
import 'package:fighter_edge/observability/telemetry.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/screens/auth/auth_gate.dart';
import 'package:fighter_edge/screens/auth/login_screen.dart';
import 'package:fighter_edge/screens/auth/signup_screen.dart';
import 'package:fighter_edge/screens/auth/verify_email_screen.dart';
import 'package:fighter_edge/screens/drill_library_screen.dart';
import 'package:fighter_edge/screens/home_shell.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_screen.dart';
import 'package:fighter_edge/screens/paywall_screen.dart';
import 'package:fighter_edge/screens/reaction_drill_screen.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/screens/weight_tracker_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/state/first_run_controller.dart';
import 'package:fighter_edge/state/glass_policy_controller.dart';
import 'package:fighter_edge/state/locale_controller.dart';
import 'package:fighter_edge/state/sync_tracker.dart';
import 'package:fighter_edge/theme/app_accessibility.dart';
import 'package:fighter_edge/theme/app_theme.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/training/reaction/reaction_drill.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/helpers/test_harness.dart';

/// Where the PNGs and `manifest.json` go.
const _shotsDir = String.fromEnvironment(
  'SHOTS_DIR',
  defaultValue: 'tool/screenshots/out',
);

// --------------------------------------------------------------------------
// Fixed data
// --------------------------------------------------------------------------

const _annual = BillingProduct(
  id: 'fighter_edge_pro_annual',
  period: BillingProductPeriod.annual,
  priceString: r'$59.99',
  currencyCode: 'USD',
  price: 59.99,
  freeTrial: BillingFreeTrial(days: 7),
);
const _monthly = BillingProduct(
  id: 'fighter_edge_pro_monthly',
  period: BillingProductPeriod.monthly,
  priceString: r'$7.99',
  currencyCode: 'USD',
  price: 7.99,
  freeTrial: BillingFreeTrial(days: 7),
);

FakeBillingGateway _store() =>
    FakeBillingGateway(products: [_annual, _monthly]);

/// A store that never answers, so the paywall stays in "loading plans".
class _HangingBilling extends FakeBillingGateway {
  _HangingBilling() : super(products: [_annual, _monthly]);

  @override
  Future<List<BillingProduct>> loadProducts() =>
      Completer<List<BillingProduct>>().future;
}

/// Reads that never complete: the first frame of a screen waiting on data.
class _HangingData extends InMemoryDataRepository {
  @override
  Stream<List<WeightEntry>> watchWeights(String userId) =>
      StreamController<List<WeightEntry>>().stream;

  @override
  Stream<List<TrainingLogEntry>> watchTrainingLog(String userId) =>
      StreamController<List<TrainingLogEntry>>().stream;
}

class _HangingFuel extends InMemoryEdgeFuelRepository {
  @override
  Stream<NutritionSetupDraft?> watchProfileDraft(String userId) =>
      StreamController<NutritionSetupDraft?>().stream;

  @override
  Stream<NutritionTarget?> watchTarget(String userId) =>
      StreamController<NutritionTarget?>().stream;

  @override
  Stream<NutritionDay> watchNutritionDay(
    String userId,
    DateTime localDate, {
    NutritionTarget? targetSnapshot,
  }) =>
      StreamController<NutritionDay>().stream;
}

/// The plan starts on this Monday; "today" is a few days later.
final _planStart = DateTime(2026, 12, 7, 9);
final _firstWeekDay = DateTime(2026, 12, 14, 8, 30);

enum _Scenario {
  /// Day 1 of a brand-new plan: first-week checklist on, nothing logged yet.
  firstWeek,

  /// Mid-camp: last week mostly done, this week's second session is today.
  established,

  /// Sunday evening after a week with 3 of 4 sessions done (the review).
  reviewWeek,
}

/// Everything a signed-in screen needs, built like the app builds it but with
/// in-memory repositories and a pinned clock.
class _World {
  _World._({
    required this.repo,
    required this.data,
    required this.fuel,
    required this.state,
    required this.plan,
    required this.store,
    required this.now,
  });

  final LocalAuthRepository repo;
  final DataRepository data;
  final EdgeFuelRepository fuel;
  final AppState state;
  final PlanController plan;
  final FakeBillingGateway store;
  DateTime now;

  String get uid => repo.currentUser!.id;

  /// [trial] true: Pro trial running (can write). False: free account.
  static Future<_World> build({
    _Scenario scenario = _Scenario.established,
    bool trial = true,
    bool fuelSetup = true,
    bool foodToday = true,
    bool weights = true,
    DataRepository? dataRepo,
    EdgeFuelRepository? fuelRepo,
    FakeBillingGateway? store,
  }) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    final uid = repo.currentUser!.id;
    if (trial) {
      await repo.debugSetPlan(
        Plan.pro,
        expiresAt: DateTime.now().add(const Duration(days: 5, hours: 2)),
        period: ProPeriod.trial,
      );
    }
    if (scenario == _Scenario.firstWeek) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('fe_first_run.$uid.active', true);
    }

    final data = dataRepo ?? InMemoryDataRepository();
    final fuel = fuelRepo ?? InMemoryEdgeFuelRepository();
    var now = scenario == _Scenario.firstWeek ? _firstWeekDay : _planStart;
    final state = AppState(dataRepository: data, clock: () => now)
      ..setUser(uid);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: uid)
      ..startFresh(
        weeklyTrainingDays: 4,
        goal: 'Build fight-camp structure',
        level: 'Intermediate',
      );
    final world = _World._(
      repo: repo,
      data: data,
      fuel: fuel,
      state: state,
      plan: plan,
      store: store ?? _store(),
      now: now,
    );
    final en = lookupL(const Locale('en'));

    void finishOn(PlannedSession s, int rpe) {
      now = DateTime(s.date.year, s.date.month, s.date.day, 18);
      plan.complete(s, title: PlanLabels.title(en, s), rpe: rpe);
    }

    switch (scenario) {
      case _Scenario.firstWeek:
        if (weights) {
          now = DateTime(2026, 12, 10, 7);
          state.addWeight(now, 77.6);
          now = DateTime(2026, 12, 14, 7);
          state.addWeight(now, 77.2);
        }
        now = _firstWeekDay;
      case _Scenario.established:
        final last = plan.currentWeek!.sessions.toList();
        for (var i = 0; i < min(3, last.length); i++) {
          finishOn(last[i], 7 + i % 2);
        }
        final week = plan.weekContaining(DateTime(2026, 12, 14))!;
        final sessions = week.sessions.toList();
        finishOn(sessions.first, 8);
        if (weights) {
          for (final w in [
            (DateTime(2026, 12, 1, 7), 79.6),
            (DateTime(2026, 12, 4, 7), 79.1),
            (DateTime(2026, 12, 8, 7), 78.6),
            (DateTime(2026, 12, 11, 7), 78.2),
            (DateTime(2026, 12, 14, 7), 77.9),
          ]) {
            now = w.$1;
            state.addWeight(w.$1, w.$2);
          }
        }
        final today = sessions[1].date;
        now = DateTime(today.year, today.month, today.day, 17, 30);
      case _Scenario.reviewWeek:
        final week = plan.currentWeek!.sessions.toList();
        for (var i = 0; i < min(3, week.length); i++) {
          finishOn(week[i], 7 + i % 2);
        }
        if (weights) {
          for (final w in [
            (DateTime(2026, 12, 1, 7), 79.6),
            (DateTime(2026, 12, 4, 7), 79.1),
            (DateTime(2026, 12, 8, 7), 78.6),
            (DateTime(2026, 12, 11, 7), 78.2),
            (DateTime(2026, 12, 13, 7), 77.9),
          ]) {
            now = w.$1;
            state.addWeight(w.$1, w.$2);
          }
        }
        now = DateTime(2026, 12, 13, 20);
    }
    world.now = now;

    if (fuelSetup) {
      await world._seedFuel(foodToday: foodToday, scenario: scenario);
    }
    return world;
  }

  Future<void> _seedFuel({
    required bool foodToday,
    required _Scenario scenario,
  }) async {
    await fuel.saveProfileDraft(
      uid,
      const NutritionSetupDraft(
        confirmed: true,
        screeningStatus: NutritionScreeningStatus.completed,
        goal: NutritionGoal.maintain,
        ageYears: 28,
        heightCm: 178,
        currentWeightKg: 77.2,
        targetWeightKg: 75,
        equationProfile: EquationProfile.higherOffset,
        normalActivityLevel: ActivityLevel.moderate,
      ),
    );
    await fuel.saveTarget(
      uid,
      NutritionTarget(
        status: NutritionTargetStatus.success,
        policyVersion: 1,
        calculatedAt: DateTime(2026, 12, 7),
        targetCalories: 2450,
        proteinGrams: 165,
        carbGrams: 275,
        fatGrams: 70,
      ),
    );
    FoodLogEntry entry(String id, String name, int kcal, int p, int c, int f,
            DateTime at) =>
        FoodLogEntry(
          id: id,
          name: name,
          notes: '',
          calories: kcal,
          proteinGrams: p,
          carbGrams: c,
          fatGrams: f,
          loggedAt: at,
        );
    if (foodToday) {
      final t = DateTime.now();
      final day = mealDateKey(t);
      final meals = [
        entry('shot-1', 'Oats with banana', 480, 18, 84, 9,
            DateTime(t.year, t.month, t.day, 7, 40)),
        entry('shot-2', 'Chicken, rice and vegetables', 720, 52, 85, 14,
            DateTime(t.year, t.month, t.day, 12, 30)),
        entry('shot-3', 'Greek yogurt and berries', 210, 20, 24, 4,
            DateTime(t.year, t.month, t.day, 15, 10)),
        entry('shot-4', 'Whey shake', 160, 30, 5, 2,
            DateTime(t.year, t.month, t.day, 17, 5)),
      ];
      for (final m in meals) {
        await fuel.upsertFoodEntry(uid, day, m);
      }
    }
    if (scenario == _Scenario.reviewWeek) {
      for (var d = 7; d <= 12; d++) {
        final at = DateTime(2026, 12, d);
        final key = mealDateKey(at);
        await fuel.upsertFoodEntry(
            uid,
            key,
            entry('w$d-a', 'Breakfast', 650, 35, 80, 18,
                at.add(const Duration(hours: 8))));
        await fuel.upsertFoodEntry(
            uid,
            key,
            entry('w$d-b', 'Lunch', 820, 55, 90, 22,
                at.add(const Duration(hours: 13))));
        await fuel.upsertFoodEntry(
            uid,
            key,
            entry('w$d-c', 'Dinner', 880, 60, 95, 24,
                at.add(const Duration(hours: 19))));
      }
    }
  }
}

// --------------------------------------------------------------------------
// App wrapper (a copy of test/helpers/test_harness.dart `wrapApp` that adds the
// real theme, English locale and the app's accessibility builder)
// --------------------------------------------------------------------------

final _rootKey = GlobalKey(debugLabel: 'shot-root');

Widget _app(
  Widget home, {
  required LocalAuthRepository repo,
  AppState? state,
  PlanController? planController,
  EdgeFuelRepository? edgeFuelRepo,
  BillingGateway? billingGateway,
  ReminderGateway? reminderGateway,
  CoachVoice? coachVoice,
  FightCampRepository? fightCampRepo,
}) {
  final fuelRepo = edgeFuelRepo ?? InMemoryEdgeFuelRepository();
  final fightRepo = fightCampRepo ?? InMemoryFightCampRepository();
  final FoodCatalogRepository foodCatalog = AssetFoodCatalogRepository(
    loadString: (path) => File(path).readAsString(),
  );
  final recipeCatalog = AssetRecipeCatalogRepository(
    foodCatalog: foodCatalog,
    loadString: (path) => File(path).readAsString(),
  );
  return RepaintBoundary(
    key: _rootKey,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthController(repo, billingGateway: billingGateway),
        ),
        ChangeNotifierProvider(create: (_) => SyncTracker()),
        ChangeNotifierProvider(create: (_) => state ?? AppState()),
        Provider<EdgeFuelRepository>.value(value: fuelRepo),
        Provider<FoodCatalogRepository>.value(value: foodCatalog),
        Provider<RecipeCatalogRepository>.value(value: recipeCatalog),
        Provider<ReminderGateway>.value(
          value: reminderGateway ?? const UnavailableReminderGateway(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              NotificationController(gateway: context.read<ReminderGateway>())
                ..load(),
        ),
        Provider<CoachVoice>.value(
            value: coachVoice ?? const SilentCoachVoice()),
        ChangeNotifierProvider<ConsentController>(
          create: (_) => ConsentController.decided(ConsentChoices.none),
        ),
        Provider<Telemetry>.value(value: const NoopTelemetry()),
        ChangeNotifierProvider(create: (_) => LocaleController()..load()),
        ChangeNotifierProvider(create: (_) => GlassPolicyController()..load()),
        ChangeNotifierProxyProvider<AuthController, FirstRunController>(
          create: (_) => FirstRunController(),
          update: (_, auth, firstRun) =>
              (firstRun ?? FirstRunController())..setUser(auth.user?.id),
        ),
        ChangeNotifierProxyProvider<AuthController, NutritionModeController>(
          create: (_) => NutritionModeController(),
          update: (_, auth, controller) =>
              (controller ?? NutritionModeController())..setUser(auth.user?.id),
        ),
        Provider<FightCampRepository>.value(value: fightRepo),
        ChangeNotifierProxyProvider<AuthController, FightCampController>(
          create: (_) => FightCampController(repository: fightRepo),
          update: (_, auth, controller) =>
              (controller ?? FightCampController(repository: fightRepo))
                ..setUser(auth.user?.id),
        ),
        ChangeNotifierProxyProvider2<AuthController, FightCampController,
            PlanController>(
          create: (context) =>
              planController ??
              PlanController(
                  log: context.read<AppState>(),
                  sync: context.read<SyncTracker>()),
          update: (context, auth, fightCamp, plan) => (plan ??
              PlanController(
                  log: context.read<AppState>(),
                  sync: context.read<SyncTracker>()))
            ..configure(
              userId: auth.user?.id,
              fight: fightCamp.camp,
              goal: auth.user?.goal ?? '',
              level: auth.user?.experienceLevel ?? '',
            ),
        ),
        ChangeNotifierProxyProvider<AuthController, EdgeFuelController>(
          create: (context) => EdgeFuelController(
              repository: fuelRepo, sync: context.read<SyncTracker>()),
          update: (context, auth, controller) {
            final edgeFuel = controller ??
                EdgeFuelController(
                    repository: fuelRepo, sync: context.read<SyncTracker>());
            edgeFuel.setUser(auth.user?.id);
            return edgeFuel;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Fighter Edge',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        color: Colors.black,
        locale: const Locale('en'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        builder: (context, child) => GlassPolicyHost(
          child: AppAccessibility.builder(context, child),
        ),
        home: home,
      ),
    ),
  );
}

/// The signed-in world as the app wires it.
Widget _worldApp(
  _World w,
  Widget home, {
  ReminderGateway? reminderGateway,
  CoachVoice? coachVoice,
}) =>
    _app(
      home,
      repo: w.repo,
      state: w.state,
      planController: w.plan,
      edgeFuelRepo: w.fuel,
      billingGateway: w.store,
      reminderGateway: reminderGateway,
      coachVoice: coachVoice,
    );

// --------------------------------------------------------------------------
// Capture plumbing
// --------------------------------------------------------------------------

final _manifest = <String, Map<String, String>>{};

Future<void> _loadFonts() async {
  final oswald = FontLoader('Oswald')
    ..addFont(rootBundle.load('assets/fonts/Oswald-Variable.ttf'));
  final barlow = FontLoader('Barlow')
    ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/barlow/Barlow-Bold.ttf'));
  final googleSans = FontLoader('GoogleSans')
    ..addFont(rootBundle.load('assets/fonts/GoogleSans-Medium-Latin.ttf'));
  final materialIcons = FontLoader('MaterialIcons')
    ..addFont(_loadMaterialIconsFont());
  final phosphorRegular = FontLoader('PhosphorRegular')
    ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Regular.ttf'));
  final phosphorFill = FontLoader('PhosphorFill')
    ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Fill.ttf'));
  await Future.wait([
    oswald.load(),
    barlow.load(),
    googleSans.load(),
    materialIcons.load(),
    phosphorRegular.load(),
    phosphorFill.load(),
  ]);
}

Future<ByteData> _loadMaterialIconsFont() async {
  const relativeFontPaths = [
    'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    'bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  ];
  final candidates = [
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      for (final p in relativeFontPaths) [root, ...p.split('/')].join('/'),
    for (final p in relativeFontPaths) ['C:/src/flutter', p].join('/'),
  ];
  for (final candidate in candidates) {
    final file = File(candidate);
    if (file.existsSync()) {
      return ByteData.sublistView(await file.readAsBytes());
    }
  }
  throw StateError('Material Icons font not found.');
}

/// A 390x844 phone at 2x with a status bar and home indicator inset.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  const inset = FakeViewPadding(top: 94, bottom: 68);
  tester.view.padding = inset;
  tester.view.viewPadding = inset;
  addTearDown(tester.view.reset);
}

const _images = [
  'assets/images/login_background.webp',
  'assets/images/google_g.png',
  'assets/brand/logo_mark.png',
];

/// Mounts [app], loads the bundled images (they decode off the fake clock),
/// and lets entrance animations finish.
Future<void> _mount(WidgetTester tester, Widget app,
    {bool settle = true}) async {
  await tester.pumpWidget(app);
  final context = tester.element(find.byType(Navigator).first);
  await tester.runAsync(() async {
    for (final path in _images) {
      await precacheImage(AssetImage(path), context);
    }
  });
  await tester.pump();
  if (settle) await _settle(tester);
}

/// Like pumpAndSettle, but a screen with an endless animation (a pulse, a
/// shimmer) is taken as it is after a few seconds instead of failing.
Future<void> _settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
  } on FlutterError {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  final target = finder.first;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _settle(tester);
}

/// Taps the first finder that matches (labels change between UI versions).
Future<void> _tapFirstOf(WidgetTester tester, List<Finder> finders) async {
  for (final f in finders) {
    if (f.evaluate().isNotEmpty) return _tap(tester, f);
  }
  throw StateError('None of ${finders.length} finders matched.');
}

Future<void> _snap(WidgetTester tester, String id, String title) async {
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_shotsDir)..createSync(recursive: true);
    File('${dir.path}/$id.png').writeAsBytesSync(data!.buffer.asUint8List());
    _manifest[id] = {'id': id, 'title': title, 'file': '$id.png'};
    final ordered = _manifest.keys.toList()..sort();
    File('${dir.path}/manifest.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ')
          .convert([for (final k in ordered) _manifest[k]]),
    );
  });
}

/// One screen = one test, so a failure leaves the others untouched.
void _shot(
  String id,
  String title,
  Future<void> Function(WidgetTester tester, Future<void> Function() snap) body,
) {
  testWidgets('$id $title', (tester) async {
    _phone(tester);
    await body(tester, () => _snap(tester, id, title));
    // Overflow and layout errors do not stop the capture; they are reported.
    Object? odd;
    while ((odd = tester.takeException()) != null) {
      final text = odd.toString().split('\n').first;
      // ignore: avoid_print
      print('[odd] $id: $text');
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  });
}

// --------------------------------------------------------------------------
// Step helpers (change the taps here when a flow changes)
// --------------------------------------------------------------------------

/// Signed-in, not onboarded, health consent not given yet: the first-run flow.
///
/// [firstFrameOnly] stops after the very first frame: the saved draft is read
/// asynchronously, so that frame is the bare loading state.
Future<_Fresh> _firstRun(
  WidgetTester tester, {
  bool firstFrameOnly = false,
}) async {
  final repo = await makeRepo(signedIn: true, healthConsent: false);
  final store = _store();
  final app = _app(const OnboardingScreen(), repo: repo, billingGateway: store);
  if (firstFrameOnly) {
    await tester.pumpWidget(app);
  } else {
    await _mount(tester, app);
    // A real sign-up has the store's plans loaded by the time the plan is
    // shown; a pre-made session does not, so ask for them here.
    await tester
        .element(find.byType(OnboardingScreen))
        .read<AuthController>()
        .loadBillingProducts();
    await tester.pump();
  }
  return _Fresh(repo, store);
}

class _Fresh {
  _Fresh(this.repo, this.store);
  final LocalAuthRepository repo;
  final FakeBillingGateway store;
}

/// Welcome page 1 is what [_firstRun] shows. Pages 2 and 3, then consent.
Future<void> _toConsent(WidgetTester tester) async {
  await _tap(tester, find.text('Continue'));
  await _tap(tester, find.text('Continue'));
  await _tap(tester, find.text('Build my plan'));
}

/// Agree to health-data use; the first question appears.
Future<void> _toGoal(WidgetTester tester) async {
  await _toConsent(tester);
  await _tap(tester, find.text('I agree'));
}

Future<void> _toBody(WidgetTester tester) async {
  await _toGoal(tester);
  await _tap(tester, find.text('Continue')); // camp goal
  await _tap(tester, find.text('Continue')); // nutrition goal
}

Future<void> _fillBody(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), '28');
  await tester.enterText(find.byType(TextField).at(1), '178');
  await tester.enterText(find.byType(TextField).at(2), '77.2');
  await tester.pump();
}

/// Body details filled in; the health check is showing.
Future<void> _toHealth(WidgetTester tester) async {
  await _toBody(tester);
  await _fillBody(tester);
  await _tap(tester, find.text('Continue')); // body
}

Future<void> _toPlanReady(WidgetTester tester) async {
  await _toHealth(tester);
  await _tap(tester, find.text('I reviewed every health question'));
  await _tap(tester, find.text('Continue')); // health check
  await _tap(tester, find.text('Continue')); // formula
  await _tap(tester, find.text('Continue')); // activity
  await _tap(tester, find.text('Continue')); // days
  await _tap(tester, find.text('Start my plan'));
}

Future<void> _tapTab(WidgetTester tester, String label) => _tap(
      tester,
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text(label),
      ),
    );

/// The Home shell on [tab] (null = Home).
Future<_World> _openShell(
  WidgetTester tester, {
  String? tab,
  _World? world,
  _Scenario scenario = _Scenario.established,
  bool trial = true,
  bool foodToday = true,
  EdgeFuelRepository? fuelRepo,
}) async {
  final w = world ??
      await _World.build(
        scenario: scenario,
        trial: trial,
        foodToday: foodToday,
        fuelRepo: fuelRepo,
      );
  await _mount(tester, _worldApp(w, const HomeShell()));
  if (tab != null) await _tapTab(tester, tab);
  return w;
}

/// Train tab with [section] chosen (Week, History, Drills, Reaction).
Future<_World> _openTrain(
  WidgetTester tester, {
  String? section,
  bool trial = true,
}) async {
  final w = await _openShell(tester, tab: 'Train', trial: trial);
  if (section != null && section != 'Week') {
    await _tap(tester, find.text(section));
  }
  return w;
}

/// A screen pushed over nothing, for a signed-in world.
Future<_World> _openScreen(
  WidgetTester tester,
  Widget Function(_World w) screen, {
  _Scenario scenario = _Scenario.established,
  bool trial = true,
  bool settle = true,
}) async {
  final w = await _World.build(scenario: scenario, trial: trial);
  await _mount(tester, _worldApp(w, screen(w)), settle: settle);
  return w;
}

ReactionDrillSpec _reactionSpec() =>
    ReactionDrillSpec.of(ReactionDiscipline.striking, ReactionLevel.beginner);

Future<void> _openReactionDrill(WidgetTester tester) async {
  final repo = await makeRepo(signedIn: true, onboarded: true);
  await _mount(
    tester,
    _app(
      ReactionDrillScreen(
          spec: _reactionSpec(), randomFactory: () => Random(3)),
      repo: repo,
    ),
    settle: false,
  );
}

/// Pump to the first live call of the drill: 3 s of "get in stance", then the
/// call cross-fade.
Future<void> _intoLiveRound(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(seconds: 6));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<_World> _openRoundTimer(
  WidgetTester tester,
  Clock clock,
) async {
  final w = await _World.build();
  await _mount(tester, _worldApp(w, RoundTimerScreen(clock: clock)));
  return w;
}

// --------------------------------------------------------------------------
// The screens
// --------------------------------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  // --- Auth ---------------------------------------------------------------

  _shot('s00_start', 'Start', (tester, snap) async {
    final repo = await makeRepo();
    await _mount(tester, _app(const AuthGate(), repo: repo));
    await snap();
  });

  _shot('s01_login', 'Login', (tester, snap) async {
    final repo = await makeRepo();
    await _mount(tester, _app(const LoginScreen(), repo: repo));
    await snap();
  });

  _shot('s02_signup', 'Sign up', (tester, snap) async {
    final repo = await makeRepo();
    await _mount(tester, _app(const SignupScreen(), repo: repo));
    await snap();
  });

  Future<LocalAuthRepository> unverifiedRepo() async {
    await makeRepo(); // resets the mocked preferences
    final repo = LocalAuthRepository(simulateEmailVerification: true);
    await repo.init();
    await repo.signUpWithEmail(
      email: testEmail,
      password: testPassword,
      displayName: testName,
    );
    return repo;
  }

  _shot('s03_verify_email', 'Verify email, waiting', (tester, snap) async {
    final repo = await unverifiedRepo();
    await _mount(tester, _app(const VerifyEmailScreen(), repo: repo),
        settle: false);
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  _shot('s04_email_confirmed', 'Email confirmed', (tester, snap) async {
    final repo = await unverifiedRepo();
    await _mount(tester, _app(const VerifyEmailScreen(), repo: repo),
        settle: false);
    await tester.pump();
    await repo.debugMarkEmailVerified();
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  // --- First-run setup ----------------------------------------------------

  _shot('s05_welcome', 'Welcome, page 1', (tester, snap) async {
    await _firstRun(tester);
    await snap();
  });

  _shot('s06_health_consent', 'Health data consent (new account)',
      (tester, snap) async {
    await _firstRun(tester);
    await _toConsent(tester);
    await snap();
  });

  _shot('s07_onboarding_goal', 'Onboarding, first question',
      (tester, snap) async {
    await _firstRun(tester);
    await _toGoal(tester);
    await snap();
  });

  _shot('s08_onboarding_body', 'Onboarding, your body', (tester, snap) async {
    await _firstRun(tester);
    await _toBody(tester);
    await _fillBody(tester);
    await _settle(tester);
    await snap();
  });

  _shot('s08b_onboarding_health', 'Onboarding, health check',
      (tester, snap) async {
    await _firstRun(tester);
    await _toHealth(tester);
    await _settle(tester);
    await snap();
  });

  // The saved draft restores a moment after the first frame; the first frame
  // is the bare loading state.
  _shot('s09_onboarding_loading', 'Onboarding, draft loading',
      (tester, snap) async {
    await _firstRun(tester, firstFrameOnly: true);
    // The very first frame, before any microtask: the draft read has not
    // returned yet, so this is the skeleton. (Any pump lets it finish.)
    await snap();
  });

  _shot('s10_plan_ready', 'Plan ready', (tester, snap) async {
    await _firstRun(tester);
    await _toPlanReady(tester);
    await snap();
  });

  // --- Paywall ------------------------------------------------------------

  _shot('s11_paywall_loading', 'Paywall, loading plans', (tester, snap) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    await _mount(
      tester,
      _app(const PaywallScreen(trigger: PaywallTrigger.planReady),
          repo: repo, billingGateway: _HangingBilling()),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  _shot('s12_paywall', 'Paywall, monthly + yearly with trial',
      (tester, snap) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    await _mount(
      tester,
      _app(const PaywallScreen(trigger: PaywallTrigger.planReady),
          repo: repo, billingGateway: _store()),
    );
    await snap();
  });

  // The new ending of the trial start: the paywall closed at once, setup
  // finished, and Home opens with the one-time Day 1 welcome.
  _shot('s13_day_one', 'Home, Day 1 welcome after the trial starts',
      (tester, snap) async {
    final w =
        await _World.build(scenario: _Scenario.firstWeek, foodToday: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fe_first_run.${w.uid}.dayOnePending', true);
    await _openShell(tester, world: w);
    await snap();
  });

  // --- Home and Train -----------------------------------------------------

  _shot('s14_home', 'Home, first week', (tester, snap) async {
    await _openShell(tester, scenario: _Scenario.firstWeek, foodToday: false);
    await snap();
  });

  _shot('s15_train_week', 'Train, Week', (tester, snap) async {
    await _openTrain(tester);
    await snap();
  });

  _shot('s16_session_player', 'Session player, not started',
      (tester, snap) async {
    await _openScreen(
      tester,
      (w) => SessionPlayerScreen(session: w.plan.todaySession!.session),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  _shot('s17_session_finish', 'Session player, finish sheet: effort',
      (tester, snap) async {
    await _openScreen(
      tester,
      (w) => SessionPlayerScreen(session: w.plan.todaySession!.session),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await _tap(tester, find.text('Finish'));
    await snap();
  });

  _shot('s17b_session_recap', 'Session player, finish sheet: recap',
      (tester, snap) async {
    await _openScreen(
      tester,
      (w) => SessionPlayerScreen(session: w.plan.todaySession!.session),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await _tap(tester, find.text('Finish'));
    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('session-finish-effort')),
        matching: find.text('8'),
      ),
    );
    await _tap(tester, find.byKey(const ValueKey('session-finish-save')));
    await snap();
  });

  _shot('s18_log_session', 'Train, log session sheet', (tester, snap) async {
    await _openTrain(tester);
    await _tapFirstOf(tester, [
      find.byKey(const ValueKey('primary-session-log')),
      find.text('Log session'),
    ]);
    await snap();
  });

  _shot('s19_drills', 'Train, Drills (free account)', (tester, snap) async {
    await _openTrain(tester, section: 'Drills', trial: false);
    await snap();
  });

  _shot('s19b_drills_path', 'Train, Drills with a path chosen',
      (tester, snap) async {
    await _openTrain(tester, section: 'Drills', trial: false);
    await _tap(tester, find.byKey(const ValueKey('choose-path-striking')));
    await snap();
  });

  _shot('s19c_drills_browse', 'Train, Drills with Browse by path open',
      (tester, snap) async {
    await _openTrain(tester, section: 'Drills', trial: false);
    await _tap(tester, find.byKey(const ValueKey('choose-path-striking')));
    final list = find
        .descendant(
          of: find.byType(DrillLibraryScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('drills-browse-toggle')), 200,
        scrollable: list);
    await _tap(tester, find.byKey(const ValueKey('drills-browse-toggle')));
    await tester
        .ensureVisible(find.byKey(const ValueKey('training-system-striking')));
    await tester.pump(const Duration(milliseconds: 400));
    await snap();
  });

  _shot('s34_drill_sheet', 'Drill detail sheet', (tester, snap) async {
    await _openTrain(tester, section: 'Drills', trial: false);
    final starter = DrillCatalog.all.firstWhere((d) => d.starter);
    final list = find
        .descendant(
          of: find.byType(DrillLibraryScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(find.text(starter.title), 200,
        scrollable: list);
    await _tap(tester, find.text(starter.title));
    await snap();
  });

  _shot('s20_reaction_picker', 'Train, Reaction picker', (tester, snap) async {
    await _openTrain(tester, section: 'Reaction');
    await snap();
  });

  _shot('s20b_reaction_change', 'Train, Reaction setup sheet',
      (tester, snap) async {
    await _openTrain(tester, section: 'Reaction');
    await _tap(tester, find.text('Change'));
    await snap();
  });

  _shot('s21_reaction_live', 'Reaction drill, live round',
      (tester, snap) async {
    await _openReactionDrill(tester);
    await _intoLiveRound(tester);
    await snap();
  });

  _shot('s22_reaction_finished', 'Reaction drill, finished',
      (tester, snap) async {
    await _openReactionDrill(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    // Three 1:00 rounds with two rests, to the last bell.
    await tester.pump(const Duration(seconds: 60));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 241));
    await tester.pump(const Duration(milliseconds: 400));
    await snap();
  });

  _shot('s23_round_timer', 'Round timer, idle', (tester, snap) async {
    var t = DateTime(2026, 12, 15, 18);
    await _openRoundTimer(tester, Clock(() => t));
    await snap();
  });

  _shot('s24_round_timer_done', 'Round timer, finished (standalone)',
      (tester, snap) async {
    var t = DateTime(2026, 12, 15, 18);
    await _openRoundTimer(tester, Clock(() => t));
    await tester.tap(find.text('Start'));
    await tester.pump();
    t = t.add(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  // --- Fuel ---------------------------------------------------------------

  _shot('s25_fuel_loading', 'Fuel, loading', (tester, snap) async {
    final w = await _World.build(fuelSetup: false, fuelRepo: _HangingFuel());
    await _mount(tester, _worldApp(w, const HomeShell()));
    await _tapTab(tester, 'Fuel');
    await tester.pump(const Duration(milliseconds: 500));
    await snap();
  });

  _shot('s26_fuel_today', 'Fuel, Today', (tester, snap) async {
    await _openShell(tester, tab: 'Fuel');
    await snap();
  });

  _shot('s27_manual_food', 'Manual food entry', (tester, snap) async {
    await _openShell(tester, tab: 'Fuel');
    await tester.runAsync(() => tester
        .element(find.byType(HomeShell))
        .read<FoodCatalogRepository>()
        .loadAll());
    await _tap(tester, find.byKey(const ValueKey('fuel-log-food')));
    await _tap(tester, find.text('Enter macros manually'));
    await snap();
  });

  _shot('s27b_manual_food_macros', 'Manual food entry, macros revealed',
      (tester, snap) async {
    await _openShell(tester, tab: 'Fuel');
    await tester.runAsync(() => tester
        .element(find.byType(HomeShell))
        .read<FoodCatalogRepository>()
        .loadAll());
    await _tap(tester, find.byKey(const ValueKey('fuel-log-food')));
    await _tap(tester, find.text('Enter macros manually'));
    await _tap(tester, find.text('Add protein, carbs and fat'));
    await snap();
  });

  _shot('s28_fuel_setup_body', 'Fuel setup, Body step', (tester, snap) async {
    final w = await _World.build(fuelSetup: false);
    await _mount(tester, _worldApp(w, const EdgeFuelSetupScreen()));
    await _tap(tester, find.text('Maintain'));
    await _tap(tester, find.text('Next'));
    await snap();
  });

  _shot('s28b_fuel_setup_health', 'Fuel setup, Health check step',
      (tester, snap) async {
    final w = await _World.build(fuelSetup: false);
    await _mount(tester, _worldApp(w, const EdgeFuelSetupScreen()));
    await _tap(tester, find.text('Maintain'));
    await _tap(tester, find.text('Next'));
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.enterText(find.byType(TextField).at(1), '180');
    await tester.enterText(find.byType(TextField).at(2), '80');
    await tester.pump();
    await _tap(tester, find.text('Prefer not to say'));
    await _tap(tester, find.text('Next'));
    await snap();
  });

  // --- Review, weight, fight ---------------------------------------------

  _shot('s29_weekly_review_loading', 'Weekly review, loading',
      (tester, snap) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    final data = _HangingData();
    final uid = repo.currentUser!.id;
    final state =
        AppState(dataRepository: data, clock: () => DateTime(2026, 12, 13, 20))
          ..setUser(uid);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: uid);
    await _mount(
      tester,
      _app(WeeklyReviewScreen(weekStart: DateTime.utc(2026, 12, 7)),
          repo: repo, state: state, planController: plan),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await snap();
  });

  _shot('s30_weekly_review', 'Weekly review', (tester, snap) async {
    await _openScreen(
      tester,
      (_) => WeeklyReviewScreen(weekStart: DateTime.utc(2026, 12, 7)),
      scenario: _Scenario.reviewWeek,
    );
    await snap();
  });

  _shot('s31_weight_tracker', 'Weight tracker', (tester, snap) async {
    await _openScreen(tester, (_) => const WeightTrackerScreen());
    await snap();
  });

  _shot('s32_add_weigh_in', 'Add weigh-in', (tester, snap) async {
    await _openScreen(tester, (_) => const WeightTrackerScreen());
    await _tap(tester, find.byKey(const ValueKey('weight-add')));
    await tester.enterText(find.byType(TextField).last, '77.6');
    await tester.pump();
    await snap();
  });

  _shot('s33_fight_setup', 'Fight setup', (tester, snap) async {
    await _openScreen(tester, (_) => const FightSetupScreen());
    await snap();
  });
}
