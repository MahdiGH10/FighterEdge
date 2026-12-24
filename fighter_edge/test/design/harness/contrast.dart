import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// A second opinion on text contrast.
///
/// Flutter's `textContrastGuideline` reads a 1x picture and takes the most
/// common colours as text and background. For small text on glass or a
/// gradient the letters are mostly blended edge pixels there, so it reports
/// two background shades: the nav labels measure 6.5:1 but are reported as
/// 1.6:1. This draws the screen at 4x, where strokes have a solid core, and
/// compares the core of the letters with the middle of what is behind them.
///
/// Returns one line per text below WCAG AA (4.5:1; 3:1 for large text).
Future<List<String>> lowContrastTexts(
    WidgetTester tester, RenderRepaintBoundary root) async {
  const scale = 4.0;
  late ByteData pixels;
  late int width, height;
  await tester.runAsync(() async {
    final image = await root.toImage(pixelRatio: scale);
    width = image.width;
    height = image.height;
    pixels = (await image.toByteData())!;
    image.dispose();
  });

  double luminance(int x, int y) {
    double channel(int offset) {
      final v = pixels.getUint8((y * width + x) * 4 + offset) / 255;
      return v <= .03928 ? v / 12.92 : pow((v + .055) / 1.055, 2.4).toDouble();
    }

    return .2126 * channel(0) + .7152 * channel(1) + .0722 * channel(2);
  }

  final screen = Offset.zero & Size(width / scale, height / scale);
  final low = <String>[];
  for (final element in find.byType(RichText).hitTestable().evaluate()) {
    final render = element.renderObject;
    if (render is! RenderParagraph || !render.hasSize) continue;
    final words = render.text.toPlainText().trim();
    // Icons are glyphs in a private range, not text.
    if (words.isEmpty || words.runes.every((r) => r >= 0xE000)) continue;
    if (_disabled(element) || _crossFading(element, words)) continue;
    final area = MatrixUtils.transformRect(
            render.getTransformTo(root), Offset.zero & render.size)
        .intersect(screen);
    if (area.width < 2 || area.height < 2) continue;

    final values = <double>[
      for (var y = (area.top * scale).ceil(); y < area.bottom * scale - 1; y++)
        for (var x = (area.left * scale).ceil();
            x < area.right * scale - 1;
            x++)
          luminance(x, y),
    ]..sort();
    if (values.length < 100) continue;
    // Letters cover well under half of their line box, so the median is the
    // background. The text is the extreme on the side that is further away.
    final behind = values[values.length ~/ 2];
    final light = _ratio(values[(values.length * .985).floor()], behind);
    final dark = _ratio(values[(values.length * .015).floor()], behind);
    final ratio = max(light, dark);

    final style = render.text.style;
    final size = render.textScaler.scale(style?.fontSize ?? 14);
    final bold = (style?.fontWeight ?? FontWeight.w400).value >= 700;
    final needed = size >= 24 || (bold && size >= 18.66) ? 3.0 : 4.5;
    if (ratio < needed) {
      low.add('"$words" ${ratio.toStringAsFixed(2)}:1, needs $needed:1');
    }
  }
  return low;
}

double _ratio(double a, double b) => (max(a, b) + .05) / (min(a, b) + .05);

/// WCAG leaves out the label of a control that is switched off.
bool _disabled(Element element) {
  var disabled = false;
  element.visitAncestorElements((e) {
    final w = e.widget;
    if (w is Semantics && w.properties.enabled == false ||
        w is ButtonStyleButton && !w.enabled) {
      disabled = true;
    }
    return !disabled && w is! Scaffold;
  });
  return disabled;
}

/// The large and the small title of a collapsing header cross-fade while it
/// scrolls: the same [words] twice, both half transparent. Neither is meant
/// to be read at that moment.
bool _crossFading(Element element, String words) {
  if (find.text(words).evaluate().length < 2) return false;
  var fading = false;
  element.visitAncestorElements((e) {
    if (e.widget case Opacity(:final opacity) when opacity < 1) fading = true;
    return !fading;
  });
  return fading;
}
