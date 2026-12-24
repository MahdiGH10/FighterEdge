import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The fight poster: one bright stock, one black ink, and type set as wide as
/// the sheet. Colours, type and sizes of that look live here; the widgets that
/// set the lines are in `widgets/poster_type.dart`.
class PosterColors {
  PosterColors._();

  /// The stock on a training day, the ground of live work, and the main
  /// action on black. 11.4:1 against [ink].
  static const Color poster = Color(0xFFF7C325);
  static const Color posterPressed = Color(0xFFDDAA12);

  /// Text on the stock; the ground of rest, days off and the tab bar.
  static const Color ink = Color(0xFF131210);

  /// Text on ink (16.9:1).
  static const Color white = Color(0xFFF5F3EC);

  /// Secondary text: on the stock 6.6:1, on ink 8.6:1.
  static const Color softOnPoster = Color(0xFF4A3C08);
  static const Color softOnInk = Color(0xFFB5B0A2);

  /// The ground while a session is paused, and ink while it is pressed.
  static const Color paused = Color(0xFF35332E);

  static const Color okOnInk = Color(0xFF7BC98F);
  static const Color okOnPoster = Color(0xFF1C4A28);
  static const Color alertOnInk = Color(0xFFFF7A66);
  static const Color alertOnPoster = Color(0xFF8E1212);
}

/// One sheet: the ground and every colour that may be printed on it.
@immutable
class PosterInk {
  const PosterInk({
    required this.ground,
    required this.text,
    required this.display,
    required this.soft,
    required this.action,
    required this.onAction,
    required this.actionPressed,
    required this.ok,
    required this.alert,
  });

  final Color ground;
  final Color text;

  /// The big lines and the rules.
  final Color display;
  final Color soft;

  /// The one filled control, its label, and its fill while pressed.
  final Color action;
  final Color onAction;
  final Color actionPressed;

  /// Always with a word; [alert] always with an icon too.
  final Color ok;
  final Color alert;

  /// A training day: the poster is up.
  static const PosterInk up = PosterInk(
    ground: PosterColors.poster,
    text: PosterColors.ink,
    display: PosterColors.ink,
    soft: PosterColors.softOnPoster,
    action: PosterColors.ink,
    onAction: PosterColors.poster,
    actionPressed: PosterColors.paused,
    ok: PosterColors.okOnPoster,
    alert: PosterColors.alertOnPoster,
  );

  /// Days off, and every other screen: the bare black wall.
  static const PosterInk wall = PosterInk(
    ground: PosterColors.ink,
    text: PosterColors.white,
    display: PosterColors.white,
    soft: PosterColors.softOnInk,
    action: PosterColors.poster,
    onAction: PosterColors.ink,
    actionPressed: PosterColors.posterPressed,
    ok: PosterColors.okOnInk,
    alert: PosterColors.alertOnInk,
  );

  /// A live work stage.
  static const PosterInk work = PosterInk(
    ground: PosterColors.poster,
    text: PosterColors.ink,
    display: PosterColors.ink,
    soft: PosterColors.softOnPoster,
    action: PosterColors.ink,
    onAction: PosterColors.white,
    actionPressed: PosterColors.paused,
    ok: PosterColors.okOnPoster,
    alert: PosterColors.alertOnPoster,
  );

  /// The minute between rounds.
  static const PosterInk rest = PosterInk(
    ground: PosterColors.ink,
    text: PosterColors.white,
    display: PosterColors.poster,
    soft: PosterColors.softOnInk,
    action: PosterColors.white,
    onAction: PosterColors.ink,
    actionPressed: PosterColors.softOnInk,
    ok: PosterColors.okOnInk,
    alert: PosterColors.alertOnInk,
  );

  static const PosterInk paused = PosterInk(
    ground: PosterColors.paused,
    text: PosterColors.white,
    display: PosterColors.white,
    soft: PosterColors.softOnInk,
    action: PosterColors.poster,
    onAction: PosterColors.ink,
    actionPressed: PosterColors.posterPressed,
    ok: PosterColors.okOnInk,
    alert: PosterColors.alertOnInk,
  );

