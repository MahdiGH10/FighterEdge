import 'models/food_enums.dart';
import 'models/food_item.dart';

/// Turns one Open Food Facts product record into a [FoodItem], or rejects it.
///
/// Pure Dart: the record arrives as already-decoded JSON and nothing here
/// touches the network, the clock or the platform. The HTTP side lives in
/// `data/open_food_facts_client.dart`.
///
/// Open Food Facts is edited by the public, so a record is only used when its
/// numbers are plausible. A product that fails any check is dropped rather
/// than repaired: a wrong calorie figure in a fighter's log is worse than a
/// product that is not listed.
class OpenFoodFactsMapper {
  OpenFoodFactsMapper._();

  /// Shown wherever a food's origin is named, and stored on the [FoodItem].
  static const sourceName = 'Open Food Facts';

  /// Ids of Open Food Facts foods are `off:<barcode>`, so they can never
  /// collide with a bundled id.
  static const idPrefix = 'off:';

  static const _kjPerKcal = 4.184;
  static const _maxKcalPer100g = 900.0;
  static const _maxGramsPer100g = 100.0;

  /// Protein + carbs + fat cannot exceed the mass they come from. A little
  /// headroom absorbs rounding in the source.
  static const _maxMacroSumPer100g = 105.0;

  /// Calories implied by the macros (4/4/9) may not exceed the stated energy
  /// by more than this. Loose on purpose: fibre and polyols make the stated
  /// figure legitimately lower than the macros suggest, and alcohol makes it
  /// legitimately higher. It only catches records whose numbers belong to
  /// different products.
  static const _impliedKcalSlack = 1.5;
  static const _impliedKcalAllowance = 20.0;

  static const _maxServingGrams = 1000.0;
  static const _maxNameLength = 100;
  static const _maxBrandLength = 60;

  /// The id for a barcode.
  static String idFor(String barcode) => '$idPrefix$barcode';

  /// A barcode as Open Food Facts files it: digits only, with 12-digit UPC-A
  /// codes padded to 13 digits. Null when [raw] is not a plausible barcode.
  static String? normalizeBarcode(String? raw) {
    final digits = (raw ?? '').trim();
    if (!RegExp(r'^\d{6,14}$').hasMatch(digits)) return null;
    return digits.length == 12 ? '0$digits' : digits;
  }

  /// Maps [product], or returns null if it is unusable.
  ///
  /// [languageCode] picks `product_name_<code>` before the generic
  /// `product_name`. [fallbackBarcode] is used when the record carries no
  /// `code` of its own (a lookup by barcode already knows it).
  static FoodItem? fromProduct(
    Map<String, dynamic> product, {
    String languageCode = 'en',
    String? fallbackBarcode,
  }) {
    final barcode = normalizeBarcode(_text(product['code'])) ??
        normalizeBarcode(fallbackBarcode);
    if (barcode == null) return null;

    final name = _name(product, languageCode);
    if (name == null) return null;

    final nutriments = product['nutriments'];
    if (nutriments is! Map) return null;

    final kcal = _kcal(nutriments);
    if (kcal == null || kcal < 0 || kcal > _maxKcalPer100g) return null;

    final protein = _perHundred(nutriments['proteins_100g']);
    final carbs = _perHundred(nutriments['carbohydrates_100g']);
    final fat = _perHundred(nutriments['fat_100g']);
    // A product with energy but none of the three macros is too thin to log.
    if (protein == null && carbs == null && fat == null) return null;
    for (final value in [protein, carbs, fat]) {
      if (value != null && (value < 0 || value > _maxGramsPer100g)) return null;
    }
    final p = protein ?? 0;
    final c = carbs ?? 0;
    final f = fat ?? 0;
    if (p + c + f > _maxMacroSumPer100g) return null;
    if (4 * p + 4 * c + 9 * f >
        kcal * _impliedKcalSlack + _impliedKcalAllowance) {
      return null;
    }

    final fibreRaw = _perHundred(nutriments['fiber_100g']);
    final fibre = fibreRaw != null && fibreRaw >= 0 && fibreRaw <= c + 0.5
        ? fibreRaw
        : 0.0;

    return FoodItem(
      id: idFor(barcode),
      name: name,
      category: FoodCategory.other,
      kcalPer100g: kcal,
      proteinPer100g: p,
      carbsPer100g: c,
      fatPer100g: f,
      fibrePer100g: fibre,
      source: sourceName,
      sourceRef: barcode,
      brand: _brand(product['brands']),
      servingGrams: _serving(product['serving_quantity']),
    );
  }

  static String? _name(Map<String, dynamic> product, String languageCode) {
    final lang = languageCode.trim().toLowerCase();
    for (final key in [
      if (lang.isNotEmpty) 'product_name_$lang',
      'product_name',
    ]) {
      final cleaned = _clean(_text(product[key]), _maxNameLength);
      if (cleaned != null) return cleaned;
    }
    return null;
  }

  /// `brands` is a comma-separated string from the product endpoint and a
  /// list of language-tagged tags (`xx:arla`) from search.
  static String? _brand(Object? raw) {
    final parts = <String>[];
    final Iterable<Object?> items =
        raw is List ? raw : (raw is String ? raw.split(',') : const []);
    for (final item in items) {
      var text = _text(item)?.trim() ?? '';
      text = text.replaceFirst(RegExp(r'^[a-z]{2,3}:'), '').trim();
      if (text.isEmpty) continue;
      if (parts.any((p) => p.toLowerCase() == text.toLowerCase())) continue;
      parts.add(text);
      if (parts.length == 2) break;
    }
    if (parts.isEmpty) return null;
    var joined = parts.join(', ');
    // Tags are lower-cased in the index; give them a capital to read as names.
    if (joined == joined.toLowerCase()) {
      joined = joined.replaceAllMapped(
        RegExp(r'(^|[\s-])([a-zà-ÿ])'),
        (m) => '${m[1]}${m[2]!.toUpperCase()}',
      );
    }
    return _clean(joined, _maxBrandLength);
  }

  static double? _kcal(Map<dynamic, dynamic> nutriments) {
    final kcal = _number(nutriments['energy-kcal_100g']);
    if (kcal != null) return kcal;
    final kj = _number(nutriments['energy-kj_100g']) ??
        _number(nutriments['energy_100g']);
    return kj == null ? null : kj / _kjPerKcal;
  }

  static double? _perHundred(Object? value) => _number(value);

  static double? _serving(Object? value) {
    final grams = _number(value);
    if (grams == null || grams <= 0 || grams > _maxServingGrams) return null;
    return grams;
  }

  static double? _number(Object? value) {
    final parsed = value is num
        ? value.toDouble()
        : (value is String ? double.tryParse(value.trim()) : null);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return parsed;
  }

  static String? _text(Object? value) => value is String ? value : null;

  static String? _clean(String? value, int maxLength) {
    if (value == null) return null;
    final collapsed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return null;
    return collapsed.length <= maxLength
        ? collapsed
        : collapsed.substring(0, maxLength).trimRight();
  }
}
