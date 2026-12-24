import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The palette of the fight poster: one bright stock, one black ink, and the
/// warm greys between ink and paper. Every colour in the app comes from here.
///
/// These are raw values. Widgets ask [PosterInk] for a role ("the text of the
/// sheet I am on"); older screens use the role names on `AppColors`, which are
/// the same values on the ink ground.
class PosterColors {
  PosterColors._();

  /// The stock: training-day Home, live work, and the main action on ink.
  /// 11.4:1 against [ink].
  static const Color poster = Color(0xFFF7C325);
  static const Color posterPressed = Color(0xFFDDAA12);

  /// Text on the stock; the ground of every other screen.
  static const Color ink = Color(0xFF131210);

  /// The one step between the ground and [raised], for a pinned bar.
  static const Color bar = Color(0xFF191815);

  /// A separate object on ink: a sheet, a dialog, a field, a card.
  static const Color raised = Color(0xFF1F1D1A);

  /// A block on [raised]: an unselected choice, a placeholder.
  static const Color block = Color(0xFF292723);

  /// The ground while a session is paused, a snackbar, and ink while pressed.
  static const Color paused = Color(0xFF35332E);

  /// Lines between rows. Decoration only: under 3:1.
  static const Color hairline = Color(0xFF4A4740);

  /// The edge of a control, at least 3:1 on every ink surface.
  static const Color outline = Color(0xFF837E72);

  /// Text on ink (16.9:1).
  static const Color white = Color(0xFFF5F3EC);

  /// Between [white] and [softOnInk]: the second of three chart tones, and the
  /// quiet "Pro" mark.
  static const Color paper = Color(0xFFC6C1B3);

  /// Secondary text: on the stock 6.6:1, on ink 8.6:1.
  static const Color softOnPoster = Color(0xFF4A3C08);
  static const Color softOnInk = Color(0xFFB5B0A2);

  /// Hints and metadata on ink: 6.8:1, and 4.6:1 on [paused].
  static const Color mutedOnInk = Color(0xFFA09B8E);

  static const Color okOnInk = Color(0xFF7BC98F);
  static const Color okOnPoster = Color(0xFF1C4A28);
  static const Color alertOnInk = Color(0xFFFF7A66);
  static const Color alertOnPoster = Color(0xFF8E1212);
}

/// One sheet: the ground and every colour that may be printed on it.
///
/// This is the app's colour extension. The theme carries [wall]; a screen on
/// another ground wraps itself in a [PosterSheet] (or `PosterWipe`). Always
/// read it with [PosterInk.of].
@immutable
class PosterInk extends ThemeExtension<PosterInk> {
  const PosterInk({
    required this.ground,
    required this.text,
    required this.display,
    required this.soft,
    required this.outline,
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

  /// The edge of a control that is not selected, at least 3:1 on [ground].
  final Color outline;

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
    outline: PosterColors.ink,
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
    outline: PosterColors.outline,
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
    outline: PosterColors.ink,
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
    outline: PosterColors.outline,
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
    outline: PosterColors.softOnInk,
    action: PosterColors.poster,
    onAction: PosterColors.ink,
    actionPressed: PosterColors.posterPressed,
    ok: PosterColors.okOnInk,
    alert: PosterColors.alertOnInk,
  );

  /// Unfilled part of a strip or a bar, and an outlined control while pressed.
  Color get track => display.withValues(alpha: .24);

  /// Laid over a row or a card while it is pressed.
  Color get pressed => text.withValues(alpha: .14);

  /// The keyboard focus ring: yellow on ink, ink on yellow.
  Color get focus => ground == PosterColors.poster ? text : PosterColors.poster;

  /// Status and navigation bar icons that can be read on [ground].
  SystemUiOverlayStyle get overlay => ground == PosterColors.poster
      ? SystemUiOverlayStyle.dark
      : SystemUiOverlayStyle.light;

  /// The same sheet with the softer second text colour and the grey edges
  /// dropped, for people who ask the system for high contrast.
  PosterInk get highContrast => copyWith(soft: text, outline: text);

  /// The sheet this widget is printed on: the nearest [PosterSheet], else the
  /// theme's, else [wall].
  static PosterInk of(BuildContext context) {
    final ink =
        context.dependOnInheritedWidgetOfExactType<PosterSheet>()?.ink ??
            Theme.of(context).extension<PosterInk>() ??
            wall;
    return (MediaQuery.maybeHighContrastOf(context) ?? false)
        ? ink.highContrast
        : ink;
  }

  @override
  PosterInk copyWith({
    Color? ground,
    Color? text,
    Color? display,
    Color? soft,
    Color? outline,
    Color? action,
    Color? onAction,
    Color? actionPressed,
    Color? ok,
    Color? alert,
  }) =>
      PosterInk(
        ground: ground ?? this.ground,
        text: text ?? this.text,
        display: display ?? this.display,
        soft: soft ?? this.soft,
        outline: outline ?? this.outline,
        action: action ?? this.action,
        onAction: onAction ?? this.onAction,
        actionPressed: actionPressed ?? this.actionPressed,
        ok: ok ?? this.ok,
        alert: alert ?? this.alert,
      );

  /// Sheets are swapped, never mixed: half yellow, half black is mud.
  @override
  PosterInk lerp(PosterInk? other, double t) =>
      t < .5 || other == null ? this : other;
}

/// Tells everything below it which sheet it is on.
///
/// On purpose not a [Theme]: a route takes the themes of the place it was
/// opened from with it, and a dialog or sheet opened from the yellow Home must
/// come out on ink like every other one.
class PosterSheet extends InheritedWidget {
  const PosterSheet({super.key, required this.ink, required super.child});

