import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app_accessibility.dart';

/// Tokens of the mat direction: the training floor seen from above. One
/// green ground, one pale mat, and red only for the last ten seconds.
class MatColors {
  MatColors._();

  /// The ground of the app.
  static const Color ground = Color(0xFF123A2E);

  /// Nav bar, Pause, and text on pale.
  static const Color deep = Color(0xFF0C2A21);

  /// The pale mat: text, work, the main action, and the ground of a rest.
  static const Color pale = Color(0xFFF0EFE4);

  /// A pale control while it is pressed, and mats that are gone in a rest.
  static const Color paleWorn = Color(0xFFD3DACB);

  /// Secondary text on [ground] and [deep] (7.4 and 9.1 to 1).
  static const Color soft = Color(0xFFB4CDBF);

  /// Warm-up, cool-down and other timed blocks; outlines of what is not
  /// chosen.
  static const Color light = Color(0xFF8FBBA4);

  /// A rest between two rounds, and the outline of what is still open.
  static const Color rest = Color(0xFF3F7F68);

  /// A mat whose time is gone.
  static const Color gone = Color(0xFF1D4D3E);

  /// Mats left, and secondary text, on the pale ground of a rest.
  static const Color restLeft = Color(0xFF2C6450);

  static const Color pausedGround = Color(0xFF2B3431);
  static const Color pausedLeft = Color(0xFF8E9994);
  static const Color pausedGone = Color(0xFF38423F);
  static const Color pausedSoft = Color(0xFFBAC3BF);

  /// The danger zone: the frame of the last ten seconds. Nothing else.
  static const Color danger = Color(0xFFD92F27);

  /// Always beside an icon and words.
  static const Color warning = Color(0xFFF2B84B);
  static const Color error = Color(0xFFFF9C8F);
}

/// The colours of one ground. The player flips between three of them.
enum MatField {
  floor(
    ground: MatColors.ground,
    ink: MatColors.pale,
    soft: MatColors.soft,
    matLeft: MatColors.pale,
    matGone: MatColors.gone,
  ),
  rest(
    ground: MatColors.pale,
    ink: MatColors.deep,
    soft: MatColors.restLeft,
    matLeft: MatColors.restLeft,
    matGone: MatColors.paleWorn,
  ),
  paused(
    ground: MatColors.pausedGround,
    ink: MatColors.pale,
    soft: MatColors.pausedSoft,
    matLeft: MatColors.pausedLeft,
    matGone: MatColors.pausedGone,
  );

  const MatField({
    required this.ground,
    required this.ink,
    required this.soft,
    required this.matLeft,
    required this.matGone,
  });

  final Color ground;

  /// Text, icons and outlines.
  final Color ink;
  final Color soft;
  final Color matLeft;
  final Color matGone;

  /// Status bar icons that can be read on [ground].
  SystemUiOverlayStyle get overlay => this == rest
      ? SystemUiOverlayStyle.dark
          .copyWith(statusBarColor: const Color(0x00000000))
      : SystemUiOverlayStyle.light
          .copyWith(statusBarColor: const Color(0x00000000));

  /// The field [context] stands on; the green floor when nothing says so.
  static MatField of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MatGround>()?.field ?? floor;
}

/// Paints a ground and tells the controls on it which one it is.
class MatGround extends InheritedWidget {
  MatGround({super.key, required this.field, required Widget child})
      : super(child: ColoredBox(color: field.ground, child: child));

  final MatField field;

  @override
  bool updateShouldNotify(MatGround oldWidget) => field != oldWidget.field;
}

/// Sizes of the mat direction.
class MatSizes {
  MatSizes._();

  /// Text and buttons keep this margin; the floor runs edge to edge.
  static const double margin = 24;

  /// Between two sections of a page.
  static const double section = 36;
  static const double radius = 4;

  /// The gap between two mats, in the ground colour.
  static const double seam = 3;
  static const double outline = 2;
  static const double heavyOutline = 3;

  static const double mainButton = 72;
  static const double outlinedButton = 56;
  static const double row = 56;
  static const double navBar = 56;

