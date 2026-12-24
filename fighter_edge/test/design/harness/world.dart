import 'dart:convert';
import 'dart:math';

import 'package:fighter_edge/auth/local_auth_repository.dart';
import 'package:fighter_edge/billing/fake_billing_gateway.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/data/data_repository.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_log_entry.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/food_memory.dart';
import 'package:fighter_edge/features/fight_camp/data/in_memory_fight_camp_repository.dart';
import 'package:fighter_edge/features/fight_camp/domain/calendar.dart';
import 'package:fighter_edge/features/fight_camp/domain/fight_camp.dart';
import 'package:fighter_edge/features/fight_camp/domain/weight_cut_policy.dart';
import 'package:fighter_edge/features/training_plan/domain/models/discipline.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_labels.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/privacy/data_consent.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

const shotEmail = 'ayoub@test.com';
const shotPassword = 'secret1';
const shotName = 'Ayoub';
const longName = 'Maximilian-Alexander Schwarzenberger-Hohenlohe';

/// Where in a camp the fake athlete is.
enum Scenario {
  /// Day 1 of a brand-new plan: first-week checklist on, nothing logged yet.
  firstWeek,

  /// Mid-camp: last week mostly done, this week's second session is today.
  trainingDay,

  /// As [trainingDay], with today's session already logged.
  sessionDone,

  /// A day with nothing planned.
  restDay,

  /// Sunday evening after a week with 3 of 4 sessions done (review time).
  reviewWeek,

  /// Signed in and set up, but no training plan and nothing logged.
  empty,
}

/// Signs a fake athlete in (or not) on a clean phone.
///
/// Clears the fake preferences: call it before writing any.
Future<LocalAuthRepository> fakeAccount({
  bool signedIn = true,
  bool onboarded = true,
  bool healthConsent = true,
  bool simulateEmailVerification = false,
  String name = shotName,
  DateTime? startedOn,
}) async {
  SharedPreferences.setMockInitialValues({});
  final repo =
      LocalAuthRepository(simulateEmailVerification: simulateEmailVerification);
  await repo.init();
  if (!signedIn) return repo;
  await repo.signUpWithEmail(
    email: shotEmail,
    password: shotPassword,
    displayName: name,
  );
  await _backdate(startedOn ?? DateTime(2026, 12, 7));
  await repo.init();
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
  return repo;
}

/// The account starts with the plan, not on the day the test runs: Train
/// counts its weeks from here.
Future<void> _backdate(DateTime day) async {
  final prefs = await SharedPreferences.getInstance();
  final accounts =
      jsonDecode(prefs.getString('fe_accounts')!) as Map<String, dynamic>;
  for (final account in accounts.values) {
    (account['user'] as Map)['createdAt'] = day.toIso8601String();
  }
  await prefs.setString('fe_accounts', jsonEncode(accounts));
}

/// Everything a signed-in screen needs, built the way the app builds it but
/// with in-memory storage and a pinned day.
class World {
  World._({
    required this.repo,
    required this.data,
    required this.fuel,
    required this.fights,
    required this.state,
    required this.plan,
    required this.store,
    required _Now now,
  }) : _now = now;

  final LocalAuthRepository repo;
  final DataRepository data;
  final EdgeFuelRepository fuel;
  final InMemoryFightCampRepository fights;
  final AppState state;
  final PlanController plan;
  final FakeBillingGateway store;
  final _Now _now;

  DateTime get now => _now.value;
  String get uid => repo.currentUser!.id;

