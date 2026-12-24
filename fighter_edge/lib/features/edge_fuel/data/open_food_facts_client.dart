import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models/food_item.dart';
import '../domain/open_food_facts_mapper.dart';

/// Open Food Facts asks every client to say who it is: `AppName/Version
/// (contact)`. The contact is the app's public website, never a person.
///
/// Keep the version in step with `version:` in pubspec.yaml (a unit test
/// checks it).
const String openFoodFactsUserAgent =
    'FighterEdge/1.0.0 (+https://fighter-edge-app.web.app)';

/// Where the athlete can read about the database, for the attribution link.
final Uri openFoodFactsHomepage = Uri.parse('https://openfoodfacts.org');

enum OpenFoodFactsFailure {
  /// No connection, DNS failure, or the server dropped the request.
  network,

  /// No answer within [OpenFoodFactsClient.timeout].
  timeout,

  /// A 429, or our own per-minute budget ran out before asking.
  rateLimited,

  /// A 5xx, or a response that was not the JSON we expected.
  server,

  /// The request was cancelled because a newer one replaced it.
  cancelled,
}

class OpenFoodFactsException implements Exception {
  final OpenFoodFactsFailure failure;
  const OpenFoodFactsException(this.failure);

  @override
  String toString() => 'OpenFoodFactsException(${failure.name})';
}

/// Allows at most [max] events in any [window]. The caller supplies the time
/// so tests do not wait.
class _Budget {
  final int max;
  final Duration window;
  final DateTime Function() _now;
  final List<DateTime> _events = [];

  _Budget(this.max, this.window, this._now);

  bool tryTake() {
    final now = _now();
    _events.removeWhere((at) => now.difference(at) >= window);
    if (_events.length >= max) return false;
    _events.add(now);
    return true;
  }
}

/// Talks to Open Food Facts (free, no key) and nothing else.
///
/// Only two things ever go to Open Food Facts: the words typed in the search box
/// and a barcode. No account, device or meal data.
///
/// Open Food Facts documents about 10 searches and 100 product reads a minute
/// per user. This client keeps under both on its own: it spends a small
/// per-minute budget, refuses to ask again for a minute after a 429, and never
/// retries.
class OpenFoodFactsClient {
  /// Full-text search. `search.pl` now needs a signed-in account, so the
  /// documented search service is used instead.
  static final Uri _searchEndpoint =
      Uri.parse('https://search.openfoodfacts.org/search');
  static const _productHost = 'world.openfoodfacts.org';

  static const _fields = 'code,product_name,product_name_en,product_name_de,'
      'brands,nutriments,serving_quantity,serving_size';
  static const _searchFields = _fields;

  static const searchPageSize = 20;
  static const _maxQueryLength = 100;

  /// Under the documented 10 searches / 100 product reads per minute.
  static const searchesPerMinute = 8;
  static const productReadsPerMinute = 60;
  static const rateLimitCooldown = Duration(minutes: 1);

  final http.Client _http;
  final Duration timeout;
  final String userAgent;
  final DateTime Function() _now;
  late final _Budget _searches;
  late final _Budget _reads;
  DateTime? _blockedUntil;

  OpenFoodFactsClient({
    required http.Client httpClient,
    this.timeout = const Duration(seconds: 8),
    this.userAgent = openFoodFactsUserAgent,
    DateTime Function()? now,
  })  : _http = httpClient,
        _now = now ?? DateTime.now {
    _searches = _Budget(searchesPerMinute, const Duration(minutes: 1), _now);
    _reads = _Budget(productReadsPerMinute, const Duration(minutes: 1), _now);
  }

