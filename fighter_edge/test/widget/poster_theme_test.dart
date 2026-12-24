import 'package:fighter_edge/theme/app_accessibility.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/theme/app_theme.dart';
import 'package:fighter_edge/theme/app_typography.dart';
import 'package:fighter_edge/theme/poster.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the poster theme promises every screen: the reader's own settings
/// (bold text, high contrast, reduced motion) reach it, and it is square and
/// flat.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final archivo = FontLoader('Archivo')
      ..addFont(rootBundle.load('assets/fonts/archivo/Archivo-Variable.ttf'));
    await archivo.load();
  });

  Future<BuildContext> pump(
    WidgetTester tester, {
    MediaQueryData media = const MediaQueryData(size: Size(390, 844)),
    Widget child = const SizedBox.shrink(),
  }) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: MediaQuery(
        data: media,
        child: Builder(builder: (context) {
          captured = context;
          return Align(alignment: Alignment.topLeft, child: child);
        }),
      ),
    ));
    return captured;
  }

  group('bold text', () {
    const word = 'Conditioning session';

    Future<double> width(WidgetTester tester, TextStyle style,
        {required bool bold}) async {
      await pump(
        tester,
        media: MediaQueryData(size: const Size(390, 844), boldText: bold),
        child: Text(word, softWrap: false, style: style),
      );
      return tester.getSize(find.text(word)).width;
    }

    for (final (name, style) in [
      ('body', AppType.body()),
      ('callout', AppType.callout(weight: FontWeight.w500)),
      ('row', PosterType.secondary()),
    ]) {
      testWidgets('$name text gets heavier', (tester) async {
        final normal = await width(tester, style, bold: false);
        final bold = await width(tester, style, bold: true);
        expect(bold, greaterThan(normal),
            reason: 'the wght axis follows the setting');
      });
    }

    for (final (name, style) in [
      ('largeTitle', AppType.largeTitle()),
      ('poster title', PosterType.title()),
    ]) {
      testWidgets('$name is already heavier and never gets lighter',
          (tester) async {
        final normal = await width(tester, style, bold: false);
        final bold = await width(tester, style, bold: true);
        expect(bold, normal);
      });
    }

    testWidgets('adjustStyle never lowers a weight', (tester) async {
      final context = await pump(tester,
          media: const MediaQueryData(size: Size(390, 844), boldText: true));
      for (final weight in FontWeight.values) {
        final adjusted = AppAccessibility.adjustStyle(
            context, TextStyle(fontWeight: weight));
        expect(adjusted.fontWeight!.value, greaterThanOrEqualTo(weight.value));
      }
    });
  });

  group('high contrast', () {
    testWidgets('secondary text and control edges become the text colour',
        (tester) async {
      final normal = PosterInk.of(await pump(tester));
      expect(normal.soft, isNot(normal.text));
      final high = PosterInk.of(await pump(tester,
          media:
              const MediaQueryData(size: Size(390, 844), highContrast: true)));
      expect(high.soft, high.text);
      expect(high.outline, high.text);
      expect(high.ground, normal.ground);
    });
  });

  group('one system', () {
    testWidgets('a sheet opened from a yellow screen is still ink',
        (tester) async {
      late PosterInk inside;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: PosterSheet(
          ink: PosterInk.up,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (sheet) {
                  inside = PosterInk.of(sheet);
                  return const SizedBox(height: 100);
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(inside.ground, PosterInk.wall.ground);
    });

    testWidgets('reduced motion switches every duration off', (tester) async {
      final metrics = PosterMetrics.of(await pump(tester,
          media: const MediaQueryData(
              size: Size(390, 844), disableAnimations: true)));
      expect(metrics.press, Duration.zero);
      expect(metrics.step, Duration.zero);
      expect(metrics.cut, Duration.zero);
    });

    testWidgets('a small phone gets the compact sizes', (tester) async {
      expect(PosterMetrics.of(await pump(tester)).compact, isFalse);
      final small = PosterMetrics.of(await pump(tester,
          media: const MediaQueryData(size: Size(360, 640))));
      expect(small.compact, isTrue);
      expect(small.title, lessThan(PosterMetrics.regular.title));
    });

    test('nothing is rounded, raised or blurred', () {
      for (final radius in [
        Radii.chip,
        Radii.button,
        Radii.card,
        Radii.hero,
      ]) {
        expect(radius, 0);
      }
      final theme = AppTheme.dark();
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.snackBarTheme.elevation, 0);
      expect(theme.bottomSheetTheme.elevation, 0);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Archivo');
    });
  });
}
