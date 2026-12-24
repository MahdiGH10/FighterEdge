import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Tokens of the "bout sheet" look: the printed running order taped to the
/// wall backstage. Paper, ink, ruled rows and a narrow minute column; the row
/// that is live now takes the page as a solid block of corner colour.
///
/// Home and the session player use these. The screens that are still dark
/// keep `AppColors` and `AppType`.
class BoutColors {
  BoutColors._();

  /// The ground: cool print stock, not cream.
  static const Color paper = Color(0xFFECEDE9);

  /// Text, rules, ticks and Pause. 15.4:1 on [paper].
  static const Color ink = Color(0xFF151614);

  /// Secondary text. 6.3:1 on [paper].
  static const Color inkSoft = Color(0xFF54574F);

  /// Between rows only, never the only edge of a control.
  static const Color hairline = Color(0xFFB4B7AF);

  /// The red corner: the main action and live work. White on it is 6.3:1.
  static const Color red = Color(0xFFBE1A20);
  static const Color redPressed = Color(0xFF9A1418);

  /// Hairlines on [red].
  static const Color redLine = Color(0xFFDD8D90);

  /// The blue corner: rest, nothing else. White on it is 8.9:1.
  static const Color blue = Color(0xFF1C4A86);

  /// Hairlines and the empty session strip on [blue].
  static const Color blueLine = Color(0xFF6F8DB8);

  /// Text on red, blue and ink.
  static const Color white = Color(0xFFFFFFFF);
  static const Color whitePressed = Color(0xFFD9DBD5);
  static const Color inkPressed = Color(0xFF3A3C38);

  /// Always with an icon and words. 5.4:1 on [paper].
  static const Color warning = Color(0xFF8A5300);

  /// [inkSoft], or full ink when the phone asks for high contrast.
  static Color soft(BuildContext context) =>
      MediaQuery.highContrastOf(context) ? ink : inkSoft;

  /// Status and navigation bar icons that match the ground under them.
  static const SystemUiOverlayStyle barsOnDark = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  );
  static const SystemUiOverlayStyle barsOnPaper = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: paper,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
  static const SystemUiOverlayStyle barsOnBlue = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: blue,
    systemNavigationBarIconBrightness: Brightness.light,
  );
}

/// What the player's words stand on: the fill and the colours that go on it.
enum BoutGround {
  /// Live work: a red block on the paper.
  red(BoutColors.red, BoutColors.white, BoutColors.redLine),

  /// Rest: blue from edge to edge.
  blue(BoutColors.blue, BoutColors.white, BoutColors.blueLine),

  /// Paused and done: the sheet again.
  paper(BoutColors.paper, BoutColors.ink, BoutColors.hairline);

  const BoutGround(this.fill, this.text, this.line);

  final Color fill;
  final Color text;
  final Color line;
}

/// Spacing, rules and sizes of the bout sheet.
class BoutSizes {
  BoutSizes._();

  static const double margin = 16;

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  /// Top of the sheet and top of the action bar.
  static const double ruleThick = 3;

  /// Start and end of a table.
  static const double ruleThin = 1;

  /// Under words that act.
  static const double underline = 1.5;

  /// Buttons. Everything else is square.
  static const double radius = 2;

  /// The minute column, and where the names start after it.
  static const double minuteColumn = 44;
  static const double minuteGap = 16;

  static const double weekTick = 28;
  static const double weekTickGap = 6;
  static const double rowTick = 20;

  /// The line height of a row title.
  static const double rowLine = 24;
  static const double tickBorder = 2;

  static const double mainButton = 64;
  static const double outlineButton = 56;
  static const double buttonBorder = 2;

  static const double icon = 20;
  static const double navIcon = 24;
  static const double navHeight = 56;
  static const double navLine = 4;
  static const double navLineWidth = 66;
  static const double navLabel = 16;

  static const Duration tick = Duration(milliseconds: 160);

  /// A stage change: the new block comes down over the old one.
  static const Duration wipe = Duration(milliseconds: 220);
}

/// The type of the bout sheet: Schibsted Grotesk, one family, drawn for news
/// print. Hierarchy is size and weight; there is no second face.
class BoutType {
  BoutType._();

  static const String _family = 'SchibstedGrotesk';

  /// Height of capitals and of digits, in ems.
  static const double capHeight = .703;
  static const double digitHeight = .716;

