import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'poster.dart';

/// Spacing tokens (4pt scale).
class Insets {
  Insets._();

  /// Dividers between rows on one surface.
  static const double hairline = 1;
  static const double none = 0;

  /// Clearance below scroll content beside persistent controls.
  static const double bottomClearance = 80;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double xxxl = 40;
}

/// Corners. The poster is cut from a sheet: every corner is square.
///
/// The names stay so that a shape says what it is, and so that a change of mind
/// is one line here. A true circle (a radio mark, a ring, an avatar) is drawn
/// as a circle, not as a radius.
class Radii {
  Radii._();
  static const double card = 0;
  static const double button = 0;

  /// Small inset surfaces: icon wells, badges, swatches.
  static const double tile = 0;
  static const double chip = 0;
  static const double hero = 0;

  /// Top corners of a bottom sheet.
  static const double sheet = 0;
}

/// Keyboard focus indication, drawn only when focus arrived by keyboard.
class FocusTokens {
  FocusTokens._();

  /// Ring thickness around a focused control. Thick enough to see against a
  /// card edge at a glance, thin enough not to crowd a 48dp target.
  static const double ringWidth = 3;

  /// Gap between a control's own edge and the ring inside it, outline included.
  static const double inset = 5;
}

/// Fixed illustrations and layout breakpoints, separate from spacing.
class LayoutTokens {
  LayoutTokens._();

  /// Calorie ring leaves room for its label at normal and large text sizes.
  static const double fuelRing = 176;
  static const double fuelRingLarge = 240;

  /// Secondary consumed ring beside the V2 remaining calorie figure.
  static const double fuelSummaryRing = 96;
  static const double narrowScreen = 360;

  /// Fixed demo and content regions, not text bounding boxes.
  static const double navigationPreview = 86;
  static const double featuredDrillCard = 216;
  static const double recentDrillCard = 188;
  static const double weightChart = 200;
  static const double quantityColumn = 64;
  static const double stepperValue = 56;
  static const double servingLabel = 26;

  /// Recipe photos: the list thumbnail's width, and the detail hero's
  /// width-to-height ratio.
  static const double recipeThumbnail = 96;
  static const double recipeHeroAspectRatio = 16 / 10;

  /// The logo mark's size on the auth and onboarding screens at scale 1.
  static const double brandMark = 84;

  /// Identity provider branding dimensions.
  static const double googleMark = 20;
  static const double googleMarkWell = 28;
  static const double authButton = 52;

  /// Widest the auth and verification columns grow on a tablet.
  static const double authContentWidth = 420;
}

/// The barcode scanner's framing window. Wide and short, like the barcodes it
/// reads; narrow phones shrink it to fit (see `BarcodeScanScreen`).
class ScanTokens {
  ScanTokens._();

  static const double frameWidth = 280;
  static const double frameHeight = 168;
  static const double frameBorder = 3;
}

/// Line-chart marks, shared by every weight chart so they read the same.
class ChartTokens {
  ChartTokens._();

  /// A measured series (trend, weigh-ins joined up).
  static const double line = 3;

  /// Guides and projections: limits, goals, planned paths.
  static const double guide = 1.5;
  static const List<int> dash = [6, 5];

  static const double dot = 3.5;

  /// A single weigh-in behind a trend line: present, not competing.
  static const double faintDot = 2.5;

  /// Room for the value axis labels and the date labels.
  static const double valueAxis = 32;
  static const double dateAxis = 24;
}

/// Icon sizes. Glyphs sit on the type scale rather than floating free of it.
class IconSizes {
  IconSizes._();

  /// Beside a micro label or inline with subhead text.
  static const double inline = 18;
  static const double small = 16;

  /// Leading glyph of a list row or section tile.
  static const double row = 20;

  /// The tinted circle a [row] glyph sits in.
  static const double badge = 36;

  /// The status circle at the head of a full-screen message (check your
  /// inbox, email confirmed), and the glyph inside it.
  static const double statusCircle = 56;
  static const double statusGlyph = 28;
}

/// How long things take. A new sheet cuts in, a bar steps, a control changes
/// colour; nothing bounces, floats up or fades in on its own. A widget that
/// must also respect reduced motion can take these from `PosterMetrics.of`.
class MotionTokens {
  MotionTokens._();