  /// Home's floor: ten minutes to a row.
  static const double floorRow = 37;
  static const double floorMax = 240;
  static const double floorMaxSmall = 132;
  static const double fightFloor = 117;
  static const double fightFloorSmall = 78;

  static const double campMat = 12;
  static const double weekMat = 39;
  static const double weekMatMin = 22;
  static const Size swatch = Size(24, 16);
  static const double swatchRest = 7;

  /// The session strip above the player's floor.
  static const double strip = 6;

  /// The danger zone round the screen, and the pale line inside it.
  static const double dangerFrame = 14;
  static const double dangerLine = 3;

  /// Below this height the phone is small: lower floors and controls.
  static const double smallScreen = 700;
}

class MatMotion {
  MatMotion._();

  /// One mat going dark.
  static const Duration matFade = Duration(milliseconds: 200);

  /// A new floor, laid row by row.
  static const Duration layFloor = Duration(milliseconds: 240);
  static const Duration layRow = Duration(milliseconds: 40);
}

/// Type of the mat direction. Anybody, blunt and square like the mats, for
/// titles, buttons and the clock; Barlow for everything that is read.
class MatType {
  MatType._();

  static const _weight = 800.0;

  static TextStyle _display(
    double size, {
    required double width,
    required Color color,
    double? line,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: 'Anybody',
        fontSize: size,
        fontWeight: FontWeight.w800,
        fontVariations: [
          const FontVariation('wght', _weight),
          FontVariation('wdth', width),
        ],
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        height: line == null ? 1 : line / size,
        letterSpacing: 0,
        color: color,
      );

  static TextStyle _reading(
    double size,
    double line,
    FontWeight weight,
    Color color,
  ) =>
      TextStyle(
        fontFamily: 'Barlow',
        fontSize: size,
        fontWeight: weight,
        height: line / size,
        letterSpacing: 0,
        color: color,
      );

  // --- Anybody ---------------------------------------------------------------

  /// Digits of the running clock. Tabular, so it never jumps; the colon takes
  /// [clockColon] and keeps its own narrow width.
  static TextStyle clock(double size, Color color) =>
      _display(size, width: 75, color: color, tabular: true);
  static TextStyle clockColon(double size, Color color) =>
      _display(size, width: 75, color: color);

  /// The one digit of the last ten seconds.
  static TextStyle lastSeconds(double size, Color color) =>
      _display(size, width: 125, color: color, tabular: true);

  /// Height of a digit, and the width of a digit and of the colon in the
  /// clock's cut, for a size of 1.
  static const double digitHeight = .681;
  static const double digitWidth = .525;
  static const double colonWidth = .222;

  /// Empty space left of a digit in the two cuts, for a size of 1.
  static const double digitBearing = .028;
  static const double lastBearing = .07;

  static TextStyle phase(double size, Color color) =>
      _display(size, width: 100, color: color, line: size * 1.1);

  static TextStyle drill(double size, Color color) =>
      _display(size, width: 85, color: color, line: size * 1.16);

  /// Page titles, largest first. A word that is too long for the line takes
  /// the next size instead of breaking.
  static const List<double> titleSizes = [30, 28, 27, 25, 22];
  static TextStyle title(double size, {Color color = MatColors.pale}) =>
      _display(size, width: 85, color: color, line: size * 1.2);

  static TextStyle section({Color color = MatColors.pale}) =>
      _display(20, width: 85, color: color, line: 26);

  static TextStyle count({Color color = MatColors.pale}) =>
      _display(72, width: 85, color: color, tabular: true);

  static TextStyle button({double size = 21, Color color = MatColors.deep}) =>
      _display(size, width: 85, color: color, line: size * 1.24);
  static TextStyle playerButton({Color color = MatColors.deep}) =>
      _display(26, width: 85, color: color, line: 32);

  // --- Barlow ----------------------------------------------------------------

  /// The corner's note in a rest: read at arm's length, breathing hard.
  static const double noteLarge = 26;
  static const double noteSmall = 21;
  static TextStyle note(double size, Color color) =>
      _reading(size, size * 1.19, FontWeight.w600, color);

  static TextStyle round(double size, Color color) =>
      _reading(size, size * 1.17, FontWeight.w600, color);

  static TextStyle statement({Color color = MatColors.pale}) =>
      _reading(18, 25, FontWeight.w500, color);

  static TextStyle row({Color color = MatColors.pale, bool strong = false}) =>
      _reading(18, 28, strong ? FontWeight.w600 : FontWeight.w500, color);

  /// Minutes in a list: they stand under each other.
  static TextStyle minutes({Color color = MatColors.pale}) =>
      row(color: color, strong: true)
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle body({Color color = MatColors.pale, bool strong = false}) =>
      _reading(17, 22, strong ? FontWeight.w600 : FontWeight.w500, color);

  static TextStyle secondary({Color color = MatColors.soft}) =>
      _reading(16, 20, FontWeight.w400, color);

  static TextStyle small({Color color = MatColors.pale, bool strong = true}) =>
      _reading(16, 20, strong ? FontWeight.w600 : FontWeight.w500, color);

  static TextStyle label({Color color = MatColors.soft}) =>
      _reading(13, 16, FontWeight.w700, color);

  static TextStyle nav({required Color color, required bool selected}) =>
      _reading(13, 16, selected ? FontWeight.w700 : FontWeight.w500, color);

  static TextStyle link(TextStyle style) => style.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: style.color,
        decorationThickness: 1.5,
      );
}