  /// Products matching [query], best match first, unusable records removed.
  ///
  /// Completing [cancel] abandons the request (the caller has typed on).
  /// Throws [OpenFoodFactsException]; an empty list means "asked, nothing
  /// usable".
  Future<List<FoodItem>> search(
    String query, {
    String languageCode = 'en',
    Future<void>? cancel,
  }) async {
    final words = _sanitize(query);
    if (words.isEmpty) return const [];
    _checkAllowed(_searches);

    final uri = _searchEndpoint.replace(queryParameters: {
      'q': words,
      // Without this the service searches English fields only: German names
      // are missed. The app language first, then English.
      'langs': languageCode == 'en' ? 'en' : '$languageCode,en',
      'page_size': '$searchPageSize',
      'fields': _searchFields,
    });
    final response = await _get(uri, cancel);
    if (response.statusCode != 200) throw _failureFor(response.statusCode);

    final hits = _decode(response)['hits'];
    if (hits is! List) {
      throw const OpenFoodFactsException(OpenFoodFactsFailure.server);
    }
    final out = <FoodItem>[];
    for (final hit in hits) {
      if (hit is! Map<String, dynamic>) continue;
      final food = OpenFoodFactsMapper.fromProduct(
        hit,
        languageCode: languageCode,
      );
      if (food != null) out.add(food);
    }
    return out;
  }

  /// The product for [barcode], or null when Open Food Facts does not know it
  /// (or knows it without usable nutrition).
  Future<FoodItem?> productByBarcode(
    String barcode, {
    String languageCode = 'en',
    Future<void>? cancel,
  }) async {
    final code = OpenFoodFactsMapper.normalizeBarcode(barcode);
    if (code == null) return null;
    _checkAllowed(_reads);

    final uri = Uri.https(_productHost, '/api/v2/product/$code', {
      'fields': _fields,
    });
    final response = await _get(uri, cancel);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) throw _failureFor(response.statusCode);

    final json = _decode(response);
    final product = json['product'];
    if (json['status'] == 0 || product is! Map<String, dynamic>) return null;
    return OpenFoodFactsMapper.fromProduct(
      product,
      languageCode: languageCode,
      fallbackBarcode: code,
    );
  }

  void _checkAllowed(_Budget budget) {
    final blocked = _blockedUntil;
    if (blocked != null) {
      if (_now().isBefore(blocked)) {
        throw const OpenFoodFactsException(OpenFoodFactsFailure.rateLimited);
      }
      _blockedUntil = null;
    }
    if (!budget.tryTake()) {
      throw const OpenFoodFactsException(OpenFoodFactsFailure.rateLimited);
    }
  }

  Future<http.Response> _get(Uri uri, Future<void>? cancel) async {
    final abort = Completer<void>();
    var cancelled = false;
    var timedOut = false;
    if (cancel != null) {
      unawaited(cancel.whenComplete(() {
        cancelled = true;
        if (!abort.isCompleted) abort.complete();
      }));
    }
    final timer = Timer(timeout, () {
      timedOut = true;
      if (!abort.isCompleted) abort.complete();
    });

    try {
      final request = http.AbortableRequest(
        'GET',
        uri,
        abortTrigger: abort.future,
      )..headers.addAll({
          'User-Agent': userAgent,
          'Accept': 'application/json',
        });
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const OpenFoodFactsException(OpenFoodFactsFailure.timeout);
    } on http.RequestAbortedException {
      throw OpenFoodFactsException(
        timedOut
            ? OpenFoodFactsFailure.timeout
            : OpenFoodFactsFailure.cancelled,
      );
    } on http.ClientException {
      throw OpenFoodFactsException(
        cancelled
            ? OpenFoodFactsFailure.cancelled
            : timedOut
                ? OpenFoodFactsFailure.timeout
                : OpenFoodFactsFailure.network,
      );
    } catch (_) {
      // SocketException, TLS errors and the like: all "can't reach it".
      throw const OpenFoodFactsException(OpenFoodFactsFailure.network);
    } finally {
      timer.cancel();
      if (!abort.isCompleted) abort.complete();
    }
  }

  OpenFoodFactsException _failureFor(int status) {
    if (status == 429) {
      _blockedUntil = _now().add(rateLimitCooldown);
      return const OpenFoodFactsException(OpenFoodFactsFailure.rateLimited);
    }
    return const OpenFoodFactsException(OpenFoodFactsFailure.server);
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Falls through to the failure below.
    }
    throw const OpenFoodFactsException(OpenFoodFactsFailure.server);
  }

  /// The search service reads `:`, quotes and brackets as query syntax. The
  /// athlete typed food words, so keep letters, digits and spaces.
  static String _sanitize(String query) {
    final cleaned = query
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.length <= _maxQueryLength
        ? cleaned
        : cleaned.substring(0, _maxQueryLength).trim();
  }
}