  /// Unfilled part of a strip or a bar.
  Color get track => display.withValues(alpha: .24);

  /// Status and navigation bar icons that can be read on [ground].
  SystemUiOverlayStyle get overlay => ground == PosterColors.poster
      ? SystemUiOverlayStyle.dark
      : SystemUiOverlayStyle.light;

  /// The sheet this widget is printed on; the black wall when none is set.
  /// High contrast drops the softer second text colour.
  static PosterInk of(BuildContext context) {
    final ink =
        context.dependOnInheritedWidgetOfExactType<PosterSheet>()?.ink ?? wall;
    if (!(MediaQuery.maybeHighContrastOf(context) ?? false)) return ink;
    return PosterInk(
      ground: ink.ground,
      text: ink.text,
      display: ink.display,
      soft: ink.text,
      action: ink.action,
      onAction: ink.onAction,
      actionPressed: ink.actionPressed,
      ok: ink.ok,
      alert: ink.alert,
    );
  }
}

/// Tells everything below it which sheet it is on.
class PosterSheet extends InheritedWidget {
  const PosterSheet({super.key, required this.ink, required super.child});

  final PosterInk ink;

  @override
  bool updateShouldNotify(PosterSheet oldWidget) => ink != oldWidget.ink;
}

/// Archivo, one family from narrow (width 62) to wide (125).
///
/// The FIT lines get their width from `PosterFit`; everything else is a named
/// role. A variable font needs the variation and the matching [FontWeight].
class PosterType {
  PosterType._();

  static const double narrowest = 62;
  static const double widest = 125;

  /// Heights of the letters as a share of the size, from the font file.
  static const double capHeight = .686;
  static const double digitHeight = .70;
  static const double descent = .20;

  /// The empty space a letter carries on its left and right, as a share of the
  /// size, for the narrowest and the widest cut. Big lines are set by the ink,
  /// so that a "P" starts on the margin like the rule under it.
  static (double, double) bearing(String letter, double width) {
    final t = (width - narrowest) / (widest - narrowest);
    double mix(double narrow, double wide) => narrow + (wide - narrow) * t;
    final stem = mix(.040, .074);
    final lowStem = mix(.033, .060);
    final round = mix(.027, .043);
    final open = mix(.006, .018);
    final left = switch (letter) {
      _ when 'BDEFHIKLMNPRU'.contains(letter) => stem,
      _ when 'bhiklmnpru'.contains(letter) => lowStem,
      _ when 'CGOQSacdegoqs023689ÜÖ'.contains(letter) => round,
      _ => open,
    };
    final right = switch (letter) {
      _ when 'HIMNU'.contains(letter) => stem,
      _ when 'adhilmnqu'.contains(letter) => lowStem,
      _ when 'BCDEGOQSbceops0235689ÖÜö'.contains(letter) => round,
      _ => open,
    };
    return (left, right);
  }