  static TextStyle _style(
    double size,
    double line,
    int weight, {
    Color? color,
    double spacing = 0,
    double words = 0,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: _family,
        fontSize: size,
        height: line / size,
        leadingDistribution: TextLeadingDistribution.even,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        // A variable font: both, or the weight is faked.
        fontVariations: [FontVariation('wght', weight.toDouble())],
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        letterSpacing: spacing,
        wordSpacing: words,
        color: color ?? BoutColors.ink,
      );

  // -- Home -------------------------------------------------------------------

  static TextStyle pageTitle({Color? color}) =>
      _style(32, 38, 800, color: color, spacing: -.6);
  static TextStyle figure({Color? color}) =>
      _style(22, 28, 800, color: color, words: 1.5);
  static TextStyle minutes({Color? color}) =>
      _style(26, 32, 800, color: color, tabular: true);
  static TextStyle row({Color? color}) => _style(18, 24, 500, color: color);
  static TextStyle rowStrong({Color? color}) =>
      _style(18, 24, 700, color: color);
  static TextStyle safety({Color? color}) => _style(18, 25, 600, color: color);
  static TextStyle body({Color? color}) => _style(17, 23, 500, color: color);
  static TextStyle bodyStrong({Color? color}) =>
      _style(17, 23, 600, color: color);
  static TextStyle small({Color? color}) => _style(15, 20, 400, color: color);
  static TextStyle date({Color? color}) => _style(15, 20, 600, color: color);
  static TextStyle label({Color? color}) => _style(13, 16, 700, color: color);
  static TextStyle nav({Color? color, bool selected = false}) =>
      _style(13, 16, selected ? 700 : 500, color: color);

  /// The days to a fight.
  static TextStyle countdown({Color? color}) =>
      _style(96, 96, 800, color: color, spacing: -2, tabular: true);

  // -- Buttons ----------------------------------------------------------------

  static TextStyle button({Color? color}) => _style(20, 26, 800, color: color);
  static TextStyle buttonOutline({Color? color}) =>
      _style(18, 24, 700, color: color);
  static TextStyle buttonGlove({Color? color}) =>
      _style(28, 34, 800, color: color, spacing: -.3);

  // -- Player -----------------------------------------------------------------

  static TextStyle phase({Color? color, bool compact = false}) =>
      _style(compact ? 44 : 64, compact ? 46 : 68, 800,
          color: color, spacing: -1);
  static TextStyle round({Color? color, bool compact = false}) =>
      _style(compact ? 20 : 26, compact ? 24 : 32, 700,
          color: color, words: 1.5);
  static TextStyle note({Color? color, bool compact = false}) =>
      _style(compact ? 22 : 28, compact ? 27 : 34, 700,
          color: color, spacing: -.2);

  /// How to do a warm-up or cool-down.
  static TextStyle guide({Color? color, bool compact = false}) =>
      _style(compact ? 18 : 22, compact ? 24 : 29, 500, color: color);

  /// The cue is set as large as it fits on two lines: one of [cueSizes].
  static const List<double> cueSizes = [72, 56, 44, 36];
  static const List<double> cueSizesCompact = [48, 40, 36, 30];

  /// A name short enough for one line, with nothing under it.
  static const double cueAlone = 92;
  static const double cueAloneCompact = 64;
  static TextStyle cue({Color? color}) =>
      _style(72, 76, 800, color: color, spacing: -1.4);

  /// Clock digits at a computed [size]. Give the colon [colon], or tabular
  /// figures widen it.
  static TextStyle clock(double size, {Color? color}) => _style(size, size, 800,
      color: color, spacing: -size * .0123, tabular: true);
  static const TextStyle colon =
      TextStyle(fontFeatures: [FontFeature.disable('tnum')]);

  /// How wide the ink of a clock is, in ems: "2:59" and "10:00".
  static const double clockShort = 2.133;
  static const double clockLong = 2.756;

  /// The space left of a digit, in ems: pulled back so the clock starts on
  /// the margin like every other line.
  static const double digitBearing = .022;

  /// One tabular digit, in ems.
  static const double digitWidth = .635;

  /// [style] at another size, same line spacing.
  static TextStyle resize(TextStyle style, double size) {
    final from = style.fontSize!;
    return style.copyWith(
      fontSize: size,
      letterSpacing: (style.letterSpacing ?? 0) * size / from,
    );
  }
}
