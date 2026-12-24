import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/combined_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_cache.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_client.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_log_entry.dart';
import 'package:fighter_edge/features/edge_fuel/domain/policies/nutrition_display_mode.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/barcode_scanner.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import 'package:fighter_edge/screens/nutrition_screen.dart';

import '../../helpers/test_harness.dart';

class _FakeScanner implements BarcodeScanner {
  ScanOutcome outcome;
  int scans = 0;

  /// When set, the "camera" stays open until the test completes it.
  Completer<ScanOutcome>? pending;
  _FakeScanner(this.outcome);

  @override
  Future<ScanOutcome> scan(BuildContext context) async {
    scans++;
    return pending == null ? outcome : await pending!.future;
  }
}

Map<String, dynamic> hit(String code, String name,
        {num kcal = 100, String brand = 'xx:acme', Object? serving}) =>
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

http.Response ok(Object body) => http.Response(jsonEncode(body), 200,
    headers: {'content-type': 'application/json'});

void main() {
  late List<Uri> requests;
  late Future<http.Response> Function(http.Request) respond;
  late _FakeScanner scanner;

  Future<void> pumpNutrition(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = CombinedFoodCatalogRepository(
      bundled: AssetFoodCatalogRepository(
        loadString: (path) => File(path).readAsString(),
      ),
      client: OpenFoodFactsClient(
        httpClient: MockClient((request) {
          requests.add(request.url);
          return respond(request);
        }),
      ),
      cache: OpenFoodFactsCache(),
    );
    final repo = await makeRepo(signedIn: true);
    await tester.pumpWidget(
      wrapApp(
        const Scaffold(body: NutritionScreen()),
        repo: repo,
        foodCatalogRepo: catalog,
        barcodeScanner: scanner,
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => tester
        .element(find.byType(NutritionScreen))
        .read<FoodCatalogRepository>()
        .loadAll());
  }

  EdgeFuelController fuel(WidgetTester tester) =>
      tester.element(find.byType(NutritionScreen)).read<EdgeFuelController>();

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('fuel-log-food')));
    await tester.pumpAndSettle();
  }

  Future<void> typeAndWait(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  setUp(() {
    requests = [];
    respond = (_) async => ok({'hits': []});
    scanner = _FakeScanner(const ScanCancelled());
  });

  testWidgets(
      'bundled foods show at once, Open Food Facts results follow with credit',
      (tester) async {
    respond = (_) async => ok({
          'hits': [
            hit('4008400402222', 'Banana chips', kcal: 519, brand: 'xx:acme'),
          ],
        });
    await pumpNutrition(tester);
    await openSheet(tester);

    await tester.enterText(find.byType(TextField), 'banana');
    await tester.pump();
    // Before the pause: the bundled food is there, the network untouched.
    expect(find.text('Banana, raw'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(requests.single.host, 'search.openfoodfacts.org');
    expect(find.text('Banana, raw'), findsOneWidget);
    expect(find.text('Packaged foods'), findsOneWidget);
    expect(find.text('Banana chips'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget, reason: 'brand under the name');
    expect(find.text('Food data from Open Food Facts (ODbL)'), findsOneWidget);
    // Bundled first, packaged below.
    expect(tester.getTopLeft(find.text('Banana, raw')).dy,
        lessThan(tester.getTopLeft(find.text('Banana chips')).dy));
  });

  testWidgets('offline: one quiet line, bundled results stay, no retry loop',
      (tester) async {
    respond = (_) async => throw const SocketException('offline');
    await pumpNutrition(tester);
    await openSheet(tester);

    await typeAndWait(tester, 'banana');

    expect(find.text("Couldn't reach the food database."), findsOneWidget);
    expect(find.text('Banana, raw'), findsOneWidget);
    expect(find.text('Food data from Open Food Facts (ODbL)'), findsNothing);
    await tester.pump(const Duration(seconds: 30));
    expect(requests, hasLength(1));

    // Only the athlete's own tap asks again.
    respond = (_) async => ok({
          'hits': [hit('4008400402222', 'Banana chips')]
        });
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
    expect(find.text('Banana chips'), findsOneWidget);
    expect(find.text("Couldn't reach the food database."), findsNothing);
  });

  testWidgets('a food nobody lists still says so and points to manual entry',
      (tester) async {
    await pumpNutrition(tester);
    await openSheet(tester);
    await typeAndWait(tester, 'zzzzzz');
    expect(find.text('Not in the food list yet'), findsOneWidget);
    expect(find.text('Enter macros manually'), findsOneWidget);
  });

  testWidgets(
      'logging a packaged food copies its nutrition, serving and source into '
      'the entry', (tester) async {
    respond = (_) async => ok({
          'hits': [
            hit('4008400402222', 'Protein bar',
                kcal: 400, brand: 'xx:acme', serving: 30),
          ],
        });
    await pumpNutrition(tester);
    await openSheet(tester);
    await typeAndWait(tester, 'protein bar');

    await tester.tap(find.text('Protein bar'));
    await tester.pumpAndSettle();

    expect(find.text('How much?'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);
    expect(find.text('Food data from Open Food Facts (ODbL)'), findsOneWidget);
    expect(find.textContaining('Check the pack for allergens'), findsOneWidget);
    // The pack's own serving is the starting amount: 30 g of 400 kcal.
    expect(find.text('1 serving (30 g)'), findsOneWidget);
    expect(find.text('120 kcal'), findsOneWidget);
    await tester.tap(find.text('2 servings (60 g)'));
    await tester.pumpAndSettle();
    expect(find.text('240 kcal'), findsOneWidget);

    await tester.tap(find.text('Add to today'));
    await tester.pumpAndSettle();

    final entry = fuel(tester).entries.single;
    expect(entry.source, FoodLogSource.openFoodFacts);
    expect(entry.name, 'Protein bar');
    expect(entry.notes, 'Acme · 2 servings (60 g)');
    expect(entry.calories, 240);
    expect(entry.proteinGrams, 12);
    expect(entry.carbGrams, 6);
    expect(entry.fatGrams, 2);
    // Only the typed words went out.
    expect(requests.single.queryParameters['q'], 'protein bar');
  });

  group('barcode', () {
    testWidgets('a scanned product goes to the same amount step',
        (tester) async {
      scanner = _FakeScanner(const ScanFound('4008400402222'));
      respond = (_) async => ok({
            'status': 1,
            'product': hit('4008400402222', 'Hazelnut spread', kcal: 539),
          });
      await pumpNutrition(tester);
      await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();

      expect(scanner.scans, 1);
      expect(requests.single.path, '/api/v2/product/4008400402222');
      expect(find.text('How much?'), findsOneWidget);
      expect(find.text('Hazelnut spread'), findsOneWidget);
      expect(
          find.text('Food data from Open Food Facts (ODbL)'), findsOneWidget);
      expect(find.text('539 kcal'), findsOneWidget, reason: '100 g default');
    });

    testWidgets('not found: a clear message, and search by name still works',
        (tester) async {
      scanner = _FakeScanner(const ScanFound('4008400402222'));
      respond = (_) async => http.Response('{"status":0}', 404);
      await pumpNutrition(tester);
      await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();

      expect(find.text("That barcode isn't listed"), findsOneWidget);
      expect(find.text('How much?'), findsNothing);

      await typeAndWait(tester, 'banana');
      expect(find.text("That barcode isn't listed"), findsNothing,
          reason: 'typing clears the message');
      expect(find.text('Banana, raw'), findsOneWidget);
    });

    testWidgets('database unreachable: says so, offers name search',
        (tester) async {
      scanner = _FakeScanner(const ScanFound('4008400402222'));
      respond = (_) async => throw const SocketException('offline');
      await pumpNutrition(tester);
      await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();

      expect(find.textContaining("Couldn't reach the food database"),
          findsOneWidget);
      expect(find.text('How much?'), findsNothing);
    });

    testWidgets('camera permission denied: explains, nothing else breaks',
        (tester) async {
      scanner = _FakeScanner(const ScanPermissionDenied());
      await pumpNutrition(tester);
      await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();

      expect(find.text('The camera is off'), findsOneWidget);
      expect(
          find.textContaining('You can still search by name'), findsOneWidget);
      expect(requests, isEmpty);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('The camera is off'), findsNothing);
    });

    testWidgets('closing the scanner leaves the sheet as it was',
        (tester) async {
      await pumpNutrition(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();
      expect(scanner.scans, 1);
      expect(find.text('Add to Today'), findsOneWidget);
      expect(requests, isEmpty);
    });

    testWidgets('a scanner with no camera says so', (tester) async {
      scanner = _FakeScanner(const ScanUnavailable());
      await pumpNutrition(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();
      expect(find.textContaining("can't scan barcodes"), findsOneWidget);
    });
  });

  testWidgets('a second tap while the camera is open is ignored',
      (tester) async {
    scanner.pending = Completer<ScanOutcome>();
    await pumpNutrition(tester);
    await openSheet(tester);

    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.pump();
    expect(scanner.scans, 1);

    // Once it closes, scanning works again.
    scanner.pending!.complete(const ScanCancelled());
    scanner.pending = null;
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.pumpAndSettle();
    expect(scanner.scans, 2);
  });

  testWidgets('typing during a barcode lookup drops the late result',
      (tester) async {
    final answer = Completer<http.Response>();
    scanner = _FakeScanner(const ScanFound('4008400402222'));
    respond = (request) => request.url.path.startsWith('/api/')
        ? answer.future
        : Future.value(ok({'hits': []}));
    await pumpNutrition(tester);
    await openSheet(tester);

    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.pump();
    expect(find.text('Looking up the product'), findsOneWidget);
    // A tap during the lookup is ignored too.
    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.pump();
    expect(scanner.scans, 1);

    await tester.enterText(find.byType(TextField), 'banana');
    await tester.pump();
    expect(find.text('Looking up the product'), findsNothing);

    answer.complete(ok({
      'status': 1,
      'product': hit('4008400402222', 'Hazelnut spread', kcal: 539),
    }));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('How much?'), findsNothing);
    expect(find.text('Banana, raw'), findsOneWidget);
  });

  testWidgets('with numbers hidden, no hint tells you to type macros',
      (tester) async {
    scanner = _FakeScanner(const ScanFound('4008400402222'));
    respond = (request) async => request.url.path.startsWith('/api/')
        ? http.Response('{"status":0}', 404)
        : ok({'hits': []});
    await pumpNutrition(tester);
    await tester
        .element(find.byType(NutritionScreen))
        .read<NutritionModeController>()
        .setMode(NutritionDisplayMode.hideNumbers);
    await tester.pumpAndSettle();
    await openSheet(tester);

    await tester.tap(find.byKey(const ValueKey('food-scan')));
    await tester.pumpAndSettle();
    expect(find.text('Search by name instead.'), findsOneWidget);
    expect(find.textContaining('enter the macros'), findsNothing);

    await typeAndWait(tester, 'zzzzzz');
    expect(find.text('Not in the food list yet'), findsOneWidget);
    expect(
        find.text('Try a simpler word ("rice", "chicken").'), findsOneWidget);
    expect(find.textContaining('enter the macros'), findsNothing);
  });

  group('small screen, large text', () {
    Future<void> small(WidgetTester tester) async {
      await pumpNutrition(tester);
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
    }

    testWidgets('results, error line and attribution fit without overflow',
        (tester) async {
      respond = (_) async => ok({
            'hits': [
              hit('4008400402222', 'Very long product name for a tiny phone',
                  brand: 'xx:an-equally-long-brand-name-here'),
            ],
          });
      await small(tester);
      await openSheet(tester);
      await typeAndWait(tester, 'long product');
      // Below the fold at this size: the list builds it when scrolled to.
      await tester.scrollUntilVisible(
        find.text('Food data from Open Food Facts (ODbL)'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(
          find.text('Food data from Open Food Facts (ODbL)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('scan notice and the error line fit', (tester) async {
      scanner = _FakeScanner(const ScanPermissionDenied());
      respond = (_) async => throw const SocketException('offline');
      await small(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('food-scan')));
      await tester.pumpAndSettle();
      await typeAndWait(tester, 'banana');
      expect(tester.takeException(), isNull);
    });

    testWidgets('the amount step for a packaged food fits', (tester) async {
      respond = (_) async => ok({
            'hits': [hit('4008400402222', 'Protein bar', serving: 30)],
          });
      await small(tester);
      await openSheet(tester);
      await typeAndWait(tester, 'protein bar');
      await tester.tap(find.text('Protein bar'));
      await tester.pumpAndSettle();
      expect(find.text('How much?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
