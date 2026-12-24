import 'package:flutter/material.dart';

import '../theme/bout_sheet.dart';

/// Big words that must stay whole: set at the largest of [sizes] that fits
/// the width in [maxLines] lines, and smaller only when even one word would
/// not fit. It never cuts a word and never ends in an ellipsis.
///
/// With [capHeight] (in ems, one line only) the box is exactly as tall as the
/// letters, with the baseline on its bottom edge, so big type can be placed by
/// what is seen and not by its line box.
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
    required this.style,
    this.sizes,
    this.maxLines,
    this.scaler,
    this.textAlign,
    this.capHeight,
  }) : assert(capHeight == null || maxLines == 1);

  final String text;
  final TextStyle style;

  /// Largest first. Defaults to the size of [style].
  final List<double>? sizes;
  final int? maxLines;
  final TextScaler? scaler;
  final TextAlign? textAlign;
  final double? capHeight;

  /// The width of [text] on one line.
  static double widthOf(
    BuildContext context,
    String text,
    TextStyle style, {
    TextScaler? scaler,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler ?? MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final scaler = this.scaler ?? MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(builder: (context, constraints) {
      final fitted = _fit(context, base, scaler, constraints.maxWidth);
      final line = Text(
        text,
        style: fitted,
        textScaler: scaler,
        textAlign: textAlign,
        softWrap: maxLines != 1,
      );
      final cap = capHeight;
      if (cap == null) return line;
      final height = scaler.scale(fitted.fontSize!) * cap;
      return SizedBox(
        height: height,
        child: OverflowBox(
          alignment: AlignmentDirectional.topStart,
          minWidth: 0,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Baseline(
            baseline: height,
            baselineType: TextBaseline.alphabetic,
            child: line,
          ),
        ),
      );
    });
  }

  TextStyle _fit(
    BuildContext context,
    TextStyle base,
    TextScaler scaler,
    double width,
  ) {
    if (!width.isFinite) return base;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
    );
    try {
      var style = base;
      for (final size in sizes ?? [base.fontSize!]) {
        style = BoutType.resize(base, size);
        painter
          ..text = TextSpan(text: text, style: style)
          ..layout(maxWidth: width);
        final needed = maxLines == 1
            ? painter.maxIntrinsicWidth
            : painter.minIntrinsicWidth;
        final lines = painter.computeLineMetrics().length;
        if (needed <= width && (maxLines == null || lines <= maxLines!)) {
          return style;
        }
      }
      final needed =
          maxLines == 1 ? painter.maxIntrinsicWidth : painter.minIntrinsicWidth;
      if (needed <= width) return style;
      return BoutType.resize(style, style.fontSize! * width / (needed + 1));
    } finally {
      painter.dispose();
    }
  }
}