  static TextStyle _archivo(
    double size, {
    required double line,
    required int weight,
    double width = 100,
    Color? color,
    double? spacing,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: 'Archivo',
        fontSize: size,
        height: line / size,
        leadingDistribution: TextLeadingDistribution.even,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        fontVariations: [
          FontVariation('wght', weight.toDouble()),
          FontVariation('wdth', width),
        ],
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        letterSpacing: spacing,
        color: color,
      );

  /// A line whose size and width were chosen to fill the measure.
  static TextStyle fit(
    double size, {
    required double width,
    required int weight,
    Color? color,
  }) =>
      _archivo(size,
          line: size * lineFactor,
          weight: weight,
          width: width,
          color: color,
          spacing: size * tracking);

  static const double lineFactor = .92;
  static const double tracking = -.01;

  /// The session clock: as narrow as the family goes, so the digits can be as
  /// tall as the sheet allows, or wider when a height limit leaves room.
  static TextStyle clock(double size,
          {Color? color, double width = narrowest}) =>
      _archivo(size,
          line: size,
          weight: 800,
          width: width,
          color: color,
          spacing: 0,
          tabular: true);

  /// One digit, the last seconds of a round, and the days to a fight.
  static TextStyle digit(double size, {Color? color}) => _archivo(size,
      line: size, weight: 900, color: color, spacing: 0, tabular: true);

  /// What the corner says between rounds.
  static TextStyle corner({Color? color, bool compact = false}) =>
      _archivo(compact ? 24 : 31,
          line: compact ? 27 : 35, weight: 800, width: 75, color: color);

  /// One instruction under the drill's name.
  static TextStyle cue({Color? color}) =>
      _archivo(20, line: 25, weight: 700, width: 87, color: color);

  /// A sentence that has to be read in full.
  static TextStyle statement({Color? color}) =>
      _archivo(21, line: 27, weight: 600, color: color);

  static TextStyle count({Color? color}) =>
      _archivo(24, line: 30, weight: 900, color: color);

  static TextStyle row({Color? color}) =>
      _archivo(18, line: 24, weight: 600, width: 87, color: color);
  static TextStyle rowFigure({Color? color}) => _archivo(18,
      line: 24, weight: 800, width: 87, color: color, tabular: true);

  static TextStyle strong({Color? color}) =>
      _archivo(17, line: 23, weight: 700, color: color);
  static TextStyle body({Color? color}) =>
      _archivo(17, line: 23, weight: 500, color: color);
  static TextStyle secondary({Color? color}) =>
      _archivo(16, line: 22, weight: 400, color: color);

  /// The date and the name at the top of the sheet.
  static TextStyle dateline({Color? color}) =>
      _archivo(16, line: 22, weight: 700, color: color);

  static TextStyle buttonRegular({Color? color}) =>
      _archivo(16, line: 18, weight: 800, width: 87, color: color);

  /// An action in words.
  static TextStyle link({Color? color}) => strong(color: color).copyWith(
        decoration: TextDecoration.underline,
        decorationColor: color,
        decorationThickness: 2,
      );

  static TextStyle label({Color? color}) =>
      _archivo(13, line: 16, weight: 700, color: color);
  static TextStyle nav({Color? color, bool selected = false}) =>
      _archivo(13, line: 16, weight: selected ? 700 : 500, color: color);

  static TextStyle button({Color? color}) =>
      _archivo(18, line: 22, weight: 700, color: color);
  static TextStyle buttonLarge({Color? color}) =>
      _archivo(28, line: 32, weight: 900, width: 75, color: color);
  static TextStyle buttonFoot({Color? color, bool compact = false}) =>
      _archivo(compact ? 32 : 38,
          line: compact ? 36 : 42, weight: 900, width: 85, color: color);
}

/// Sizes of the poster look: lines, blocks and the big type.
class PosterTokens {
  PosterTokens._();

  /// Rules: around the fact line, between sections, and outlines.
  static const double ruleHeavy = 4;
  static const double rule = 2;
  static const double outline = 3;

  /// The new sheet cuts in from the bottom.
  static const Duration wipe = Duration(milliseconds: 180);

  /// Below this much usable height a screen takes the compact sizes.
  static const double compactHeight = 700;

  // Home
  static const double title = 76;
  static const double titleCompact = 64;
  static const double fact = 34;

  /// A fact line smaller than this is set as a sentence instead.
  static const double factFloor = 24;
  static const double weekBlockWidth = 30;
  static const double weekBlockHeight = 40;
  static const double weekBlockGap = 6;
  static const double fightDays = 200;
  static const double fightDaysCompact = 150;
  static const double fightDaysFar = 96;
  static const double buttonLarge = 72;
  static const double buttonLargeCompact = 64;
  static const double buttonOutlined = 56;

  // Session player
  static const double phase = 100;
  static const double phaseCompact = 72;
  static const double phaseRestCompact = 56;
  static const double round = 38;
  static const double roundCompact = 30;
  static const double drill = 96;
  static const double drillCompact = 72;
  static const double restClockCompact = 112;

  /// The most of the usable height the clock's digits may take.
  static const double clockShare = .25;

  /// Less in a rest: the corner's note needs the room.
  static const double restClockShare = .20;
  static const double bar = 24;
  static const double barCompact = 16;
  static const double strip = 6;
  static const double skipWidth = 112;
  static const double foot = 94;
  static const double footCompact = 72;
}
