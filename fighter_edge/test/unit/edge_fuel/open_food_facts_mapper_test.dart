import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/features/edge_fuel/domain/open_food_facts_mapper.dart';

Map<String, dynamic> product({
  Map<String, dynamic>? nutriments,
  Map<String, dynamic>? extra,
}) =>
    {
      'code': '3017620422003',
      'product_name': 'Hazelnut spread',
      'brands': 'Ferrero, Nutella',
      'nutriments': nutriments ??
          {
            'energy-kcal_100g': 539,
            'proteins_100g': 6.3,
            'carbohydrates_100g': 57.5,
            'fat_100g': 30.9,
            'fiber_100g': 0,
          },
      ...?extra,
    };

void main() {
  group('OpenFoodFactsMapper.fromProduct', () {
    test('maps a normal product per 100 g', () {
      final food = OpenFoodFactsMapper.fromProduct(product())!;
      expect(food.id, 'off:3017620422003');
      expect(food.name, 'Hazelnut spread');
      expect(food.brand, 'Ferrero, Nutella');
      expect(food.kcalPer100g, 539);
      expect(food.proteinPer100g, 6.3);
      expect(food.carbsPer100g, 57.5);
      expect(food.fatPer100g, 30.9);
      expect(food.source, 'Open Food Facts');
      expect(food.sourceRef, '3017620422003');
      expect(food.servingGrams, isNull);
    });

    test('works out kcal from kJ when kcal is missing', () {
      final food = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kj_100g': 1000,
        'proteins_100g': 10,
        'carbohydrates_100g': 40,
        'fat_100g': 5,
      }))!;
      expect(food.kcalPer100g, closeTo(239.0, 0.1));
    });

    test('drops a product with no energy at all', () {
      expect(
        OpenFoodFactsMapper.fromProduct(product(nutriments: {
          'proteins_100g': 10,
          'carbohydrates_100g': 40,
          'fat_100g': 5,
        })),
        isNull,
      );
    });

    test('drops a product with energy but none of the three macros', () {
      expect(
        OpenFoodFactsMapper.fromProduct(
            product(nutriments: {'energy-kcal_100g': 120})),
        isNull,
      );
    });

    test('treats a single missing macro as zero', () {
      final food = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kcal_100g': 160,
        'proteins_100g': 40,
      }))!;
      expect(food.carbsPer100g, 0);
      expect(food.fatPer100g, 0);
    });

    test('drops impossible values', () {
      Map<String, dynamic> n(Map<String, dynamic> over) => {
            'energy-kcal_100g': 300,
            'proteins_100g': 10,
            'carbohydrates_100g': 40,
            'fat_100g': 5,
            ...over,
          };
      // kcal above 900 per 100 g (fat alone is 900).
      expect(
          OpenFoodFactsMapper.fromProduct(
              product(nutriments: n({'energy-kcal_100g': 901}))),
          isNull);
      // Negative energy.
      expect(
          OpenFoodFactsMapper.fromProduct(
              product(nutriments: n({'energy-kcal_100g': -5}))),
          isNull);
      // A macro above 100 g per 100 g.
      expect(
          OpenFoodFactsMapper.fromProduct(
              product(nutriments: n({'fat_100g': 120}))),
          isNull);
      // Macros that together outweigh the food.
      expect(
          OpenFoodFactsMapper.fromProduct(product(
              nutriments: n({
            'proteins_100g': 50,
            'carbohydrates_100g': 50,
            'fat_100g': 50,
            'energy-kcal_100g': 700,
          }))),
          isNull);
      // Energy that cannot belong to those macros.
      expect(
          OpenFoodFactsMapper.fromProduct(product(
              nutriments: n({
            'energy-kcal_100g': 10,
            'carbohydrates_100g': 60,
          }))),
          isNull);
    });

    test('accepts the edges: zero energy water, 900 kcal oil', () {
      final water = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kcal_100g': 0,
        'proteins_100g': 0,
        'carbohydrates_100g': 0,
        'fat_100g': 0,
      }));
      expect(water, isNotNull);
      final oil = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kcal_100g': 900,
        'proteins_100g': 0,
        'carbohydrates_100g': 0,
        'fat_100g': 100,
      }));
      expect(oil, isNotNull);
    });

    test('reads numbers that arrive as strings', () {
      final food = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kcal_100g': '250',
        'proteins_100g': '12.5',
        'carbohydrates_100g': '30',
        'fat_100g': '8',
      }))!;
      expect(food.kcalPer100g, 250);
      expect(food.proteinPer100g, 12.5);
    });

    test('prefers the app language name, then the generic name', () {
      final p = product(extra: {
        'product_name_de': 'Haselnusscreme',
        'product_name_en': 'Hazelnut cream',
      });
      expect(OpenFoodFactsMapper.fromProduct(p, languageCode: 'de')!.name,
          'Haselnusscreme');
      expect(OpenFoodFactsMapper.fromProduct(p, languageCode: 'en')!.name,
          'Hazelnut cream');
      expect(OpenFoodFactsMapper.fromProduct(p, languageCode: 'fr')!.name,
          'Hazelnut spread');
      final blankDe = product(extra: {'product_name_de': '   '});
      expect(OpenFoodFactsMapper.fromProduct(blankDe, languageCode: 'de')!.name,
          'Hazelnut spread');
    });

    test('drops a product with no name', () {
      expect(
          OpenFoodFactsMapper.fromProduct(
              product(extra: {'product_name': '  '})),
          isNull);
    });

    test('tidies names and brands from the search service', () {
      final food = OpenFoodFactsMapper.fromProduct(product(extra: {
        'product_name': '  Skyr   natur ',
        'brands': ['xx:wurzener', 'en:arla', 'xx:Wurzener'],
      }))!;
      expect(food.name, 'Skyr natur');
      expect(food.brand, 'Wurzener, Arla');
    });

    test('keeps a serving size as grams, ignoring nonsense', () {
      expect(
          OpenFoodFactsMapper.fromProduct(
                  product(extra: {'serving_quantity': 30.0}))!
              .servingGrams,
          30);
      expect(
          OpenFoodFactsMapper.fromProduct(
                  product(extra: {'serving_quantity': '45'}))!
              .servingGrams,
          45);
      for (final bad in [0, -3, 5000, 'a pinch', null]) {
        expect(
            OpenFoodFactsMapper.fromProduct(
                    product(extra: {'serving_quantity': bad}))!
                .servingGrams,
            isNull,
            reason: '$bad');
      }
    });

    test('uses the looked-up barcode when the record has no code', () {
      final p = product()..remove('code');
      expect(OpenFoodFactsMapper.fromProduct(p), isNull);
      expect(
          OpenFoodFactsMapper.fromProduct(p, fallbackBarcode: '4008400402222')!
              .id,
          'off:4008400402222');
    });

    test('ignores fibre that is larger than the carbs', () {
      final food = OpenFoodFactsMapper.fromProduct(product(nutriments: {
        'energy-kcal_100g': 200,
        'proteins_100g': 5,
        'carbohydrates_100g': 20,
        'fat_100g': 5,
        'fiber_100g': 60,
      }))!;
      expect(food.fibrePer100g, 0);
    });
  });

  group('normalizeBarcode', () {
    test('pads UPC-A to 13 digits and rejects non-barcodes', () {
      expect(OpenFoodFactsMapper.normalizeBarcode('062639356859'),
          '0062639356859');
      expect(OpenFoodFactsMapper.normalizeBarcode(' 4008400402222 '),
          '4008400402222');
      expect(OpenFoodFactsMapper.normalizeBarcode('40084004'), '40084004');
      for (final bad in ['', 'abc', '123', 'https://x.test/1234567', null]) {
        expect(OpenFoodFactsMapper.normalizeBarcode(bad), isNull,
            reason: '$bad');
      }
    });
  });
}
