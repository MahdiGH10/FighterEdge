import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/state/glass_policy_controller.dart';
import 'package:fighter_edge/state/locale_controller.dart';
import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/billing_gateway.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/controllers/auth_controller.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import 'package:fighter_edge/features/fight_camp/data/fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/data/in_memory_fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/presentation/fight_camp_controller.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/notifications/notification_controller.dart';
import 'package:fighter_edge/notifications/reminder_gateway.dart';
import 'package:fighter_edge/notifications/unavailable_reminder_gateway.dart';
import 'package:fighter_edge/observability/telemetry.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/state/first_run_controller.dart';
import 'package:fighter_edge/state/sync_tracker.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/privacy/data_consent.dart';

/// Shared test utilities. (No `_test.dart` suffix so the runner ignores it.)

const testEmail = 'ayoub@test.com';
const testPassword = 'secret1';
const testName = 'Ayoub';

/// Builds a fresh [LocalAuthRepository] backed by mocked SharedPreferences,
/// optionally already signed in (and optionally on the Pro plan).
///
/// A signed-in account has agreed to health-data use unless a test says
/// otherwise, like most real accounts past the first screen.
Future<LocalAuthRepository> makeRepo({
  bool signedIn = false,
  Plan plan = Plan.free,
  bool onboarded = false,
  bool healthConsent = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  final repo = LocalAuthRepository();
  await repo.init();
  if (signedIn) {
    await repo.signUpWithEmail(
      email: testEmail,
      password: testPassword,
      displayName: testName,
    );
    if (healthConsent) {
      await repo.setDataConsent(DataConsentPurpose.healthData, granted: true);
    }
    if (onboarded) {
      await repo.completeOnboarding(
        goal: 'Build fight-camp structure',
        experienceLevel: 'Intermediate',
        weeklyTrainingDays: 4,
        startingWeightKg: 77.2,
      );
    }
    if (plan == Plan.pro) {
      await repo.debugSetPlan(Plan.pro);
    }
  }
  return repo;
}

/// Wraps [home] with the app's providers and a MaterialApp for widget tests.
Widget wrapApp(
  Widget home, {
  required LocalAuthRepository repo,
  AppState? state,
  PlanController? planController,
  EdgeFuelRepository? edgeFuelRepo,
  FoodCatalogRepository? foodCatalogRepo,
  BarcodeScanner? barcodeScanner,
  RecipeCatalogRepository? recipeCatalogRepo,
  BillingGateway? billingGateway,
  ReminderGateway? reminderGateway,
  CoachVoice? coachVoice,
  Telemetry telemetry = const NoopTelemetry(),
  SyncTracker? sync,
  ConsentController? consent,
  FightCampRepository? fightCampRepo,
  bool refuelGuidance = false,
}) {
  final resolvedEdgeFuelRepo = edgeFuelRepo ?? InMemoryEdgeFuelRepository();
  final resolvedFightCampRepo = fightCampRepo ?? InMemoryFightCampRepository();
  // Widget tests have no asset bundle, so the catalogs default to reading the
  // real JSON off disk. Tests get the shipped content unless they pass a fake.
  final resolvedFoodCatalog = foodCatalogRepo ??
      AssetFoodCatalogRepository(
        loadString: (path) => File(path).readAsString(),
      );
  final resolvedRecipeCatalog = recipeCatalogRepo ??
      AssetRecipeCatalogRepository(
        foodCatalog: resolvedFoodCatalog,
        loadString: (path) => File(path).readAsString(),
      );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => AuthController(repo, billingGateway: billingGateway),
      ),
      if (sync case final sync?)
        ChangeNotifierProvider<SyncTracker>.value(value: sync)
      else
        ChangeNotifierProvider(create: (_) => SyncTracker()),
      ChangeNotifierProvider(create: (_) => state ?? AppState()),
      Provider<EdgeFuelRepository>.value(value: resolvedEdgeFuelRepo),
      Provider<FoodCatalogRepository>.value(value: resolvedFoodCatalog),
      Provider<BarcodeScanner>.value(
        value: barcodeScanner ?? const CameraBarcodeScanner(),
      ),
      Provider<RecipeCatalogRepository>.value(value: resolvedRecipeCatalog),
      Provider<ReminderGateway>.value(
        value: reminderGateway ?? const UnavailableReminderGateway(),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            NotificationController(gateway: context.read<ReminderGateway>())
              ..load(),
      ),
      Provider<CoachVoice>.value(value: coachVoice ?? const SilentCoachVoice()),
      ChangeNotifierProvider<ConsentController>(
        create: (_) =>
            consent ?? ConsentController.decided(ConsentChoices.none),
      ),
      Provider<Telemetry>.value(value: telemetry),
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
      Provider<FightCampRepository>.value(value: resolvedFightCampRepo),
      ChangeNotifierProxyProvider<AuthController, FightCampController>(
        create: (_) => FightCampController(
            repository: resolvedFightCampRepo, refuelGuidance: refuelGuidance),
        update: (_, auth, controller) => (controller ??
            FightCampController(
                repository: resolvedFightCampRepo,
                refuelGuidance: refuelGuidance))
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
            repository: resolvedEdgeFuelRepo,
            sync: context.read<SyncTracker>()),
        update: (context, auth, controller) {
          final edgeFuel = controller ??
              EdgeFuelController(
                  repository: resolvedEdgeFuelRepo,
                  sync: context.read<SyncTracker>());
          edgeFuel.setUser(auth.user?.id);
          return edgeFuel;
        },
      ),
    ],
    // Mirrors the app: the language switch in Settings has to actually
    // change the words on screen in tests too.
    child: Builder(
      builder: (context) => MaterialApp(
        locale: context.watch<LocaleController>().locale,
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        builder: (context, child) =>
            GlassPolicyHost(child: child ?? const SizedBox.shrink()),
        home: home,
      ),
    ),
  );
}

