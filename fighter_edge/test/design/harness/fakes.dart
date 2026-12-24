import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fighter_edge/billing/billing_gateway.dart';
import 'package:fighter_edge/billing/fake_billing_gateway.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/asset_recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/combined_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_cache.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_client.dart';
import 'package:fighter_edge/features/edge_fuel/data/recipe_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_day.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_target.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/training_plan/data/stored_training_plan.dart';
import 'package:fighter_edge/models/training_log_entry.dart';
import 'package:fighter_edge/models/weight_entry.dart';
import 'package:fighter_edge/training/reaction/coach_voice.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Fake backends for the design renders. Everything here is made-up data and
// belongs in test/ only.

// --- Store -----------------------------------------------------------------

const _annualId = 'fighter_edge_pro_annual';
const _monthlyId = 'fighter_edge_pro_monthly';

FakeBillingGateway fakeStore({bool trial = true}) => FakeBillingGateway(
      products: [
        BillingProduct(
          id: _annualId,
          period: BillingProductPeriod.annual,
          priceString: r'$59.99',
          currencyCode: 'USD',
          price: 59.99,
          freeTrial: trial ? const BillingFreeTrial(days: 7) : null,
        ),
        BillingProduct(
          id: _monthlyId,
          period: BillingProductPeriod.monthly,
          priceString: r'$7.99',
          currencyCode: 'USD',
          price: 7.99,
          freeTrial: trial ? const BillingFreeTrial(days: 7) : null,
        ),
      ],
    );

/// A store that never answers: the paywall stays on "loading plans".
class HangingStore extends FakeBillingGateway {
  @override
  Future<List<BillingProduct>> loadProducts() =>
      Completer<List<BillingProduct>>().future;
}

// --- Reads that never arrive, or are refused -------------------------------

class HangingData extends InMemoryDataRepository {
  @override
  Stream<List<WeightEntry>> watchWeights(String userId) =>
      StreamController<List<WeightEntry>>().stream;

  @override
  Stream<List<TrainingLogEntry>> watchTrainingLog(String userId) =>
      StreamController<List<TrainingLogEntry>>().stream;
}

class FailingPlanData extends InMemoryDataRepository {
  @override
  Stream<StoredTrainingPlan?> watchTrainingPlan(String userId) =>
      Stream.error(StateError('read denied'));
}

class HangingFuel extends InMemoryEdgeFuelRepository {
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

class FailingFuel extends InMemoryEdgeFuelRepository {
  @override
  Stream<NutritionDay> watchNutritionDay(
    String userId,
    DateTime localDate, {
    NutritionTarget? targetSnapshot,
  }) =>
      Stream.error(StateError('read denied'));
}

// --- Food and recipe catalogues --------------------------------------------

/// Read synchronously: a real async file read never completes under the fake
/// clock of a widget test.
Future<String> readFile(String path) async => File(path).readAsStringSync();

FoodCatalogRepository bundledFoods() =>
    AssetFoodCatalogRepository(loadString: readFile);

/// The bundled foods plus a fake Open Food Facts behind [respond].
FoodCatalogRepository onlineFoods(
  Future<http.Response> Function(http.Request request) respond,
) =>
    CombinedFoodCatalogRepository(
      bundled: AssetFoodCatalogRepository(loadString: readFile),
      client: OpenFoodFactsClient(httpClient: MockClient(respond)),
      cache: OpenFoodFactsCache(),
    );

Map<String, dynamic> packagedFood(
  String code,
  String name, {
  num kcal = 100,
  String brand = 'xx:acme',
  Object? serving,
}) =>
    {
      'code': code,
      'product_name': name,
      'brands': [brand],
      if (serving != null) 'serving_quantity': serving,
      'nutriments': {
        'energy-kcal_100g': kcal,
        'proteins_100g': 20,
        'carbohydrates_100g': 10,
        'fat_100g': 4,
      },
    };

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Future<http.Response> offline(http.Request _) async =>
    throw const SocketException('offline');

Future<http.Response> neverAnswers(http.Request _) =>
    Completer<http.Response>().future;

RecipeCatalogRepository brokenRecipes() => AssetRecipeCatalogRepository(
      foodCatalog: bundledFoods(),
      loadString: (_) async => throw const FormatException('broken'),
    );

RecipeCatalogRepository hangingRecipes() => AssetRecipeCatalogRepository(
      foodCatalog: bundledFoods(),
      loadString: (_) => Completer<String>().future,
    );

// --- Devices ---------------------------------------------------------------

class FakeScanner implements BarcodeScanner {
  const FakeScanner(this.outcome);

  final ScanOutcome outcome;

  @override
  Future<ScanOutcome> scan(BuildContext context) async => outcome;
}

/// A voice that is available but makes no sound, so the screens show their
/// normal state and not the "no voice on this phone" note.
class QuietCoachVoice implements CoachVoice {
  const QuietCoachVoice();

  @override
  bool get isAvailable => true;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> say(String line) async {}

  @override
  Future<void> stop() async {}
}
