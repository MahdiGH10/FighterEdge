import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/combined_food_catalog_repository.dart';
import '../../data/food_catalog_repository.dart';
import '../../domain/models/food_item.dart';

/// Where the online half of a search stands.
enum OnlineSearchStatus {
  /// Nothing to ask: no online source, or fewer than [minOnlineChars] typed.
  idle,

  /// Waiting for the athlete to stop typing.
  waiting,

  /// The request is out.
  loading,

  /// Answered (possibly with nothing).
  ready,

  /// The food database could not be reached.
  failed,
}

/// Search for the add-food sheet: the bundled foods at once, Open Food Facts
/// after the typing pauses.
///
/// Keeps the network polite. Nothing is asked for under [minOnlineChars]
/// characters or before [debounce] of quiet; a newer query cancels the
/// request in flight and anything it returns is thrown away; results are
/// cached in the repository. A failure is a state, never a retry loop —
/// [retry] is the athlete's own tap.
class FoodSearchController extends ChangeNotifier {
  static const minOnlineChars = 3;
  static const bundledLimit = 30;

  final FoodCatalogRepository _bundled;
  final OnlineFoodSearch? _online;
  final String languageCode;
  final Duration debounce;

  String _query = '';
  List<FoodItem> _bundledResults = const [];
  List<FoodItem> _onlineResults = const [];
  OnlineSearchStatus _status = OnlineSearchStatus.idle;
  bool _bundledDone = false;

  Timer? _timer;
  Completer<void>? _cancel;
  int _generation = 0;
  bool _disposed = false;

  FoodSearchController({
    required FoodCatalogRepository bundled,
    OnlineFoodSearch? online,
    required this.languageCode,
    this.debounce = const Duration(milliseconds: 500),
  })  : _bundled = bundled,
        _online = online;

  String get query => _query;
  List<FoodItem> get bundledResults => _bundledResults;
  List<FoodItem> get onlineResults => _onlineResults;
  OnlineSearchStatus get status => _status;

  /// The bundled answer for the current query has arrived.
  bool get bundledDone => _bundledDone;

  bool get hasOnline => _online != null;

  void setQuery(String raw) {
    final next = raw.trim();
    if (next == _query) return;
    _query = next;
    _abandonOnline();
    final generation = ++_generation;

    _onlineResults = const [];
    if (next.isEmpty) {
      _bundledResults = const [];
      _bundledDone = false;
      _status = OnlineSearchStatus.idle;
      _notify();
      return;
    }

    _bundledDone = false;
    final online = _online;
    if (online != null && next.length >= minOnlineChars) {
      _status = OnlineSearchStatus.waiting;
      _timer = Timer(debounce, () => _askOnline(next, generation));
    } else {
      _status = OnlineSearchStatus.idle;
    }
    _notify();

    unawaited(_loadBundled(next, generation));
  }

  /// The athlete tapped "try again" after a failure.
  void retry() {
    if (_query.length < minOnlineChars || _online == null) return;
    if (_status != OnlineSearchStatus.failed) return;
    _abandonOnline();
    final generation = ++_generation;
    unawaited(_askOnline(_query, generation));
  }

  Future<void> _loadBundled(String query, int generation) async {
    final results = await _bundled.search(query, limit: bundledLimit);
    if (_disposed || generation != _generation) return;
    _bundledResults = results;
    _bundledDone = true;
    _notify();
  }

  Future<void> _askOnline(String query, int generation) async {
    final online = _online;
    if (online == null || _disposed || generation != _generation) return;
    final cancel = Completer<void>();
    _cancel = cancel;
    _status = OnlineSearchStatus.loading;
    _notify();

    OnlineSearchResult result;
    try {
      result = await online.searchOnline(
        query,
        languageCode: languageCode,
        cancel: cancel.future,
      );
    } catch (_) {
      result = const OnlineSearchResult([], failed: true);
    }
    if (_disposed || generation != _generation) return;
    _cancel = null;
    _onlineResults = result.foods;
    _status =
        result.failed ? OnlineSearchStatus.failed : OnlineSearchStatus.ready;
    _notify();
  }

  void _abandonOnline() {
    _timer?.cancel();
    _timer = null;
    final cancel = _cancel;
    _cancel = null;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _abandonOnline();
    super.dispose();
  }
}
