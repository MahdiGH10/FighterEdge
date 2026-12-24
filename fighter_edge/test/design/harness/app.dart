import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/billing_gateway.dart';
import 'package:fighter_edge/controllers/auth_controller.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import 'package:fighter_edge/features/fight_camp/data/fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/data/in_memory_fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/presentation/fight_camp_controller.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/notifications/notification_controller.dart';
import 'package:fighter_edge/notifications/reminder_gateway.dart';
import 'package:fighter_edge/observability/telemetry.dart';
import 'package:fighter_edge/privacy/consent.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/state/first_run_controller.dart';
import 'package:fighter_edge/state/glass_policy_controller.dart';
import 'package:fighter_edge/state/locale_controller.dart';
import 'package:fighter_edge/state/sync_tracker.dart';
import 'package:fighter_edge/theme/app_accessibility.dart';
import 'package:fighter_edge/theme/app_theme.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../helpers/test_harness.dart' show FakeReminderGateway;
import 'fakes.dart';

/// [home] inside the app's providers, real theme and accessibility builder,
/// the way `FighterEdgeApp` wires them, on fake services.
///
/// It uses a plain Navigator: `AppNavigation` pushes the same pages without
/// the router, so a screen can be mounted alone.
Widget designApp(
  Widget home, {
  required LocalAuthRepository repo,
  required Locale locale,
  AppState? state,
  PlanController? plan,
  EdgeFuelRepository? fuel,
  FightCampRepository? fights,
  BillingGateway? store,
  FoodCatalogRepository? foods,
  RecipeCatalogRepository? recipes,
  BarcodeScanner scanner = const FakeScanner(ScanCancelled()),
  ReminderGateway? reminders,
  CoachVoice voice = const QuietCoachVoice(),
  ConsentController? consent,
}) {
  final fuelRepo = fuel ?? InMemoryEdgeFuelRepository();
  final fightRepo = fights ?? InMemoryFightCampRepository();
  final foodCatalog = foods ?? bundledFoods();
  final recipeCatalog = recipes ??
      AssetRecipeCatalogRepository(
          foodCatalog: foodCatalog, loadString: readFile);
  PlanController newPlan(BuildContext context) => PlanController(
      log: context.read<AppState>(), sync: context.read<SyncTracker>());
  EdgeFuelController newFuel(BuildContext context) => EdgeFuelController(
      repository: fuelRepo, sync: context.read<SyncTracker>());
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
          create: (_) => AuthController(repo, billingGateway: store)),
      ChangeNotifierProvider(create: (_) => SyncTracker()),
      ChangeNotifierProvider(create: (context) {
        final auth = context.read<AuthController>();
        return (state ?? AppState())..accessSource = () => auth.accessState;
      }),
      Provider<EdgeFuelRepository>.value(value: fuelRepo),
      Provider<FoodCatalogRepository>.value(value: foodCatalog),
      Provider<BarcodeScanner>.value(value: scanner),
      Provider<RecipeCatalogRepository>.value(value: recipeCatalog),
      Provider<ReminderGateway>.value(
          value: reminders ?? FakeReminderGateway(allowed: true)),
      ChangeNotifierProvider(
        create: (context) =>
            NotificationController(gateway: context.read<ReminderGateway>())
              ..load(),
      ),
      Provider<CoachVoice>.value(value: voice),
      ChangeNotifierProvider<ConsentController>(
        create: (_) =>
            consent ?? ConsentController.decided(ConsentChoices.none),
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
        update: (_, auth, mode) =>
            (mode ?? NutritionModeController())..setUser(auth.user?.id),
      ),
      Provider<FightCampRepository>.value(value: fightRepo),
      ChangeNotifierProxyProvider<AuthController, FightCampController>(
        create: (_) => FightCampController(repository: fightRepo),
        update: (_, auth, fights) =>
            (fights ?? FightCampController(repository: fightRepo))
              ..setUser(auth.user?.id),
      ),
      ChangeNotifierProxyProvider2<AuthController, FightCampController,
          PlanController>(
        create: (context) => plan ?? newPlan(context),
        update: (context, auth, fights, current) =>
            (current ?? newPlan(context))
              ..configure(
                userId: auth.user?.id,
                fight: fights.camp,
                goal: auth.user?.goal ?? '',
                level: auth.user?.experienceLevel ?? '',
              ),
      ),
      ChangeNotifierProxyProvider<AuthController, EdgeFuelController>(
        create: newFuel,
        update: (context, auth, current) =>
            (current ?? newFuel(context))..setUser(auth.user?.id),
      ),
    ],
    child: Builder(
      builder: (context) => MaterialApp(
        title: 'Fighter Edge',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        // The stored language wins, so the switch in Settings works here too.
        locale: context.watch<LocaleController>().locale ?? locale,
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
