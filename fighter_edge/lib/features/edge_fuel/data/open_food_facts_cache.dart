import 'dart:collection';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/food_item.dart';

/// A map that forgets its least recently used entry past [capacity].
class _Lru<K, V> {
  final int capacity;
  final LinkedHashMap<K, V> _map = LinkedHashMap();

  _Lru(this.capacity);

  V? get(K key) {
    final value = _map.remove(key);
    if (value != null) _map[key] = value;
    return value;
  }

  void put(K key, V value) {
    _map.remove(key);
    _map[key] = value;
    while (_map.length > capacity) {
      _map.remove(_map.keys.first);
    }
  }

  int get length => _map.length;
}

/// What Open Food Facts answered, kept so the same question is not asked twice
/// and a product the athlete already used works without a connection.
///
/// Two layers, both bounded:
/// - memory, for this session: recent searches and products;
/// - the device, for good: the last [maxRemembered] products the athlete
///   picked or scanned (public product data only, no personal data).
class OpenFoodFactsCache {
  static const prefsKey = 'off_recent_products_v1';

  static const maxSearches = 40;
  static const maxProducts = 300;
  static const maxRemembered = 30;

  final Future<SharedPreferences> Function() _prefs;
  final int _maxRemembered;
  final _Lru<String, List<FoodItem>> _searches;
  final _Lru<String, FoodItem> _products;

  List<FoodItem>? _remembered;

  OpenFoodFactsCache({
    Future<SharedPreferences> Function()? prefs,
    int searchCapacity = maxSearches,
    int productCapacity = maxProducts,
    int rememberedCapacity = maxRemembered,
  })  : _prefs = prefs ?? SharedPreferences.getInstance,
        _maxRemembered = rememberedCapacity,
        _searches = _Lru(searchCapacity),
        _products = _Lru(productCapacity);

  static String searchKey(String query, String languageCode) =>
      '$languageCode|${query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}';

  List<FoodItem>? cachedSearch(String key) => _searches.get(key);

  void putSearch(String key, List<FoodItem> items) {
    _searches.put(key, List.unmodifiable(items));
    for (final item in items) {
      _products.put(item.id, item);
    }
  }

  int get searchCount => _searches.length;
  int get productCount => _products.length;

  FoodItem? sessionProduct(String id) => _products.get(id);

  void putProduct(FoodItem item) => _products.put(item.id, item);

  /// Products the athlete used before, newest first.
  Future<List<FoodItem>> remembered() async {
    final cached = _remembered;
    if (cached != null) return cached;
    final loaded = <FoodItem>[];
    try {
      final raw = (await _prefs()).getString(prefsKey);
      final decoded = raw == null ? null : jsonDecode(raw);
      if (decoded is List) {
        for (final entry in decoded) {
          if (entry is Map<String, dynamic>) {
            loaded.add(FoodItem.fromJson(entry));
          }
        }
      }
    } catch (_) {
      // A damaged cache is only a cache: start empty.
    }
    return _remembered = loaded.take(_maxRemembered).toList();
  }

  Future<FoodItem?> rememberedById(String id) async {
    for (final item in await remembered()) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Puts [item] first, drops the oldest past the limit, and saves.
  Future<void> remember(FoodItem item) async {
    final list = [...await remembered()]
      ..removeWhere((existing) => existing.id == item.id)
      ..insert(0, item);
    final bounded = list.take(_maxRemembered).toList(growable: false);
    _remembered = bounded;
    _products.put(item.id, item);
    try {
      await (await _prefs()).setString(
        prefsKey,
        jsonEncode(bounded.map((f) => f.toJson()).toList()),
      );
    } catch (_) {
      // Not saved: it still works for this session.
    }
  }

  /// Remembered products whose name or brand contains [query]. The offline
  /// stand-in for a search.
  Future<List<FoodItem>> rememberedMatching(String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    return [
      for (final item in await remembered())
        if (item.name.toLowerCase().contains(needle) ||
            (item.brand ?? '').toLowerCase().contains(needle))
          item,
    ];
  }
}