/// In-memory [ReminderGateway] for tests: reports as available, records what
/// it was asked to do, and never touches a real notifications plugin.
///
/// It models the OS closely enough to catch duplicates: [pending] is keyed by
/// id, so scheduling the same id twice leaves one notification, exactly as the
/// real plugin does.
class FakeReminderGateway implements ReminderGateway {
  FakeReminderGateway({this.permissionGranted = true, this.allowed = false});

  /// What the OS answers when asked for permission.
  bool permissionGranted;

  /// Whether the OS currently lets the app post. Starts false (never asked)
  /// unless a test says otherwise; a granted request turns it on.
  bool allowed;

  int permissionRequests = 0;
  int provisionalRequests = 0;

  /// The plan-owned notifications the OS holds, by id.
  final Map<int, ScheduledReminder> pending = {};
  int replaceCalls = 0;
  int cancelAllCalls = 0;

  /// Flip to false to model a platform without local notifications.
  bool available = true;

  final StreamController<NotificationTap> tapController =
      StreamController<NotificationTap>.broadcast();
  NotificationTap? launchTap;

  @override
  bool get isAvailable => available;

  @override
  Stream<NotificationTap> get taps => tapController.stream;

  @override
  Future<NotificationTap?> takeLaunchTap() async {
    final tap = launchTap;
    launchTap = null;
    return tap;
  }

  @override
  Future<bool> requestPermission({bool provisional = false}) async {
    permissionRequests++;
    if (provisional) provisionalRequests++;
    allowed = permissionGranted;
    return permissionGranted;
  }

  @override
  Future<bool> areNotificationsAllowed() async => allowed;

  @override
  Future<void> replaceScheduled(List<ScheduledReminder> reminders) async {
    replaceCalls++;
    pending
      ..clear()
      ..addEntries([for (final r in reminders) MapEntry(r.id, r)]);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    pending.clear();
  }

  /// Notifications shown immediately (pushes that arrived in the foreground).
  final List<({int id, String title, String body})> shown = [];

  @override
  Future<bool> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    shown.add((id: id, title: title, body: body));
    return true;
  }
}

/// One move of a live reaction-drill call, as the athlete reads it: the move
/// in capitals, led by its step number when it is part of a sequence
/// ("KICK CHECK", or "2  KICK CHECK").
Finder findDrillMove(String label) {
  final move = RegExp(r'^' + RegExp.escape(label.toUpperCase()) + r'$');
  return find.byWidgetPredicate(
    (w) => w is RichText && move.hasMatch(w.text.toPlainText()),
    description: 'drill move "$label"',
  );
}
