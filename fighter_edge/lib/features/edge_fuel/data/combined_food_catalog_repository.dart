import '../domain/models/food_item.dart';
import '../domain/open_food_facts_mapper.dart';
import 'food_catalog_repository.dart';
import 'open_food_facts_cache.dart';
import 'open_food_facts_client.dart';

String _key(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// What an online search found.
class OnlineSearchResult {
  /// Products to show below the bundled foods. May hold products the athlete
  /// used before when the network failed.
  final List<FoodItem> foods;

  /// The food database could not be reached (or refused us). Never blocks
  /// [foods]; the screen shows one quiet line.
  final bool failed;

  const OnlineSearchResult(this.foods, {this.failed = false});
}

/// The part of food search that needs the network: packaged products by name
/// or barcode. Separate from [FoodCatalogRepository] so recipe code, which
/// only ever needs the bundled foods, never sees it.
abstract interface class OnlineFoodSearch {
  /// Never throws: a failure is `failed: true` with whatever can be offered
  /// from the device. Completing [cancel] abandons the request.
  Future<OnlineSearchResult> searchOnline(
    String query, {
    required String languageCode,
    Future<void>? cancel,
  });

  /// The product for a scanned [barcode], or null when it is not listed.
  /// Throws [OpenFoodFactsException] when the database cannot be reached and
  /// the product is not already on the device.
  Future<FoodItem?> lookupBarcode(
    String barcode, {
    required String languageCode,
  });

  /// Keep a product the athlete picked, so it works offline next time.
  Future<void> remember(FoodItem food);
}

/// The bundled foods, plus Open Food Facts for everything packaged.
///
/// `search` and `loadAll` stay bundled and instant: the athlete always sees
/// the reviewed table first, and the network only adds to it
/// ([searchOnline]). `byId` also resolves `off:<barcode>` ids from what is
/// already on the device, never over the network.
class CombinedFoodCatalogRepository
    implements FoodCatalogRepository, OnlineFoodSearch {
  final FoodCatalogRepository _bundled;
  final OpenFoodFactsClient _client;
  final OpenFoodFactsCache _cache;

  CombinedFoodCatalogRepository({
    required FoodCatalogRepository bundled,
    required OpenFoodFactsClient client,
    OpenFoodFactsCache? cache,
  })  : _bundled = bundled,
        _client = client,
        _cache = cache ?? OpenFoodFactsCache();

  @override
  Future<List<FoodItem>> loadAll() => _bundled.loadAll();

  @override
  Future<List<FoodItem>> search(String query, {int limit = 50}) =>
      _bundled.search(query, limit: limit);

  @override
  Future<FoodItem?> byId(String id) async {
    if (!id.startsWith(OpenFoodFactsMapper.idPrefix)) return _bundled.byId(id);
    return _cache.sessionProduct(id) ?? await _cache.rememberedById(id);
  }

  @override
  Future<OnlineSearchResult> searchOnline(
    String query, {
    required String languageCode,
    Future<void>? cancel,
  }) async {
    final key = OpenFoodFactsCache.searchKey(query, languageCode);
    final cached = _cache.cachedSearch(key);
    if (cached != null) return OnlineSearchResult(cached);

    List<FoodItem> found;
    try {
      found = await _client.search(
        query,
        languageCode: languageCode,
        cancel: cancel,
      );
    } on OpenFoodFactsException catch (e) {
      // A cancelled request is not a failure: the athlete typed on.
      if (e.failure == OpenFoodFactsFailure.cancelled) {
        return const OnlineSearchResult([]);
      }
      final offline = await _cache.rememberedMatching(query);
      return OnlineSearchResult(await _withoutBundledTwins(offline),
          failed: true);
    }

    final foods = await _withoutBundledTwins(_dedupe(found));
    _cache.putSearch(key, foods);
    return OnlineSearchResult(foods);
  }

  @override
  Future<FoodItem?> lookupBarcode(
    String barcode, {
    required String languageCode,
  }) async {
    final code = OpenFoodFactsMapper.normalizeBarcode(barcode);
    if (code == null) return null;
    final id = OpenFoodFactsMapper.idFor(code);

    final known = _cache.sessionProduct(id) ?? await _cache.rememberedById(id);
    if (known != null) return known;

    final food = await _client.productByBarcode(
      code,
      languageCode: languageCode,
    );
    if (food != null) await _cache.remember(food);
    return food;
  }

  @override
  Future<void> remember(FoodItem food) {
    if (!food.id.startsWith(OpenFoodFactsMapper.idPrefix)) {
      return Future.value();
    }
    return _cache.remember(food);
  }

  /// One entry per product. The same product listed under two barcodes (or
  /// twice by the search) carries the same name, brand and energy.
  List<FoodItem> _dedupe(List<FoodItem> foods) {
    final seen = <String>{};
    final out = <FoodItem>[];
    for (final food in foods) {
      final twin = '${_key(food.name)}|'
          '${_key(food.brand ?? '')}|'
          '${food.kcalPer100g.round()}';
      if (seen.add(food.id) && seen.add(twin)) out.add(food);
    }
    return out;
  }

  /// A packaged product named exactly like a bundled food ("Banana, raw")
  /// would only repeat the reviewed entry already shown above it.
  Future<List<FoodItem>> _withoutBundledTwins(List<FoodItem> foods) async {
    if (foods.isEmpty) return foods;
    final bundled = {
      for (final food in await _bundled.loadAll()) _key(food.name),
    };
    return [
      for (final food in foods)
        if (!(food.brand == null && bundled.contains(_key(food.name)))) food,
    ];
  }
}
