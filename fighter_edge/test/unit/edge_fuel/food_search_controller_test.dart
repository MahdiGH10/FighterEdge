import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/edge_fuel/data/asset_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/data/combined_food_catalog_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/food_item.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/controllers/food_search_controller.dart';

FoodItem off(String barcode, String name) => FoodItem(
      id: 'off:$barcode',
      name: name,
      category: FoodCategory.other,
      kcalPer100g: 100,
      proteinPer100g: 5,
      carbsPer100g: 10,
      fatPer100g: 2,
      fibrePer100g: 0,
      source: 'Open Food Facts',
    );

class _Ask {
  final String query;
  final Completer<OnlineSearchResult> answer = Completer();
  bool cancelled = false;
  _Ask(this.query, Future<void>? cancel) {
    cancel?.whenComplete(() => cancelled = true);
  }
}

/// Answers only when the test says so.
class _FakeOnline implements OnlineFoodSearch {
  final asks = <_Ask>[];

  @override
  Future<OnlineSearchResult> searchOnline(String query,
      {required String languageCode, Future<void>? cancel}) {
    final ask = _Ask(query, cancel);
    asks.add(ask);
    return ask.answer.future;
  }

  @override
  Future<FoodItem?> lookupBarcode(String barcode,
          {required String languageCode}) async =>
      null;

  @override
  Future<void> remember(FoodItem food) async {}
}

void main() {
  final bundled = AssetFoodCatalogRepository(
    loadString: (path) => File(path).readAsString(),
  );

  // Real file IO for the first bundled load has to run outside the fake
  // clock, before anything asks for it; after that it is cached.
  Future<void> warm(WidgetTester tester) =>
      tester.runAsync(() => bundled.loadAll());

  Future<void> settle(WidgetTester tester, [int ms = 0]) =>
      tester.pump(Duration(milliseconds: ms));

  testWidgets('bundled results show at once; nothing is asked until the pause',
      (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);

    c.setQuery('banana');
    await settle(tester);

    expect(c.bundledResults.map((f) => f.name), contains('Banana, raw'));
    expect(c.status, OnlineSearchStatus.waiting);
    expect(online.asks, isEmpty);

    await tester.pump(const Duration(milliseconds: 499));
    expect(online.asks, isEmpty);
    await tester.pump(const Duration(milliseconds: 2));
    expect(online.asks.single.query, 'banana');
    expect(c.status, OnlineSearchStatus.loading);
    // The bundled list is still there while the network works.
    expect(c.bundledResults, isNotEmpty);

    online.asks.single.answer
        .complete(OnlineSearchResult([off('11111111', 'Banana chips')]));
    await tester.pump();
    expect(c.status, OnlineSearchStatus.ready);
    expect(c.onlineResults.single.name, 'Banana chips');
  });

  testWidgets('typing on restarts the pause: one request for a burst',
      (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);
    for (final text in ['ban', 'bana', 'banan', 'banana']) {
      c.setQuery(text);
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(online.asks, isEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    expect(online.asks.map((a) => a.query), ['banana']);
  });

  testWidgets('under three characters never asks the network', (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);

    c.setQuery('ba');
    await settle(tester, 2000);

    expect(online.asks, isEmpty);
    expect(c.status, OnlineSearchStatus.idle);
    expect(c.bundledResults, isNotEmpty);
  });

  testWidgets('a newer query cancels the one in flight and wins',
      (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);
    c.setQuery('banana');
    await tester.pump(const Duration(milliseconds: 600));
    final first = online.asks.single;
    c.setQuery('bananas');
    await tester.pump();
    expect(first.cancelled, isTrue);
    await tester.pump(const Duration(milliseconds: 600));
    final second = online.asks.last;

    // The old answer arrives late and is ignored.
    first.answer.complete(OnlineSearchResult([off('11111111', 'Old')]));
    await tester.pump();
    expect(c.onlineResults, isEmpty);

    second.answer.complete(OnlineSearchResult([off('22222222', 'New')]));
    await tester.pump();
    expect(c.onlineResults.single.name, 'New');
  });

  testWidgets('clearing the box cancels everything and empties the lists',
      (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);
    c.setQuery('banana');
    await tester.pump(const Duration(milliseconds: 600));
    c.setQuery('');
    await tester.pump();
    expect(online.asks.single.cancelled, isTrue);
    expect(c.status, OnlineSearchStatus.idle);
    expect(c.bundledResults, isEmpty);
  });

  testWidgets('a failure is a state; retry is the athlete\'s own tap, once',
      (tester) async {
    await warm(tester);
    final online = _FakeOnline();
    final c = FoodSearchController(
        bundled: bundled, online: online, languageCode: 'en');
    addTearDown(c.dispose);
    c.setQuery('banana');
    await tester.pump(const Duration(milliseconds: 600));
    online.asks.single.answer
        .complete(const OnlineSearchResult([], failed: true));
    await tester.pump(const Duration(seconds: 30));
    expect(c.status, OnlineSearchStatus.failed);
    expect(online.asks, hasLength(1), reason: 'no automatic retry');

    c.retry();
    expect(online.asks, hasLength(2));
    expect(c.status, OnlineSearchStatus.loading);
  });

  testWidgets('with no online source it is just the bundled search',
      (tester) async {
    await warm(tester);
    final c = FoodSearchController(bundled: bundled, languageCode: 'en');
    addTearDown(c.dispose);
    c.setQuery('banana');
    await settle(tester, 1000);
    expect(c.status, OnlineSearchStatus.idle);
    expect(c.bundledDone, isTrue);
  });
}
