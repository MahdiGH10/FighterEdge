import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:fighter_edge/features/edge_fuel/data/open_food_facts_client.dart';

Map<String, dynamic> hit(String code, String name,
        {num kcal = 100, String brands = 'xx:acme'}) =>
    {
      'code': code,
      'product_name': name,
      'brands': [brands],
      'nutriments': {
        'energy-kcal_100g': kcal,
        'proteins_100g': 5,
        'carbohydrates_100g': 10,
        'fat_100g': 2,
      },
    };

http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  test('the User-Agent names the app and its website, with no personal data',
      () {
    expect(
        openFoodFactsUserAgent,
        matches(
            RegExp(r'^FighterEdge/\d+\.\d+\.\d+ \(\+https://[a-z0-9.-]+\)$')));
    expect(openFoodFactsUserAgent, isNot(contains('@')));
  });

  test('the User-Agent version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*(\d+\.\d+\.\d+)', multiLine: true)
        .firstMatch(pubspec)!
        .group(1);
    expect(openFoodFactsUserAgent, startsWith('FighterEdge/$version '));
  });

  group('search', () {
    test('asks the search service with the right headers and parameters',
        () async {
      late http.BaseRequest seen;
      final client = OpenFoodFactsClient(
        httpClient: MockClient((request) async {
          seen = request;
          return json({
            'hits': [hit('3017620422003', 'Hazelnut spread', kcal: 539)],
          });
        }),
      );

      final foods = await client.search('nutella', languageCode: 'en');

      expect(foods.single.id, 'off:3017620422003');
      expect(seen.url.host, 'search.openfoodfacts.org');
      expect(seen.url.path, '/search');
      expect(seen.url.queryParameters['q'], 'nutella');
      expect(seen.url.queryParameters['page_size'], '20');
      expect(seen.url.queryParameters['fields'], contains('product_name_de'));
      expect(seen.headers['User-Agent'], openFoodFactsUserAgent);
      // Nothing about the athlete goes with it.
      expect(seen.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('authorization')));
      expect(seen.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('cookie')));
    });

    test('searches the app language first, then English', () async {
      final asked = <String?>[];
      final client = OpenFoodFactsClient(
        httpClient: MockClient((r) async {
          asked.add(r.url.queryParameters['langs']);
          return json({'hits': []});
        }),
      );
      await client.search('haferflocken', languageCode: 'de');
      await client.search('oats', languageCode: 'en');
      expect(asked, ['de,en', 'en']);
    });

    test('drops unusable records and keeps the order', () async {
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) async => json({
              'hits': [
                hit('11111111', 'First'),
                hit('22222222', 'Impossible', kcal: 5000),
                {'code': '33333333', 'product_name': 'No nutrition'},
                hit('44444444', 'Last'),
              ],
            })),
      );
      final foods = await client.search('x1y');
      expect(foods.map((f) => f.name), ['First', 'Last']);
    });

    test('strips search syntax from what was typed', () async {
      late Uri url;
      final client = OpenFoodFactsClient(
        httpClient: MockClient((r) async {
          url = r.url;
          return json({'hits': []});
        }),
      );
      await client.search('skyr: "vanille" (AND) -x');
      expect(url.queryParameters['q'], 'skyr vanille AND x');
    });

    test('a query of only symbols asks nothing', () async {
      var calls = 0;
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) async {
          calls++;
          return json({'hits': []});
        }),
      );
      expect(await client.search('""()'), isEmpty);
      expect(calls, 0);
    });

    test('maps failures to named errors and never throws raw ones', () async {
      Future<OpenFoodFactsFailure> failureOf(
          Future<http.Response> Function(http.Request) handler) async {
        final client = OpenFoodFactsClient(httpClient: MockClient(handler));
        try {
          await client.search('abc');
        } on OpenFoodFactsException catch (e) {
          return e.failure;
        }
        fail('expected an exception');
      }

      expect(await failureOf((_) async => http.Response('', 503)),
          OpenFoodFactsFailure.server);
      expect(await failureOf((_) async => http.Response('<html>', 200)),
          OpenFoodFactsFailure.server);
      expect(await failureOf((_) async => json({'hits': 'nope'})),
          OpenFoodFactsFailure.server);
      expect(await failureOf((_) async => throw const SocketException('x')),
          OpenFoodFactsFailure.network);
      expect(await failureOf((_) async => throw http.ClientException('x')),
          OpenFoodFactsFailure.network);
      expect(await failureOf((_) async => http.Response('', 429)),
          OpenFoodFactsFailure.rateLimited);
    });

    test('times out instead of waiting forever', () async {
      final never = Completer<http.Response>();
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) => never.future),
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(
        client.search('abc'),
        throwsA(isA<OpenFoodFactsException>()
            .having((e) => e.failure, 'failure', OpenFoodFactsFailure.timeout)),
      );
    });

    test('keeps under the search budget without calling the network', () async {
      var calls = 0;
      var clock = DateTime(2026, 12, 16, 12);
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) async {
          calls++;
          return json({'hits': []});
        }),
        now: () => clock,
      );
      for (var i = 0; i < OpenFoodFactsClient.searchesPerMinute; i++) {
        await client.search('abc$i');
      }
      expect(calls, OpenFoodFactsClient.searchesPerMinute);

      await expectLater(
        client.search('one more'),
        throwsA(isA<OpenFoodFactsException>().having(
            (e) => e.failure, 'failure', OpenFoodFactsFailure.rateLimited)),
      );
      expect(calls, OpenFoodFactsClient.searchesPerMinute,
          reason: 'the refused search never left the phone');

      clock = clock.add(const Duration(seconds: 61));
      await client.search('after a minute');
      expect(calls, OpenFoodFactsClient.searchesPerMinute + 1);
    });

    test('a 429 stops all requests for a minute and nothing retries', () async {
      var calls = 0;
      var clock = DateTime(2026, 12, 16, 12);
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('', 429);
        }),
        now: () => clock,
      );
      for (var i = 0; i < 3; i++) {
        await expectLater(
            client.search('abc'), throwsA(isA<OpenFoodFactsException>()));
      }
      expect(calls, 1, reason: 'one request, then the cooldown');
      // Product reads wait out the same cooldown.
      await expectLater(client.productByBarcode('3017620422003'),
          throwsA(isA<OpenFoodFactsException>()));
      expect(calls, 1);

      clock = clock.add(OpenFoodFactsClient.rateLimitCooldown);
      await expectLater(
          client.search('abc'), throwsA(isA<OpenFoodFactsException>()));
      expect(calls, 2);
    });
  });

  group('productByBarcode', () {
    test('reads one product and uses the app language', () async {
      late Uri url;
      late Map<String, String> headers;
      final client = OpenFoodFactsClient(
        httpClient: MockClient((r) async {
          url = r.url;
          headers = r.headers;
          return json({
            'code': '3017620422003',
            'status': 1,
            'product': {
              ...hit('3017620422003', 'Hazelnut spread', kcal: 539),
              'product_name_de': 'Haselnusscreme',
              'brands': 'Ferrero, Nutella',
              'serving_quantity': 15,
            },
          });
        }),
      );

      final food =
          await client.productByBarcode('3017620422003', languageCode: 'de');

      expect(url.host, 'world.openfoodfacts.org');
      expect(url.path, '/api/v2/product/3017620422003');
      expect(url.queryParameters['fields'], contains('serving_quantity'));
      expect(headers['User-Agent'], openFoodFactsUserAgent);
      expect(food!.name, 'Haselnusscreme');
      expect(food.brand, 'Ferrero, Nutella');
      expect(food.servingGrams, 15);
    });

    test('not found is null, not an error', () async {
      for (final response in [
        http.Response('{"status":0,"status_verbose":"product not found"}', 404),
        json({'code': '1', 'status': 0}),
        json({'status': 1, 'product': hit('5555555', 'No energy', kcal: 9999)}),
      ]) {
        final client =
            OpenFoodFactsClient(httpClient: MockClient((_) async => response));
        expect(await client.productByBarcode('4008400402222'), isNull);
      }
    });

    test('a barcode that is not digits never reaches the network', () async {
      var calls = 0;
      final client = OpenFoodFactsClient(
        httpClient: MockClient((_) async {
          calls++;
          return json({});
        }),
      );
      expect(await client.productByBarcode('../etc/passwd'), isNull);
      expect(await client.productByBarcode('12'), isNull);
      expect(calls, 0);
    });

    test('a server error is an error, so the screen can say so', () async {
      final client = OpenFoodFactsClient(
          httpClient: MockClient((_) async => http.Response('', 500)));
      await expectLater(client.productByBarcode('4008400402222'),
          throwsA(isA<OpenFoodFactsException>()));
    });
  });
}