  final PosterInk ink;

  @override
  bool updateShouldNotify(PosterSheet oldWidget) => ink != oldWidget.ink;
}

/// Archivo, one family from narrow (width 62) to wide (125).
///
/// Two fixed widths: [condensed] for titles, buttons and words read from two
/// metres, [normal] for everything else. Only the FIT lines, the clock and the
/// phase word take another width, and `PosterFit` chooses it.
///
/// The weight goes to the font as [FontWeight], which Flutter maps onto the
/// file's own `wght` axis, so the system's bold text setting still works.
/// Above 700 the axis is set directly: bold text would otherwise turn 900
/// *down* to 700.
class PosterType {
  PosterType._();

  static const double narrowest = 62;
  static const double widest = 125;
  static const double condensed = 75;
  static const double normal = 100;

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

  static TextStyle set(
    double size, {
    required double line,
    required int weight,
    double width = normal,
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
          if (weight > 700) FontVariation('wght', weight.toDouble()),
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
      set(size,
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
      set(size,
          line: size,
          weight: 800,
          width: width,
          color: color,
          spacing: 0,
          tabular: true);

  /// One digit, the last seconds of a round, and the days to a fight.
  static TextStyle digit(double size, {Color? color}) => set(size,
      line: size, weight: 900, color: color, spacing: 0, tabular: true);

  /// A screen's title when it is a phrase, like the session on Home. Fixed
  /// width: only a single hero word is ever fitted to the sheet.
  static TextStyle title({Color? color, bool compact = false}) =>
      set(compact ? 44 : 52,
          line: compact ? 44 : 52, weight: 900, width: condensed, color: color);

  /// One line of facts under a title or a phase: "60 min · 12 rounds",
  /// "Drill round 1 of 3". Fixed width, on one line; see `design/DESIGN.md`
  /// for what gives way when it does not fit.
  static TextStyle fact({Color? color, bool compact = false}) =>
      set(compact ? 26 : 32,
          line: compact ? 30 : 36, weight: 800, width: condensed, color: color);

  /// What comes next: "Next up" in a rest, the next session on a day off.
  static TextStyle next({Color? color}) =>
      set(24, line: 28, weight: 800, width: condensed, color: color);

  /// What the corner says between rounds.
  static TextStyle corner({Color? color, bool compact = false}) =>
      set(compact ? 24 : 31,
          line: compact ? 27 : 35, weight: 800, width: condensed, color: color);

  /// One instruction under the drill's name.
  static TextStyle cue({Color? color}) =>
      set(22, line: 26, weight: 700, width: condensed, color: color);

  /// A sentence that has to be read in full.
  static TextStyle statement({Color? color}) =>
      set(20, line: 27, weight: 600, color: color);

  static TextStyle count({Color? color}) =>
      set(24, line: 30, weight: 900, color: color);

  static TextStyle row({Color? color}) =>
      set(17, line: 24, weight: 500, color: color);
  static TextStyle rowFigure({Color? color}) =>
      set(17, line: 24, weight: 700, color: color, tabular: true);

  static TextStyle strong({Color? color}) =>
      set(17, line: 23, weight: 700, color: color);
  static TextStyle body({Color? color}) =>
      set(17, line: 23, weight: 500, color: color);
  static TextStyle secondary({Color? color}) =>
      set(16, line: 22, weight: 400, color: color);

  /// The date and the name at the top of the sheet.
  static TextStyle dateline({Color? color}) =>
      set(16, line: 22, weight: 700, color: color);

  /// An action in words.
  static TextStyle link({Color? color}) => strong(color: color).copyWith(
        decoration: TextDecoration.underline,
        decorationColor: color,
        decorationThickness: 2,
      );

  static TextStyle label({Color? color}) =>
      set(13, line: 16, weight: 700, color: color);
  static TextStyle nav({Color? color, bool selected = false}) =>
      set(13, line: 16, weight: selected ? 700 : 500, color: color);

  /// A choice among a few: chips, segments, tiles.
  static TextStyle segment({Color? color}) =>
      set(18, line: 22, weight: 700, width: condensed, color: color);

  // Buttons: one voice in four sizes.
  static TextStyle buttonRegular({Color? color}) =>
      set(18, line: 20, weight: 800, width: condensed, color: color);
  static TextStyle button({Color? color}) =>
      set(20, line: 22, weight: 800, width: condensed, color: color);
  static TextStyle buttonLarge({Color? color}) =>
      set(28, line: 32, weight: 900, width: condensed, color: color);
  static TextStyle buttonFoot({Color? color, bool compact = false}) =>
      set(compact ? 32 : 38,
          line: compact ? 36 : 42, weight: 900, width: condensed, color: color);
}

/// Sizes of the poster look: lines, blocks and the big type. Where a size
/// depends on the phone or on reduced motion, ask [PosterMetrics.of].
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

  /// From this text scale on, only the main action stays pinned above the tab
  /// bar; the quiet link under it scrolls with the page.
  static const double pinnedLinkMaxScale = 1.3;

  // Live screens: session player, round timer
  /// The phase word and Skip. A capital of [phase] is exactly as tall.
  static const double phaseRow = 72;
  static const double phase = 104.9;
  static const double restClockCompact = 112;

  /// The most of the usable height the clock's digits may take.
  static const double clockShare = .25;

  /// Less in a rest: the corner's note needs the room.
  static const double restClockShare = .20;
  static const double bar = 24;
  static const double barCompact = 16;
  static const double barThin = 10;
  static const double strip = 6;

  /// Skip stands at the right of the phase word in every state, far from
  /// Pause. A long label shrinks at [skipMaxWidth], so the word keeps its room.
  static const double skipWidth = 112;
  static const double skipWidthCompact = 96;
  static const double skipMaxWidth = 144;
  static const double skipHeight = 64;

  /// The clock's digits give way to the how-to line, down to this height.
  static const double clockFloor = 96;

  /// It may also shrink to this share of itself to let in one more thing that
  /// would otherwise leave a hole above the foot.
  static const double clockYield = .88;

  /// The last digit gives way to the whole how-to while it stays this much
  /// taller than the clock it replaces.
  static const double lastDigitGain = 1.2;

  /// And never below this, whatever the phone and the text size.
  static const double clockLeast = 63;

  /// The one digit of the last ten seconds, as a share of the usable height:
  /// about a quarter less than the whole sheet, so phase, round and drill stay.
  static const double lastDigitShare = .36;
  static const double foot = 94;
  static const double footCompact = 72;
}

/// The shape of the poster look that depends on where it is shown: a short
/// phone takes the compact sizes, and reduced motion takes no time at all.
///
/// The theme carries [regular]; [of] picks the right one. Values that never
/// change (spacing, line weights) stay plain constants in `Insets`, `Radii`
/// and [PosterTokens].
@immutable
class PosterMetrics extends ThemeExtension<PosterMetrics> {
  const PosterMetrics({
    required this.title,
    required this.buttonLarge,
    required this.foot,
    required this.bar,
    required this.compact,
    this.radius = 0,
    this.elevation = 0,
    this.press = const Duration(milliseconds: 60),
    this.step = const Duration(milliseconds: 160),
    this.cut = PosterTokens.wipe,
  });

  /// The most a hero word may be tall.
  final double title;
  final double buttonLarge;
  final double foot;
  final double bar;

  /// Less than [PosterTokens.compactHeight] to work with.
  final bool compact;

  /// Square and flat, everywhere.
  final double radius;
  final double elevation;

  /// A control changing colour under the finger.
  final Duration press;

  /// A bar, a choice or a number moving to its new value.
  final Duration step;

  /// A new sheet or screen cutting in.
  final Duration cut;

  static const PosterMetrics regular = PosterMetrics(
    title: PosterTokens.title,
    buttonLarge: PosterTokens.buttonLarge,
    foot: PosterTokens.foot,
    bar: PosterTokens.bar,
    compact: false,
  );

  static const PosterMetrics small = PosterMetrics(
    title: PosterTokens.titleCompact,
    buttonLarge: PosterTokens.buttonLargeCompact,
    foot: PosterTokens.footCompact,
    bar: PosterTokens.barCompact,
    compact: true,
  );

  static PosterMetrics of(BuildContext context) {
    final height = MediaQuery.maybeSizeOf(context)?.height;
    final sized = height != null && height < PosterTokens.compactHeight
        ? small
        : Theme.of(context).extension<PosterMetrics>() ?? regular;
    return (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? sized.still
        : sized;
  }

  /// The same sizes with nothing moving.
  PosterMetrics get still =>
      copyWith(press: Duration.zero, step: Duration.zero, cut: Duration.zero);

  @override
  PosterMetrics copyWith({
    double? title,
    double? buttonLarge,
    double? foot,
    double? bar,
    bool? compact,
    double? radius,
    double? elevation,
    Duration? press,
    Duration? step,
    Duration? cut,
  }) =>
      PosterMetrics(
        title: title ?? this.title,
        buttonLarge: buttonLarge ?? this.buttonLarge,
        foot: foot ?? this.foot,
        bar: bar ?? this.bar,
        compact: compact ?? this.compact,
        radius: radius ?? this.radius,
        elevation: elevation ?? this.elevation,
        press: press ?? this.press,
        step: step ?? this.step,
        cut: cut ?? this.cut,
      );

  @override
  PosterMetrics lerp(PosterMetrics? other, double t) =>
      t < .5 || other == null ? this : other;
}