/// How much room words take, for the few places where the layout depends on
/// it (the clock, the phase word, two controls side by side).
class MatMeasure {
  MatMeasure._();

  static TextPainter _painter(
    BuildContext context,
    String text,
    TextStyle style, {
    TextScaler? scaler,
    double maxWidth = double.infinity,
  }) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: DefaultTextStyle.of(context)
              .style
              .merge(AppAccessibility.adjustStyle(context, style)),
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler ?? MediaQuery.textScalerOf(context),
      )..layout(maxWidth: maxWidth);

  static double width(BuildContext context, String text, TextStyle style,
      {TextScaler? scaler}) {
    final painter = _painter(context, text, style, scaler: scaler);
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble();
  }

  static ({double height, int lines}) wrapped(
      BuildContext context, String text, TextStyle style, double maxWidth,
      {TextScaler? scaler}) {
    final painter =
        _painter(context, text, style, scaler: scaler, maxWidth: maxWidth);
    final result =
        (height: painter.height, lines: painter.computeLineMetrics().length);
    painter.dispose();
    return result;
  }

  /// The largest of [sizes] whose [text] fits [maxWidth] on [maxLines] lines
  /// with no word broken in two, or the last one.
  static double fit(BuildContext context, String text, List<double> sizes,
      TextStyle Function(double size) style, double maxWidth,
      {int maxLines = 1, double maxHeight = double.infinity}) {
    for (final size in sizes) {
      final candidate = style(size);
      final widest = [
        for (final word in text.split(RegExp(r'[\s]+')))
          width(context, word, candidate, scaler: TextScaler.noScaling),
      ].fold(0.0, (a, b) => a > b ? a : b);
      if (widest > maxWidth) continue;
      final box = wrapped(context, text, candidate, maxWidth,
          scaler: TextScaler.noScaling);
      if (box.lines <= maxLines && box.height <= maxHeight) return size;
    }
    return sizes.last;
  }

  /// The button label at the largest size that keeps [text] on one line of
  /// [maxWidth] at the user's text size.
  static TextStyle button(BuildContext context, String text, double maxWidth) {
    for (var size = 21.0; size > 14; size--) {
      final style = MatType.button(size: size);
      if (width(context, text, style) <= maxWidth) return style;
    }
    return MatType.button(size: 14);
  }

  /// Distance from the top of a line to its baseline.
  static double baseline(BuildContext context, String text, TextStyle style) {
    final painter =
        _painter(context, text, style, scaler: TextScaler.noScaling);
    final value =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.dispose();
    return value;
  }
}