  /// Slow loading pulse and monotonic count/scroll transitions.
  static const Duration loadingPulse = Duration(milliseconds: 1100);
  static const Curve count = Curves.easeOutCubic;
  static const Curve scroll = Curves.easeOut;
  static const Curve pulse = Curves.easeInOut;

  static const Duration press = Duration(milliseconds: 60);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 180);
  static const Duration reveal = Duration(milliseconds: 380);

  /// Everything that moves starts fast and stops dead, like a sheet slapped on
  /// a wall. No overshoot.
  static const Curve emphasized = Cubic(0.2, 0.8, 0.2, 1);
  static const Curve snap = emphasized;
  static const Curve settle = emphasized;
}

class AppTheme {
  AppTheme._();

  /// Condensed athletic font for headings / big numbers.
  ///
  /// Prefer a named role on [AppType]: `AppType.title1()`, `AppType.display()`.
  /// Sizes passed here snap to the nearest role.
  @Deprecated('Use a named role on AppType instead of passing a size.')
  static TextStyle display(double size,
      {FontWeight weight = FontWeight.w700, Color? color, double? spacing}) {
    if (size <= 19) return AppType.title2(color: color, spacing: spacing);
    if (size <= 25) return AppType.title1(color: color, spacing: spacing);
    if (size <= 40) return AppType.largeTitle(color: color, spacing: spacing);
    if (size <= 56) return AppType.display(color: color, spacing: spacing);
    return AppType.heroNumeral(color: color, spacing: spacing);
  }

  /// Body / UI font.
  ///
  /// Prefer a named role on [AppType]: `AppType.body()`, `AppType.subhead()`.
  /// Sizes passed here snap to the nearest role.
  @Deprecated('Use a named role on AppType instead of passing a size.')
  static TextStyle body(double size,
      {FontWeight weight = FontWeight.w500, Color? color, double? spacing}) {
    if (size <= 11) {
      return AppType.micro(weight: weight, color: color, spacing: spacing);
    }
    if (size <= 13) {
      return AppType.subhead(weight: weight, color: color, spacing: spacing);
    }
    if (size <= 15) {
      return AppType.callout(weight: weight, color: color, spacing: spacing);
    }
    return AppType.body(weight: weight, color: color, spacing: spacing);
  }

