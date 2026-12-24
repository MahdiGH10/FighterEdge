import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'app_colors.dart';
import 'app_typography.dart';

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

class Radii {
  Radii._();
  static const double card = 12;
  static const double button = 10;

  /// Small inset surfaces: icon wells, badges, swatches. One step tighter
  /// than [button] so a tile inside a card reads as nested, not parallel.
  static const double tile = 8;
  static const double chip = 100;

  /// Hero cards (Today, weekly target): the V2 tinted-glass look.
  static const double hero = 24;

  /// Top corners of a bottom sheet.
  static const double sheet = 24;
}

/// Keyboard focus indication, drawn only when focus arrived by keyboard.
class FocusTokens {
  FocusTokens._();

  /// Ring thickness around a focused control. Thick enough to see against a
  /// card edge at a glance, thin enough not to crowd a 48dp target.
  static const double ringWidth = 2;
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

/// A [Curve] driven by a real spring simulation.
///
/// Cubic curves always take exactly their allotted time and ease out the same
/// way regardless of distance; a spring settles like a physical object, which
/// is most of what "fluid" means on iOS. The simulation is normalized so it
/// starts at 0 and lands exactly on 1.
class SpringCurve extends Curve {
  SpringCurve({double stiffness = 380, double damping = 28, double mass = 1})
      : _simulation = SpringSimulation(
          SpringDescription(mass: mass, stiffness: stiffness, damping: damping),
          0,
          1,
          0,
        );

  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) {
    // Normalize: the simulation approaches 1 asymptotically, so rescale by its
    // value at t=1 to guarantee the animation actually arrives.
    final end = _simulation.x(1);
    if (end == 0) return t;
    return _simulation.x(t) / end;
  }
}

class MotionTokens {
  MotionTokens._();

  // Durations
  /// Slow loading pulse and monotonic count/scroll transitions.
  static const Duration loadingPulse = Duration(milliseconds: 1100);
  static const Curve count = Curves.easeOutCubic;
  static const Curve scroll = Curves.easeOut;
  static const Curve pulse = Curves.easeInOut;

  static const Duration press = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 260);
  static const Duration reveal = Duration(milliseconds: 380);

  /// Per-item offset for staggered entrances. A stagger is one shared duration
  /// with offset *delays* — not, as before, different durations starting
  /// together, which made everything move at once and finish raggedly.
  static const Duration stagger = Duration(milliseconds: 40);

  /// Legacy emphasized cubic. Retained for the page transition; new work should
  /// reach for [snap] or [settle].
  static const Curve emphasized = Cubic(0.2, 0.8, 0.2, 1);

  /// Crisp and quick — chips, toggles, tab switches.
  static final Curve snap = SpringCurve(stiffness: 380, damping: 28);

  /// Softer arrival — cards, sheets, reveals.
  static final Curve settle = SpringCurve(stiffness: 220, damping: 30);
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
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryDark,
      onPrimaryContainer: Colors.white,
      secondary: AppColors.premium,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.backgroundRaised,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceAlt,
      surfaceContainerHighest: AppColors.surfaceElevated,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.borderStrong,
      error: AppColors.negative,
      onError: Colors.white,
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

  /// The only theme the app ships. This is a deliberate identity decision,
  /// not an unfinished one: "a calm, premium fight-camp instrument" is dark
  /// by definition, the same way several premium fitness/recovery and
  /// trading apps ship dark-only with no store-review consequence in
  /// practice. Google Play's Core App Quality guidelines list light+dark
  /// support as a visual-design ideal, not a submission blocker — worth
  /// knowing if this ever gets flagged by a Play quality checklist, but not
  /// worth compromising the identity over. See
  /// docs/UI_UX_DESIGN_AUDIT_20260919.md §8 for the full reasoning.
  static ThemeData dark() {
    final scheme = _colorScheme();
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: scheme,
      textTheme: _textTheme(),
      primaryTextTheme: _textTheme(),
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        space: 1,
        thickness: 1,
      ),
      // The ink ripple is a Material signature, and on dark premium surfaces it
      // reads as an Android tell. Every tappable surface in the app now answers
      // with PressScale (press-down scale + haptic) instead, so the ripple is
      // switched off globally rather than fought widget by widget.
      // Without this, confirmations like "Added - Undo" fall back to
      // Material's light inverse-surface bar, the one light object on a dark
      // screen.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: AppType.callout(color: AppColors.textPrimary),
        actionTextColor: AppColors.accentText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          side: const BorderSide(color: AppColors.borderStrong),
        ),
      ),
      // Every AlertDialog in the app (confirmations, quick-entry forms)
      // inherits this, so none of them falls back to Material 3's 28pt
      // tinted-surface card. Same radius and hairline edge as the app's own
      // cards; the title takes the brand voice, the body stays readable.
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceAlt,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        barrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        titleTextStyle: AppType.title2(),
        contentTextStyle: AppType.callout(color: AppColors.textSecondary),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: Insets.xl,
          vertical: Insets.xxl,
        ),
      ),
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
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
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}

class _FighterEdgePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FighterEdgePageTransitionsBuilder();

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

    final curved = CurvedAnimation(
      parent: animation,
      curve: MotionTokens.emphasized,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .025),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
