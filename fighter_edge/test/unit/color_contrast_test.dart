import 'dart:math' as math;
import 'dart:ui';

import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/theme/poster.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the contrast promises written into `app_colors.dart`.
///
/// Every token that file documents as "text-safe" must clear the WCAG AA 4.5:1
/// floor for normal-sized text against the lightest surface text actually sits
/// on. Doc comments drift; this does not.

/// WCAG relative luminance. Alpha is ignored — these are opaque foregrounds.
double _luminance(Color c) {
  double channel(double v) {
    final s = v; // already 0..1
    return s <= 0.03928
        ? s / 12.92
        : math.pow((s + 0.055) / 1.055, 2.4) as double;
  }

  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color fg, Color bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

const _inkSurfaces = <String, Color>{
  'background': AppColors.background,
  'backgroundRaised': AppColors.backgroundRaised,
  'surface': AppColors.surface,
  'surfaceAlt': AppColors.surfaceAlt,
  'surfaceElevated': AppColors.surfaceElevated,
};

void main() {
  // The lightest surface body text renders on. Passing here implies passing on
  // every darker surface in the ramp.
  const bg = AppColors.surfaceElevated;

  group('tokens documented text-safe clear WCAG AA (4.5:1)', () {
    const textSafe = <String, Color>{
      'accentText': AppColors.accentText,
      'textPrimary': AppColors.textPrimary,
      'textSecondary': AppColors.textSecondary,
      'primary': AppColors.primary,
      'primaryBright': AppColors.primaryBright,
      'emberSoft': AppColors.emberSoft,
      'textMuted': AppColors.textMuted,
      'positive': AppColors.positive,
      'warning': AppColors.warning,
      'negative': AppColors.negative,
      'premium': AppColors.premium,
      'protein': AppColors.protein,
      'carbs': AppColors.carbs,
      'fats': AppColors.fats,
    };

    textSafe.forEach((name, color) {
      test('$name on surfaceElevated', () {
        final ratio = _contrast(color, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$name measures ${ratio.toStringAsFixed(2)}:1, '
              'below the 4.5:1 AA floor it is documented to clear.',
        );
      });
    });
  });

  group('chart series are all readable as their own labels', () {
    test('every series colour clears AA on surfaceElevated', () {
      for (var i = 0; i < AppColors.chartSeries.length; i++) {
        final ratio = _contrast(AppColors.chartSeries[i], bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: 'chartSeries[$i] measures ${ratio.toStringAsFixed(2)}:1.',
        );
      }
    });

    test('adjacent series are distinguishable from each other', () {
      // Neighbouring series sit side by side in legends and stacked bars, so
      // they need separation from each other, not just from the background.
      for (var i = 1; i < AppColors.chartSeries.length; i++) {
        final ratio =
            _contrast(AppColors.chartSeries[i - 1], AppColors.chartSeries[i]);
        expect(
          ratio,
          greaterThan(1.2),
          reason: 'chartSeries[${i - 1}] and chartSeries[$i] are too close '
              '(${ratio.toStringAsFixed(2)}:1).',
        );
      }
    });
  });

  group('every pair printed on a sheet clears AA', () {
    const sheets = <String, PosterInk>{
      'up': PosterInk.up,
      'wall': PosterInk.wall,
      'work': PosterInk.work,
      'rest': PosterInk.rest,
      'paused': PosterInk.paused,
    };
    sheets.forEach((name, normal) {
      for (final (contrastName, ink) in [
        ('normal', normal),
        ('high', normal.highContrast)
      ]) {
        test('$name, $contrastName contrast', () {
          void readable(String pair, Color fg, Color bg, [double min = 4.5]) {
            final ratio = _contrast(fg, bg);
            expect(ratio, greaterThanOrEqualTo(min),
                reason: '$pair on $name is ${ratio.toStringAsFixed(2)}:1');
          }

          readable('text', ink.text, ink.ground);
          readable('display', ink.display, ink.ground);
          readable('soft', ink.soft, ink.ground);
          readable('ok', ink.ok, ink.ground);
          readable('alert', ink.alert, ink.ground);
          readable('button label', ink.onAction, ink.action);
          readable('pressed button label', ink.onAction, ink.actionPressed);
          // A selected block is the text colour with the ground as its label.
          readable('selected label', ink.ground, ink.text);
          // Parts of controls: 1.4.11 asks for 3:1.
          readable('control edge', ink.outline, ink.ground, 3);
          readable('button edge', ink.action, ink.ground, 3);
          readable('focus ring', ink.focus, ink.ground, 3);
          // Words stay readable on a surface while it is pressed.
          readable('text while pressed', ink.text,
              Color.alphaBlend(ink.pressed, ink.ground));
        });
      }
    });
  });

  group('documented non-text tokens stay honest', () {
    test('a hairline is NOT a control edge, which is why borderStrong exists',
        () {
      for (final surface in _inkSurfaces.values) {
        expect(_contrast(AppColors.border, surface), lessThan(3));
        expect(_contrast(AppColors.borderStrong, surface),
            greaterThanOrEqualTo(3));
      }
    });
  });

  group('roles point at the palette they document', () {
    test('surface ramp aliases are exact', () {
      expect(AppColors.textPrimary, PosterColors.white);
      expect(AppColors.textSecondary, PosterColors.softOnInk);
      expect(AppColors.textMuted, PosterColors.mutedOnInk);
      expect(AppColors.borderStrong, PosterColors.outline);
      expect(AppColors.border, PosterColors.hairline);
      expect(AppColors.surfaceElevated, PosterColors.paused);
      expect(AppColors.surfaceAlt, PosterColors.block);
      expect(AppColors.surface, PosterColors.raised);
      expect(AppColors.backgroundRaised, PosterColors.bar);
      expect(AppColors.background, PosterColors.ink);
    });

    test('there is one accent, and it is the poster stock', () {
      expect(AppColors.primary, PosterColors.poster);
      expect(AppColors.accentText, AppColors.primary);
      expect(AppColors.primaryFill, AppColors.primary);
      expect(AppColors.primaryBright, AppColors.primary);
      expect(AppColors.primaryDark, PosterColors.posterPressed);
    });

    test('nothing quiet, wrong, finished or Pro borrows the accent', () {
      for (final other in [
        AppColors.emberSoft,
        AppColors.premium,
        AppColors.warning,
        AppColors.negative,
        AppColors.positive,
        ...AppColors.chartSeries,
        ...AppColors.progressRamp.colors,
      ]) {
        expect(other, isNot(AppColors.primary));
      }
    });

    test('progress is one flat colour, not a ramp', () {
      expect(AppColors.progressRamp.colors.toSet(), {AppColors.textPrimary});
    });

    test('the ink ramp gets monotonically darker', () {
      const ramp = [
        AppColors.textPrimary,
        AppColors.premium,
        AppColors.textSecondary,
        AppColors.textMuted,
        AppColors.borderStrong,
        AppColors.border,
        AppColors.surfaceElevated,
        AppColors.surfaceAlt,
        AppColors.surface,
        AppColors.backgroundRaised,
        AppColors.background,
      ];
      for (var i = 1; i < ramp.length; i++) {
        expect(
          _luminance(ramp[i]),
          lessThan(_luminance(ramp[i - 1])),
          reason: 'ink ramp step $i is not darker than step ${i - 1}.',
        );
      }
    });

    test('the yellow ramp gets monotonically darker', () {
      const ramp = [
        PosterColors.poster,
        PosterColors.posterPressed,
        PosterColors.softOnPoster,
        PosterColors.ink,
      ];
      for (var i = 1; i < ramp.length; i++) {
        expect(
          _luminance(ramp[i]),
          lessThan(_luminance(ramp[i - 1])),
          reason: 'yellow ramp step $i is not darker than step ${i - 1}.',
        );
      }
    });

    test('a status colour is darker on yellow than on ink', () {
      expect(_luminance(PosterColors.okOnPoster),
          lessThan(_luminance(PosterColors.okOnInk)));
      expect(_luminance(PosterColors.alertOnPoster),
          lessThan(_luminance(PosterColors.alertOnInk)));
    });
  });

  group('text on the solid navigation and card surfaces', () {
    // The text roles, by name. The surfaces are opaque, so unlike the glass
    // they replace, every role is allowed on every one of them.
    const roles = <String, Color>{
      'Text': AppColors.textPrimary,
      'Text 2': AppColors.textSecondary,
      'Text 3': AppColors.textMuted,
      'Accent text': AppColors.accentText,
      'Eyebrow': AppColors.emberSoft,
      'Pro': AppColors.premium,
      'Done green': AppColors.positive,
      'Danger': AppColors.negative,
    };

    for (final kind in GlassKind.values) {
      roles.forEach((name, color) {
        test('$name on the ${kind.name} surface', () {
          final surface = GlassColors.solidFill(kind);
          expect(surface.a, 1, reason: 'the surface is opaque');
          expect(_contrast(color, surface), greaterThanOrEqualTo(4.5));
          expect(GlassColors.allowsText(kind, color), isTrue);
        });
      });
    }

    test('18px bold text may use a control edge colour, small text may not',
        () {
      for (final kind in GlassKind.values) {
        expect(GlassColors.allowsText(kind, AppColors.borderStrong), isFalse);
        expect(
          GlassColors.allowsText(kind, AppColors.borderStrong, largeBold: true),
          isTrue,
        );
      }
    });

    test('a hairline colour is refused even at 18px bold', () {
      for (final kind in GlassKind.values) {
        expect(GlassColors.allowsText(kind, AppColors.border, largeBold: true),
            isFalse);
        expect(GlassColors.allowsText(kind, AppColors.border), isFalse);
      }
    });

    test('text() hands back an allowed colour untouched', () {
      expect(GlassColors.text(GlassKind.hero, AppColors.emberSoft),
          AppColors.emberSoft);
      expect(
          GlassColors.text(GlassKind.hero, AppColors.borderStrong,
              largeBold: true),
          AppColors.borderStrong);
    });

    test('text() refuses a disallowed colour in debug builds', () {
      expect(
        () => GlassColors.text(GlassKind.hero, AppColors.border),
        throwsAssertionError,
      );
    });

    test('the label on the primary button fill, idle and pressed, clears AA',
        () {
      expect(_contrast(AppColors.onPrimary, AppColors.primaryFill),
          greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.onPrimary, AppColors.primary),
          greaterThanOrEqualTo(4.5));
      expect(_contrast(AppColors.onPrimary, AppColors.primaryDark),
          greaterThanOrEqualTo(4.5));
    });
  });
}