  static ColorScheme _colorScheme() {
    return const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primary,
      onPrimaryContainer: AppColors.onPrimary,
      secondary: AppColors.textPrimary,
      onSecondary: AppColors.background,
      secondaryContainer: AppColors.textPrimary,
      onSecondaryContainer: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.backgroundRaised,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceAlt,
      surfaceContainerHighest: AppColors.surfaceElevated,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.border,
      error: AppColors.negative,
      onError: AppColors.background,
      scrim: AppColors.scrim,
      surfaceTint: AppColors.transparent,
    );
  }

  /// The full Material text theme, mapped onto the app's roles so Material
  /// widgets inherit the system instead of falling back to defaults.
  static TextTheme _textTheme() {
    return TextTheme(
      displayLarge: AppType.display(),
      displayMedium: AppType.largeTitle(),
      displaySmall: AppType.largeTitle(),
      headlineLarge: AppType.largeTitle(),
      headlineMedium: AppType.title1(),
      headlineSmall: AppType.title1(),
      titleLarge: AppType.title1(),
      titleMedium: AppType.title2(),
      titleSmall: AppType.headline(),
      bodyLarge: AppType.body(),
      bodyMedium: AppType.callout(),
      bodySmall: AppType.subhead(),
      labelLarge: AppType.headline(),
      labelMedium: AppType.subhead(),
      labelSmall: AppType.micro(),
    );
  }

  /// The edge of a text field: a square outline that gets thicker and white
  /// with focus, and coral with an error (which always has words under it).
  static InputDecorationTheme _inputs() {
    OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: AppType.body(color: AppColors.textMuted),
      labelStyle: AppType.callout(color: AppColors.textMuted),
      helperStyle: AppType.subhead(color: AppColors.textSecondary),
      errorStyle: AppType.subhead(color: AppColors.negative),
      errorMaxLines: 4,
      prefixIconColor: AppColors.textMuted,
      suffixIconColor: AppColors.textSecondary,
      border: edge(AppColors.borderStrong, PosterTokens.rule),
      enabledBorder: edge(AppColors.borderStrong, PosterTokens.rule),
      disabledBorder: edge(AppColors.border, PosterTokens.rule),
      focusedBorder: edge(AppColors.textPrimary, PosterTokens.outline),
      errorBorder: edge(AppColors.negative, PosterTokens.rule),
      focusedErrorBorder: edge(AppColors.negative, PosterTokens.outline),
    );
  }

  /// [_selected] for the few themes that take a plain colour.
  static Color _selectedColor(Color on, Color off) =>
      WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? on : off);

  static WidgetStateProperty<T> _selected<T>(T on, T off, {T? disabled}) =>
      WidgetStateProperty.resolveWith(
          (states) => disabled != null && states.contains(WidgetState.disabled)
              ? disabled
              : states.contains(WidgetState.selected)
                  ? on
                  : off);

  /// The only theme the app ships, the ink ground. Yellow is not a second
  /// theme: a screen that is "up" stands on a [PosterSheet], and its own
  /// widgets ask [PosterInk.of] for their colours.
  ///
  /// Google Play's Core App Quality guidelines list light+dark support as a
  /// visual-design ideal, not a submission blocker. See
  /// docs/UI_UX_DESIGN_AUDIT_20260919.md §8 for the full reasoning.
  static ThemeData dark() {
    final scheme = _colorScheme();
    final base = ThemeData.dark(useMaterial3: true);
    const square = RoundedRectangleBorder();
    const outlined = RoundedRectangleBorder(
      side:
          BorderSide(color: AppColors.textPrimary, width: PosterTokens.outline),
    );
    return base.copyWith(
      extensions: const [PosterInk.wall, PosterMetrics.regular],
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      colorScheme: scheme,
      textTheme: _textTheme(),
      primaryTextTheme: _textTheme(),
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        space: 1,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 24),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: AppType.callout(color: AppColors.textPrimary),
        actionTextColor: AppColors.textPrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: square,
      ),
      // Every AlertDialog in the app inherits this: a notice nailed to the
      // wall. The outline is what separates it, not a shadow.
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        barrierColor: AppColors.scrim,
        shape: outlined,
        titleTextStyle: AppType.title1(),
        contentTextStyle: AppType.callout(color: AppColors.textSecondary),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: Insets.xl,
          vertical: Insets.xxl,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.transparent,
        modalBarrierColor: AppColors.scrim,
        elevation: 0,
        modalElevation: 0,
        shape: square,
      ),
      // A quiet action in words: underlined, so it reads as something to press
      // without a box. The colour is white; yellow is the main action's.
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled)
                  ? AppColors.textMuted
                  : AppColors.textPrimary),
          overlayColor: _pressOverlay,
          side: _focusEdge,
          textStyle: WidgetStatePropertyAll(PosterType.link()),
          minimumSize: const WidgetStatePropertyAll(Size.square(48)),
          padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: Insets.md)),
          shape: const WidgetStatePropertyAll(square),
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          overlayColor: _pressOverlay,
          side: _focusEdge,
          minimumSize: const WidgetStatePropertyAll(Size.square(48)),
          shape: const WidgetStatePropertyAll(square),
        ),
      ),
      inputDecorationTheme: _inputs(),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.textPrimary,
        selectionColor: AppColors.border,
        selectionHandleColor: AppColors.textPrimary,
      ),
      // On: a solid white track with an ink thumb. Off: an empty track with a
      // white thumb. The two differ by fill and by position, not by hue.
      switchTheme: SwitchThemeData(
        trackColor: _selected(AppColors.textPrimary, AppColors.background,
            disabled: AppColors.surfaceAlt),
        thumbColor: _selected(AppColors.background, AppColors.textPrimary,
            disabled: AppColors.textMuted),
        trackOutlineColor: _selected(
            AppColors.textPrimary, AppColors.textPrimary,
            disabled: AppColors.borderStrong),
        trackOutlineWidth: const WidgetStatePropertyAll(PosterTokens.rule),
        overlayColor: _pressOverlay,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: _selected(AppColors.textPrimary, AppColors.transparent),
        checkColor: const WidgetStatePropertyAll(AppColors.background),
        side: const BorderSide(
            color: AppColors.textSecondary, width: PosterTokens.rule),
        overlayColor: _pressOverlay,
        shape: square,
      ),
      radioTheme: RadioThemeData(
        fillColor: _selected(AppColors.textPrimary, AppColors.textSecondary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.transparent,
        selectedColor: AppColors.textPrimary,
        checkmarkColor: AppColors.background,
        elevation: 0,
        pressElevation: 0,
        shape: square,
        padding: const EdgeInsets.symmetric(
            horizontal: Insets.md, vertical: Insets.md),
        labelPadding: EdgeInsets.zero,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.textPrimary,
        linearTrackColor: AppColors.track,
        circularTrackColor: AppColors.track,
        borderRadius: BorderRadius.zero,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(color: AppColors.textPrimary),
        textStyle: AppType.subhead(color: AppColors.background),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shape: outlined,
        dayShape: const WidgetStatePropertyAll(square),
        dayBackgroundColor:
            _selected(AppColors.textPrimary, AppColors.transparent),
        dayForegroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? AppColors.textMuted
                : states.contains(WidgetState.selected)
                    ? AppColors.background
                    : AppColors.textPrimary),
        todayBackgroundColor:
            _selected(AppColors.textPrimary, AppColors.transparent),
        todayForegroundColor:
            _selected(AppColors.background, AppColors.textPrimary),
        todayBorder: const BorderSide(
            color: AppColors.textPrimary, width: PosterTokens.rule),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: outlined,
        hourMinuteShape: square,
        hourMinuteColor:
            _selectedColor(AppColors.textPrimary, AppColors.surfaceAlt),
        hourMinuteTextColor:
            _selectedColor(AppColors.background, AppColors.textPrimary),
        dayPeriodShape: square,
        dayPeriodBorderSide: const BorderSide(
            color: AppColors.borderStrong, width: PosterTokens.rule),
        dayPeriodColor:
            _selectedColor(AppColors.textPrimary, AppColors.surface),
        dayPeriodTextColor:
            _selectedColor(AppColors.background, AppColors.textPrimary),
        dialBackgroundColor: AppColors.surfaceAlt,
        dialHandColor: AppColors.textPrimary,
        dialTextColor:
            _selectedColor(AppColors.background, AppColors.textPrimary),
        entryModeIconColor: AppColors.textPrimary,
      ),
      // Every surface answers a press by changing colour (see PressScale), so
      // the ink ripple, a Material signature, is off everywhere.
      splashFactory: NoSplash.splashFactory,
      splashColor: AppColors.transparent,
      highlightColor: AppColors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FighterEdgePageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: _FighterEdgePageTransitionsBuilder(),
          TargetPlatform.linux: _FighterEdgePageTransitionsBuilder(),
        },
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
    );
  }

  static final _pressOverlay = WidgetStateProperty.resolveWith<Color?>(
      (states) => states.contains(WidgetState.pressed)
          ? PosterInk.wall.pressed
          : AppColors.transparent);

  /// The keyboard focus ring of Material's own buttons, the same as
  /// `PressScale` draws.
  static final _focusEdge = WidgetStateProperty.resolveWith<BorderSide?>(
      (states) => states.contains(WidgetState.focused)
          ? const BorderSide(
              color: AppColors.accentText, width: FocusTokens.ringWidth)
          : null);
}

/// A new screen cuts in from the bottom, edge first, over the old one: the next
/// poster going up. Nothing slides or fades. See `PosterWipe` for the same cut
/// inside a screen.
class _FighterEdgePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FighterEdgePageTransitionsBuilder();

  @override
  Duration get transitionDuration => PosterTokens.wipe;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.settings.name == Navigator.defaultRouteName ||
        MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return ClipRect(
      clipper: _CutFromBottom(
        CurvedAnimation(parent: animation, curve: MotionTokens.emphasized),
      ),
      child: child,
    );
  }
}

class _CutFromBottom extends CustomClipper<Rect> {
  _CutFromBottom(this.shown) : super(reclip: shown);

  final Animation<double> shown;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
      0, size.height * (1 - shown.value), size.width, size.height);

  @override
  bool shouldReclip(_CutFromBottom oldClipper) => oldClipper.shown != shown;
}