  /// [trial] true: a Pro trial is running. False: read-only, free account.
  static Future<World> build({
    Scenario scenario = Scenario.trainingDay,
    bool trial = true,
    bool fuelSetup = true,
    bool foodToday = true,
    bool weights = true,
    bool longText = false,
    bool simulateEmailVerification = false,
    DataRepository? data,
    EdgeFuelRepository? fuel,
    FakeBillingGateway? store,
    String lang = 'en',
  }) async {
    final repo = await fakeAccount(
      name: longText ? longName : shotName,
      simulateEmailVerification: simulateEmailVerification,
      startedOn: scenario == Scenario.firstWeek ? DateTime(2026, 12, 14) : null,
    );
    final uid = repo.currentUser!.id;
    if (trial) {
      await repo.debugSetPlan(
        Plan.pro,
        expiresAt: DateTime.now().add(const Duration(days: 5, hours: 2)),
        period: ProPeriod.trial,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (scenario == Scenario.firstWeek) {
      await prefs.setBool('fe_first_run.$uid.active', true);
    }

    final storage = data ?? InMemoryDataRepository();
    final now = _Now(scenario == Scenario.firstWeek
        ? DateTime(2026, 12, 14, 8, 30)
        : DateTime(2026, 12, 7, 9));
    final state = AppState(dataRepository: storage, clock: () => now.value)
      ..setUser(uid);
    final plan = PlanController(log: state, repository: storage)
      ..configure(userId: uid);
    if (scenario != Scenario.empty) {
      plan.startFresh(
        weeklyTrainingDays: 4,
        goal: 'Build fight-camp structure',
        level: 'Intermediate',
      );
    }
    final world = World._(
      repo: repo,
      data: storage,
      fuel: fuel ?? InMemoryEdgeFuelRepository(),
      fights: InMemoryFightCampRepository(),
      state: state,
      plan: plan,
      store: store ?? fakeStore(),
      now: now,
    );
    world._live(scenario, weights: weights, lang: lang);
    if (fuelSetup) {
      await world._seedFuel(
        foodToday: foodToday,
        longText: longText,
        reviewWeek: scenario == Scenario.reviewWeek,
      );
    }
    return world;
  }

  /// Trains and weighs in up to "today" of [scenario].
  void _live(Scenario scenario, {required bool weights, required String lang}) {
    final l = lookupL(Locale(lang));
    void finish(PlannedSession s, int rpe) {
      _now.value = DateTime(s.date.year, s.date.month, s.date.day, 18);
      plan.complete(s, title: PlanLabels.title(l, s), rpe: rpe);
    }

    void weigh(List<(int, double)> entries) {
      if (!weights) return;
      for (final (day, kg) in entries) {
        _now.value = DateTime(2026, 12, day, 7);
        state.addWeight(_now.value, kg);
      }
    }

    DateTime at(DateTime day, int hour, [int minute = 0]) =>
        DateTime(day.year, day.month, day.day, hour, minute);

    switch (scenario) {
      case Scenario.empty:
        _now.value = DateTime(2026, 12, 15, 17, 30);
      case Scenario.firstWeek:
        weigh([(10, 77.6), (14, 77.2)]);
        _now.value = DateTime(2026, 12, 14, 8, 30);
      case Scenario.trainingDay || Scenario.sessionDone || Scenario.restDay:
        final last = plan.currentWeek!.sessions.toList();
        for (var i = 0; i < min(3, last.length); i++) {
          finish(last[i], 7 + i % 2);
        }
        final week = plan.weekContaining(DateTime(2026, 12, 14))!;
        final sessions = week.sessions.toList();
        finish(sessions.first, 8);
        weigh([(1, 79.6), (4, 79.1), (8, 78.6), (11, 78.2), (14, 77.9)]);
        final today = sessions[1];
        if (scenario == Scenario.sessionDone) finish(today, 8);
        if (scenario == Scenario.restDay) {
          final planned = {for (final s in sessions) calendarDay(s.date)};
          var day = calendarDay(sessions.first.date);
          while (planned.contains(day)) {
            day = addDays(day, 1);
          }
          _now.value = at(day, 10);
        } else {
          _now.value =
              at(today.date, scenario == Scenario.sessionDone ? 20 : 17, 30);
        }
      case Scenario.reviewWeek:
        final week = plan.currentWeek!.sessions.toList();
        for (var i = 0; i < min(3, week.length); i++) {
          finish(week[i], 7 + i % 2);
        }
        weigh([(1, 79.6), (4, 79.1), (8, 78.6), (11, 78.2), (13, 77.9)]);
        _now.value = DateTime(2026, 12, 13, 20);
    }
  }

  /// Puts a fight on the calendar. The athlete weighs 77.9 kg today.
  Future<void> addFight({required int daysToWeighIn, required double limit}) =>
      fights.saveFight(
        uid,
        FightCamp.tryCreate(
          fightDate: addDays(now, daysToWeighIn + 1),
          weighInDate: addDays(now, daysToWeighIn),
          weightLimitKg: limit,
          category: CompetitionCategory.professional,
          campWeeks: 12,
        )!,
      );

  Future<void> _seedFuel({
    required bool foodToday,
    required bool longText,
    required bool reviewWeek,
  }) async {
    await fuel.saveProfileDraft(uid, fuelDraft);
    await fuel.saveTarget(uid, fuelTarget);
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
      // Fuel reads the real day, so the meals are logged on the real today.
      final t = DateTime.now();
      final day = mealDateKey(t);
      DateTime at(int h, int m) => DateTime(t.year, t.month, t.day, h, m);
      final memory = FoodMemory(uid);
      for (final meal in [
        entry(
            'shot-1',
            longText
                ? 'Overnight oats with banana, blueberries, peanut butter '
                    'and a spoon of honey'
                : 'Oats with banana',
            480,
            18,
            84,
            9,
            at(7, 40)),
        entry(
            'shot-2',
            longText
                ? 'Hähnchenbrustfilet mit Vollkornreis und '
                    'Mittelmeergemüsepfanne'
                : 'Chicken, rice and vegetables',
            720,
            52,
            85,
            14,
            at(12, 30)),
        entry('shot-3', 'Greek yogurt and berries', 210, 20, 24, 4, at(15, 10)),
        entry('shot-4', 'Whey shake', 160, 30, 5, 2, at(17, 5)),
      ]) {
        await fuel.upsertFoodEntry(uid, day, meal);
        memory.remember(meal);
      }
    }
    if (reviewWeek) {
      for (var d = 7; d <= 12; d++) {
        final at = DateTime(2026, 12, d);
        for (final (id, name, kcal, p, c, f, hour) in [
          ('a', 'Breakfast', 650, 35, 80, 18, 8),
          ('b', 'Lunch', 820, 55, 90, 22, 13),
          ('c', 'Dinner', 880, 60, 95, 24, 19),
        ]) {
          await fuel.upsertFoodEntry(
              uid,
              mealDateKey(at),
              entry('w$d-$id', name, kcal, p, c, f,
                  at.add(Duration(hours: hour))));
        }
      }
    }
  }
}

class _Now {
  _Now(this.value);
  DateTime value;
}

const fuelDraft = NutritionSetupDraft(
  confirmed: true,
  screeningStatus: NutritionScreeningStatus.completed,
  goal: NutritionGoal.maintain,
  ageYears: 28,
  heightCm: 178,
  currentWeightKg: 77.2,
  targetWeightKg: 75,
  equationProfile: EquationProfile.higherOffset,
  normalActivityLevel: ActivityLevel.moderate,
  weeklyTrainingDays: 4,
);

final fuelTarget = NutritionTarget(
  status: NutritionTargetStatus.success,
  policyVersion: 1,
  calculatedAt: DateTime(2026, 12, 7),
  targetCalories: 2450,
  proteinGrams: 165,
  carbGrams: 275,
  fatGrams: 70,
  estimatedRmrKcal: 1750,
  maintenanceRangeLowKcal: 2320,
  maintenanceRangeHighKcal: 2580,
  equationProfileUsed: EquationProfile.higherOffset,
  confidence: ConfidenceLabel.high,
);

/// Three 3-minute boxing rounds with a minute's rest: short enough to walk
/// through every state of the session player.
final guidedSession = PlannedSession(
  id: 'shot-guided',
  date: DateTime(2026, 12, 15),
  kind: SessionKind.skill,
  discipline: Discipline.boxing,
  intensity: Intensity.moderate,
  titleKey: 'tplGenericSkill',
  estimatedMinutes: 20,
  blocks: const [
    PlannedBlock(
      kind: BlockKind.drillRounds,
      rounds: 3,
      workSec: 180,
      restSec: 60,
      drillIds: ['jab', 'one_two', 'lead_hook'],
    ),
  ],
);

/// One block of [blocks] to play, for the states [guidedSession] does not have.
PlannedSession playedSession(List<PlannedBlock> blocks,
        {SessionKind kind = SessionKind.conditioning,
        Discipline? discipline = Discipline.mma,
        String titleKey = 'tplGenericConditioning'}) =>
    PlannedSession(
      id: 'shot-played',
      date: DateTime(2026, 12, 15),
      kind: kind,
      discipline: discipline,
      intensity: Intensity.hard,
      titleKey: titleKey,
      estimatedMinutes: 45,
      blocks: blocks,
    );

/// Rounds as the template set plans them.
const conditioningRounds = PlannedBlock(
  kind: BlockKind.conditioning,
  rounds: 6,
  workSec: 120,
  restSec: 60,
  cueKeys: ['cueIntervalSprawl', 'cueIntervalBag', 'cueIntervalShadow'],
);
const strengthCircuit = PlannedBlock(
  kind: BlockKind.strength,
  rounds: 12,
  workSec: 40,
  restSec: 20,
  cueKeys: ['cueStrengthRow', 'cueStrengthSplitSquat', 'cueStrengthHinge'],
);
const grapplingRounds = PlannedBlock(
  kind: BlockKind.drillRounds,
  rounds: 3,
  workSec: 180,
  restSec: 60,
  drillIds: ['closed_guard_posture', 'mount_escape', 'shrimp'],
);

/// A guest's setup answers, saved as if they had stopped at [step].
Map<String, dynamic> guestDraft({required int step, bool filled = true}) => {
      'showWelcome': false,
      'step': step,
      'campGoal': 'Build fight-camp structure',
      'nutritionGoal': 'maintain',
      'level': 'Intermediate',
      'days': 4,
      'activity': 'moderate',
      'equationProfile': 'higherOffset',
      'screeningStatus': step > 3 ? 'completed' : 'unanswered',
      'age': filled ? '28' : '',
      'height': filled ? '178' : '',
      'currentWeight': filled ? '77.2' : '',
      'targetWeight': '',
      'ready': false,
    };
