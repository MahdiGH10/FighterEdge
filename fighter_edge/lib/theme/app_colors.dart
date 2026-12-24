import 'package:flutter/material.dart';

import 'poster.dart';

/// The colours of the app by role, on the ink ground every screen but the
/// training-day Home and live work is printed on.
///
/// The values live in [PosterColors]; the rule for each role is in
/// `design/DESIGN.md`. In short: yellow ([primary]) is the one thing to do now
/// and the keyboard focus, white is content, selection and progress, green and
/// coral only ever come with a word. A widget that can also stand on yellow
/// asks `PosterInk.of(context)` instead of this class.
///
/// ## Contrast
///
/// Every token documented "text-safe" was measured against [surfaceElevated]
/// (the lightest ink surface text sits on) and clears the WCAG AA 4.5:1 floor
/// for normal-sized text. Anything not marked text-safe is a *fill*.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Surfaces
  // ---------------------------------------------------------------------------

  static const Color background = PosterColors.ink;

  /// A bar pinned to the ground: navigation, a purchase dock.
  static const Color backgroundRaised = PosterColors.bar;

  /// A separate object: a card, a sheet, a dialog, a field.
  static const Color surface = PosterColors.raised;

  /// A block on [surface].
  static const Color surfaceAlt = PosterColors.block;

  /// The lightest ink surface: a snackbar, a badge on a card.
  static const Color surfaceElevated = PosterColors.paused;

  /// Dims everything behind a sheet or a dialog, and everything except what a
  /// coach mark is pointing at. Dark enough that the lit part is unmistakably
  /// the subject, light enough that the user still sees where they are.
  static const Color scrim = Color(0xC70A0908);

  /// Lines between rows. Not text-safe, and under 3:1: never the only sign
  /// that something is a control.
  static const Color border = PosterColors.hairline;

  /// The edge of a control that is not selected, 3:1 on every ink surface.
  static const Color borderStrong = PosterColors.outline;

  // ---------------------------------------------------------------------------
  // Yellow: the one thing to do now
  // ---------------------------------------------------------------------------

  /// Text-safe (7.7:1). The main action, live work and keyboard focus. If two
  /// things on a screen are yellow, one of them is wrong.
  static const Color primary = PosterColors.poster;
  static const Color primaryBright = primary;

  /// Text-safe. [primary] for words and small icons.
  static const Color accentText = primary;

  /// The fill of the main button. It carries [onPrimary].
  static const Color primaryFill = primary;

  /// [primaryFill] while pressed; also carries [onPrimary].
  static const Color primaryDark = PosterColors.posterPressed;

  /// A neutral wash behind a quiet mark. Selection is a solid block of
  /// [textPrimary], never a tint.
  static const Color primarySoft = Color(0x24F5F3EC);

  /// Text-safe. The quiet "Pro" mark: paper, not gold. A locked feature is
  /// information, not an alarm and not the main action.
  static const Color premium = PosterColors.paper;

  /// Text-safe. A label above a title: quiet, because the title is the point.
  static const Color emberSoft = textSecondary;

  /// Every bar and ring fills with this. It is one flat colour; the type stays
  /// a gradient because the painters that take it do.
  static const LinearGradient progressRamp = LinearGradient(
    colors: [textPrimary, textPrimary],
  );

  // ---------------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------------

  /// Ink on yellow (11.4:1), white and green fills.
  static const Color onPrimary = PosterColors.ink;

  /// An opaque shader mask. Never seen.
  static const Color maskOpaque = Color(0xFFFFFFFF);
  static const Color transparent = Color(0x00000000);

  /// Google's approved dark-theme sign-in button palette: dark fill, grey
  /// outline, light text. The app is dark, so the light button would be the
  /// brightest thing on the screen and fight the one yellow action.
  static const Color googleDarkSurface = Color(0xFF131314);
  static const Color googleDarkBorder = Color(0xFF8E918F);
  static const Color googleDarkText = Color(0xFFE3E3E3);

  /// Text-safe (11.4:1). Content, and a selected choice as a solid block.
  static const Color textPrimary = PosterColors.white;

  /// Text-safe (5.8:1).
  static const Color textSecondary = PosterColors.softOnInk;

  /// Text-safe (4.6:1).
  static const Color textMuted = PosterColors.mutedOnInk;

  // ---------------------------------------------------------------------------
  // Semantic: always with a word
  // ---------------------------------------------------------------------------

  /// Text-safe (6.4:1). Done, and "on a safe path". Nothing else is green.
  static const Color positive = PosterColors.okOnInk;

  /// Text-safe (4.9:1). Look out, and something is wrong, are one colour: the
  /// icon and the words say which. Coral, never yellow: yellow means "do this".
  static const Color warning = PosterColors.alertOnInk;
  static const Color negative = PosterColors.alertOnInk;

  static const Color positiveSoft = Color(0x227BC98F);
  static const Color warningSoft = Color(0x22FF7A66);
  static const Color negativeSoft = Color(0x22FF7A66);

  // ---------------------------------------------------------------------------
  // Charts
  //
  // Paper tones, light to dark, so no chart competes with the main action and
  // none depends on telling hues apart. At most three series, each with its
  // name beside it; the same tone is a different thing on the next chart.
  // ---------------------------------------------------------------------------

  /// The empty part of a bar or a ring.
  static const Color track = PosterColors.hairline;

  /// Text-safe, all three.
  static const Color protein = textPrimary;
  static const Color carbs = PosterColors.paper;
  static const Color fats = textMuted;

  static const List<Color> chartSeries = [protein, carbs, fats];
}

/// What a solid navigation or card surface is for.
///
/// The names come from an earlier look in which these were glass. They are
/// opaque now: [GlassColors.solidFill] is the whole recipe.
enum GlassKind {
  /// A card that stands on the ground by itself.
  hero,

  /// The same card for trial and Pro.
  heroGold,

  /// Collapsed header, purchase dock.
  nav,

  /// Bottom sheet.
  sheet,
}

/// The fill of each [GlassKind], and the one rule for text on it.
class GlassColors {
  GlassColors._();

  /// The opaque colour of a [kind].
  static Color solidFill(GlassKind kind) => switch (kind) {
        GlassKind.hero ||
        GlassKind.heroGold ||
        GlassKind.sheet =>
          AppColors.surface,
        GlassKind.nav => AppColors.backgroundRaised,
      };

  /// WCAG 2.x contrast ratio of an opaque [foreground] on an opaque
  /// [background].
  static double contrast(Color foreground, Color background) {
    final a = foreground.computeLuminance();
    final b = background.computeLuminance();
    final lighter = a > b ? a : b;
    final darker = a > b ? b : a;
    return (lighter + .05) / (darker + .05);
  }

  /// Whether [color] may carry text on a [kind]: 4.5:1, or 3:1 when the text is
  /// [largeBold] (18px bold and above).
  static bool allowsText(GlassKind kind, Color color,
          {bool largeBold = false}) =>
      contrast(color, solidFill(kind)) >= (largeBold ? 3.0 : 4.5);

  /// [color] for text on a [kind], or a safe stand-in.
  ///
  /// Debug builds assert when the colour fails the rule, so the mistake is
  /// seen where it is made. Release builds fall back to
  /// [AppColors.textSecondary] rather than ship unreadable text.
  static Color text(GlassKind kind, Color color, {bool largeBold = false}) {
    final ok = allowsText(kind, color, largeBold: largeBold);
    assert(
      ok,
      'Text colour $color is not readable on the ${kind.name} surface. Use '
      'a text role: textPrimary, textSecondary or textMuted.',
    );
    return ok ? color : AppColors.textSecondary;
  }
}
