import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'poster.dart';

/// The type scale by role, for screens on the ink ground. Call sites ask for a
/// *role*, never a number, so hierarchy stays the same when a screen changes.
///
/// One family, Archivo, in two fixed widths (see [PosterType]): condensed and
/// heavy for titles and figures, normal for everything that is read. Poster
/// lines, buttons and the clock have their own roles on [PosterType].
///
/// `spacing` is accepted and ignored. Older call sites track their small
/// labels out by a point or so; Archivo is set at its own spacing everywhere,
/// and widely tracked capitals are not part of this look.
class AppType {
  AppType._();

  /// Provider-owned typography for the official Google sign-in treatment.
  static TextStyle googleSignIn() => const TextStyle(
        fontFamily: 'GoogleSans',
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: AppColors.googleDarkText,
      );

  static TextStyle _title(double size, double line, int weight, Color? color,
          {bool tabular = false}) =>
      PosterType.set(size,
          line: line,
          weight: weight,
          width: PosterType.condensed,
          color: color ?? AppColors.textPrimary,
          tabular: tabular);

  static TextStyle _text(
          double size, double line, FontWeight weight, Color? color) =>
      PosterType.set(size,
          line: line,
          weight: weight.value,
          color: color ?? AppColors.textPrimary);

  // ---------------------------------------------------------------------------
  // Condensed: titles and figures
  // ---------------------------------------------------------------------------

  /// 176 · A drill's "get in stance" countdown. The phone is on the floor two
  /// or three metres away, so this is sized like a scoreboard, not a dashboard.
  /// Pair with `AppAccessibility.heroNumeralScaler`, as for [heroNumeral].
  static TextStyle stageNumeral({Color? color}) =>
      _title(176, 168, 900, color, tabular: true);

  /// 72 · The round timer's digits. The largest thing held in the hand.
  static TextStyle heroNumeral({Color? color, double? spacing}) =>
      _title(72, 72, 800, color, tabular: true);

  /// 56 · A screen's one figure: current weight, headline totals.
  static TextStyle display({Color? color, double? spacing}) =>
      _title(56, 56, 900, color, tabular: true);

  /// 34 · Screen titles.
  static TextStyle largeTitle({Color? color, double? spacing}) =>
      _title(34, 36, 900, color);

  /// 24 · Section titles, setup-step questions, stat values.
  static TextStyle title1({Color? color, double? spacing}) =>
      _title(24, 28, 800, color);

  /// 20 · Small titles inside a section.
  static TextStyle title2({Color? color, double? spacing}) =>
      _title(20, 24, 800, color);

  // ---------------------------------------------------------------------------
  // Normal: everything that is read
  // ---------------------------------------------------------------------------

  /// 17/700 · Emphasized rows and list titles. Same size as [body] by design:
  /// weight carries the emphasis, not scale.
  static TextStyle headline({Color? color, double? spacing}) =>
      _text(17, 23, FontWeight.w700, color);

  /// 17 · Default body copy.
  static TextStyle body({FontWeight? weight, Color? color, double? spacing}) =>
      _text(17, 24, weight ?? FontWeight.w500, color);

  /// 16 · Secondary copy, supporting descriptions.
  static TextStyle callout(
          {FontWeight? weight, Color? color, double? spacing}) =>
      _text(16, 22, weight ?? FontWeight.w500, color);

  /// 14 · Metadata, timestamps, captions. The app's densest working size.
  static TextStyle subhead(
          {FontWeight? weight, Color? color, double? spacing}) =>
      _text(14, 19, weight ?? FontWeight.w500, color);

  /// 13 · Short labels. This is the floor: nothing in the app is smaller.
  static TextStyle micro({FontWeight? weight, Color? color, double? spacing}) =>
      _text(13, 17, weight ?? FontWeight.w700, color);

  // ---------------------------------------------------------------------------
  // Escape hatch
  // ---------------------------------------------------------------------------

  /// The condensed cut at a computed size. The *only* legitimate use is a
  /// proportionally scaled mark (see `BrandLogo`), where the size is a multiple
  /// of a layout dimension rather than a role. Everything else takes a role
  /// above.
  static TextStyle scaledDisplay(
    double size, {
    FontWeight weight = FontWeight.w900,
    Color? color,
    double? spacing,
  }) =>
      _title(size, size * 1.05, weight.value, color);

  /// The normal cut at a computed size. Same rule as [scaledDisplay]:
  /// proportionally scaled marks only.
  static TextStyle scaledBody(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? spacing,
  }) =>
      _text(size, size * 1.35, weight, color);
}
