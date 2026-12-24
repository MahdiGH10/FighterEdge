import 'package:flutter/widgets.dart';

import '../theme/mat_theme.dart';

/// The session clock: digits that stand on a baseline and never change width
/// while they run. Its box is exactly as tall as the digits.
class MatClock extends StatelessWidget {
  const MatClock({
    super.key,
    required this.seconds,
    required this.size,
    required this.maxWidth,
    required this.color,
    required this.label,
    this.secondsOnly = false,
  });

  final int seconds;

  /// Font size. Already sized to the width by the screen, so it does not
  /// follow the text scale again; it only shrinks if it would not fit.
  final double size;
  final double maxWidth;
  final Color color;

  /// What a screen reader says instead of the digits.
  final String label;

  /// The last ten seconds: one wide digit, no colon.
  final bool secondsOnly;

  /// `2:59`, and `10:00` from ten minutes.
  static String format(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final parts = secondsOnly
        ? [(text: '$seconds', style: MatType.lastSeconds)]
        : [
            (text: '${seconds ~/ 60}', style: MatType.clock),
            (text: ':', style: MatType.clockColon),
            (
              text: (seconds % 60).toString().padLeft(2, '0'),
              style: MatType.clock,
            ),
          ];
    double widthOf(({String text, TextStyle Function(double, Color) style}) p,
            double size) =>
        MatMeasure.width(context, p.text, p.style(size, color),
            scaler: TextScaler.noScaling);
    final bearing = secondsOnly ? MatType.lastBearing : MatType.digitBearing;
    final natural = parts.fold(0.0, (sum, p) => sum + widthOf(p, size)) -
        2 * bearing * size;
    final fitted = natural > maxWidth ? size * maxWidth / natural * .99 : size;
    final height = size * MatType.digitHeight;
    final baseline =
        MatMeasure.baseline(context, '0', parts.first.style(fitted, color));

    // The digits stand on the margin, not on the empty side of their box.
    var left = -fitted * bearing;
    final children = <Widget>[];
    for (final part in parts) {
      children.add(Positioned(
        left: left,
        top: height - baseline,
        child: Text(
          part.text,
          style: part.style(fitted, color),
          textScaler: TextScaler.noScaling,
          softWrap: false,
          overflow: TextOverflow.visible,
        ),
      ));
      left += widthOf(part, fitted);
    }
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Stack(clipBehavior: Clip.none, children: children),
      ),
    );
  }
}
