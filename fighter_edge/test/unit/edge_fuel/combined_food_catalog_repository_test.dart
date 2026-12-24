import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/combined_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_cache.dart';
import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_client.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_item.dart';

Map<String, dynamic> hit(String code, String name,
        {num kcal = 100, String? brand = 'xx:acme'}) =>
    {
      'code': code,
      'product_name': name,
      if (brand != null) 'brands': [brand],
      'nutriments': {
        'energy-kcal_100g': kcal,
        'proteins_100g': 5,
        'carbohydrates_100g': 10,
        'fat_100g': 2,
      },
    };

http.Response searchResponse(List<Map<String, dynamic>> hits) =>
    http.Response(jsonEncode({'hits': hits}), 200,
        headers: {'content-type': 'application/json'});

FoodItem food(String barcode, String name) => FoodItem(
      id: 'off:$barcode',
      name: name,
      category: FoodCategory.other,
      kcalPer100g: 100,
      proteinPer100g: 5,
      carbsPer100g: 10,
      fatPer100g: 2,
      fibrePer100g: 0,
      source: 'Open Food Facts',
      sourceRef: barcode,
    );

void main() {
  late int calls;
  late http.Response Function(http.Request) respond;

  CombinedFoodCatalogRepository build({OpenFoodFactsCache? cache}) {
    return CombinedFoodCatalogRepository(
      bundled: AssetFoodCatalogRepository(
        loadString: (path) => File(path).readAsString(),
      ),
      client: OpenFoodFactsClient(
        httpClient: MockClient((request) async {
          calls++;
          return respond(request);
        }),
      ),
      cache: cache ?? OpenFoodFactsCache(),
    );
  }

  setUp(() {
    calls = 0;
    respond = (_) => searchResponse(const []);
    SharedPreferences.setMockInitialValues({});
  });

  test('bundled search and loadAll never touch the network', () async {
    final repo = build();
    expect((await repo.search('banana')).map((f) => f.name),
        contains('Banana, raw'));
    expect(await repo.loadAll(), isNotEmpty);
    expect(await repo.byId('does-not-exist'), isNull);
    expect(calls, 0);
  });

  test('online results are separate from the bundled ones and deduped',
      () async {
    respond = (_) => searchResponse([
          hit('11111111', 'Skyr natur', kcal: 62),
          hit('11111111', 'Skyr natur', kcal: 62), // same barcode twice
          hit('22222222', 'Skyr natur', kcal: 62), // same product, new barcode
          hit('33333333', 'Skyr vanille', kcal: 70),
          hit('44444444', 'Banana, raw', kcal: 89, brand: null),
          hit('55555555', 'Banana, raw', kcal: 89, brand: 'xx:dole'),
        ]);
    final repo = build();

    final result = await repo.searchOnline('skyr', languageCode: 'en');

    expect(result.failed, isFalse);
    expect(result.foods.map((f) => f.id), [
      'off:11111111',
      'off:33333333',
      // A brandless twin of a bundled food is dropped; a branded one stays.
      'off:55555555',
    ]);
  });

  test('the same search is answered from memory the second time', () async {
    respond = (_) => searchResponse([hit('11111111', 'Skyr natur')]);
    final repo = build();
    await repo.searchOnline('Skyr  ', languageCode: 'en');
    final again = await repo.searchOnline('skyr', languageCode: 'en');
    expect(again.foods, hasLength(1));
    expect(calls, 1);
    // Another language is another answer (the name differs).
    await repo.searchOnline('skyr', languageCode: 'de');
    expect(calls, 2);
  });

  test('offline: no throw, failed flag, and products used before still show',
      () async {
    final cache = OpenFoodFactsCache();
    await cache.remember(food('99999999', 'Skyr Erdbeere'));
    respond = (_) => throw const SocketException('offline');
    final repo = build(cache: cache);

    final result = await repo.searchOnline('skyr', languageCode: 'en');

    expect(result.failed, isTrue);
    expect(result.foods.map((f) => f.name), ['Skyr Erdbeere']);
  });

  test('offline with nothing remembered is an empty failed result', () async {
    respond = (_) => http.Response('', 503);
    final result = await build().searchOnline('skyr', languageCode: 'en');
    expect(result.failed, isTrue);
    expect(result.foods, isEmpty);
    expect(calls, 1, reason: 'no retry');
  });

  test('a cancelled search is quiet: no failure, no results', () async {
    final repo = CombinedFoodCatalogRepository(
      bundled: AssetFoodCatalogRepository(
        loadString: (path) => File(path).readAsString(),
      ),
      client: OpenFoodFactsClient(
        httpClient:
            MockClient((_) async => throw http.RequestAbortedException()),
      ),
    );
    final result = await repo.searchOnline('skyr', languageCode: 'en');
    expect(result.failed, isFalse);
    expect(result.foods, isEmpty);
  });

  group('barcode', () {
    test('looks a product up once, then keeps it on the device', () async {
      respond = (_) => http.Response(
          jsonEncode({
            'status': 1,
            'product': hit('4008400402222', 'Nutella', kcal: 539),
          }),
          200);
      final repo = build();

      final first =
          await repo.lookupBarcode('4008400402222', languageCode: 'en');
      expect(first!.name, 'Nutella');
      expect(calls, 1);

      // Offline next time, even in a new session: it was remembered.
      respond = (_) => throw const SocketException('offline');
      final second =
          await build().lookupBarcode('4008400402222', languageCode: 'en');
      expect(second!.id, 'off:4008400402222');
      expect(calls, 1, reason: 'served from the device');
      expect((await build().byId('off:4008400402222'))!.name, 'Nutella');
    });

    test('unknown barcode is null; unreachable database throws', () async {
      respond = (_) => http.Response('{"status":0}', 404);
      expect(await build().lookupBarcode('4008400402222', languageCode: 'en'),
          isNull);

      respond = (_) => throw const SocketException('offline');
      await expectLater(
        build().lookupBarcode('4008400402223', languageCode: 'en'),
        throwsA(isA<OpenFoodFactsException>()),
      );
    });

    test('byId for an Open Food Facts id never goes to the network', () async {
      expect(await build().byId('off:1234567890123'), isNull);
      expect(calls, 0);
    });
  });

  group('cache bounds', () {
    test('memory searches and products stop growing at their limits', () {
      final cache = OpenFoodFactsCache(searchCapacity: 3, productCapacity: 5);
      for (var i = 0; i < 10; i++) {
        cache.putSearch('en|q$i', [food('${1000000 + i}', 'Food $i')]);
      }
      expect(cache.searchCount, 3);
      expect(cache.productCount, 5);
      expect(cache.cachedSearch('en|q0'), isNull);
      expect(cache.cachedSearch('en|q9'), isNotNull);
    });

    test('a read keeps an entry alive (least recently used goes first)', () {
      final cache = OpenFoodFactsCache(searchCapacity: 2);
      cache.putSearch('a', [food('1000001', 'A')]);
      cache.putSearch('b', [food('1000002', 'B')]);
      cache.cachedSearch('a');
      cache.putSearch('c', [food('1000003', 'C')]);
      expect(cache.cachedSearch('a'), isNotNull);
      expect(cache.cachedSearch('b'), isNull);
    });

    test('the device keeps only the last few products, newest first', () async {
      final cache = OpenFoodFactsCache(rememberedCapacity: 3);
      for (var i = 0; i < 6; i++) {
        await cache.remember(food('${1000000 + i}', 'Food $i'));
      }
      await cache.remember(food('1000004', 'Food 4 again'));

      final fresh = OpenFoodFactsCache(rememberedCapacity: 3);
      final kept = await fresh.remembered();
      expect(kept.map((f) => f.name), ['Food 4 again', 'Food 5', 'Food 3']);

      final prefs = await SharedPreferences.getInstance();
      expect(
          (jsonDecode(prefs.getString(OpenFoodFactsCache.prefsKey)!) as List),
          hasLength(3));
    });

    test('a damaged saved cache is ignored', () async {
      SharedPreferences.setMockInitialValues(
          {OpenFoodFactsCache.prefsKey: '{not json'});
      expect(await OpenFoodFactsCache().remembered(), isEmpty);
    });

    test('saved products keep brand and serving', () async {
      await OpenFoodFactsCache().remember(food('1000001', 'Bar').copyWith(
        brand: 'Acme',
        servingGrams: 45,
      ));
      final back = (await OpenFoodFactsCache().remembered()).single;
      expect(back.brand, 'Acme');
      expect(back.servingGrams, 45);
      expect(back.source, 'Open Food Facts');
    });
  });
}
