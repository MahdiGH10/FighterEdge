import 'package:flutter/widgets.dart';

/// Everything the design tests take from `--dart-define`.
///
/// | name          | used by          | meaning                                 |
/// |---------------|------------------|-----------------------------------------|
/// | SHOTS_DIR     | render           | where the PNGs go; empty = skip          |
/// | SIZE          | render           | `360x640`, `390x844` (default), `430x932`|
/// | SCALE         | render           | text scale, default 1.0                  |
/// | LANG          | render           | `en` (default) or `de`                   |
/// | THEME         | render           | a name from [designThemes]               |
/// | PAGES         | render           | screenfuls to scroll through, default 1  |
/// | SUFFIX        | render           | added to each file name                  |
/// | ONLY          | all              | comma list of ids or id prefixes         |
/// | DESIGN_MATRIX | matrix           | `true` runs the whole catalogue          |
/// | SIZES, SCALES, LANGS | matrix    | comma lists that narrow the matrix       |
/// | REPORT        | matrix, lint     | markdown file to write the result to     |
/// | STRICT        | guidelines       | `true` also fails on Flutter's own 1x contrast check |
/// | LINT_ALL      | token lint       | `true` counts every file in lib/         |
abstract final class DesignConfig {
  static const shotsDir = String.fromEnvironment('SHOTS_DIR');
  static const _size = String.fromEnvironment('SIZE', defaultValue: '390x844');
  static const _scale = String.fromEnvironment('SCALE', defaultValue: '1.0');
  static const _lang = String.fromEnvironment('LANG', defaultValue: 'en');
  static const _theme = String.fromEnvironment('THEME', defaultValue: 'dark');
  static const pages = int.fromEnvironment('PAGES', defaultValue: 1);
  static const suffix = String.fromEnvironment('SUFFIX');
  static const only = String.fromEnvironment('ONLY');
  static const matrixAll = bool.fromEnvironment('DESIGN_MATRIX');
  static const report = String.fromEnvironment('REPORT');
  static const strict = bool.fromEnvironment('STRICT');
  static const lintAll = bool.fromEnvironment('LINT_ALL');
  static const _sizes = String.fromEnvironment('SIZES');
  static const _scales = String.fromEnvironment('SCALES');
  static const _langs = String.fromEnvironment('LANGS');

  static ShotConfig get render => ShotConfig(
        size: DesignSize.parse(_size),
        scale: double.parse(_scale),
        lang: _lang,
        theme: DesignTheme.byName(_theme),
      );

  /// Every size, text scale, language and theme the app supports.
  static List<ShotConfig> get matrix => [
        for (final theme in designThemes)
          for (final lang in _list(_langs) ?? const ['en', 'de'])
            for (final size
                in _list(_sizes)?.map(DesignSize.parse) ?? DesignSize.all)
              for (final scale
                  in _list(_scales)?.map(double.parse) ?? const [1.0, 1.3, 2.0])
                ShotConfig(size: size, scale: scale, lang: lang, theme: theme),
      ];

  static List<String>? _list(String raw) {
    final items = [
      for (final part in raw.split(','))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    return items.isEmpty ? null : items;
  }

  /// Whether [id] is picked by ONLY. With no ONLY, [orElse].
  static bool picks(String id, {bool orElse = true}) {
    final wanted = _list(only);
    if (wanted == null) return orElse;
    return wanted.any((w) => id == w || id.startsWith(w));
  }

  static bool get hasOnly => _list(only) != null;
}

/// A phone the app is checked on, with the insets of its status bar and home
/// indicator in logical pixels.
class DesignSize {
  const DesignSize(this.width, this.height, this.top, this.bottom);

  final double width;
  final double height;
  final double top;
  final double bottom;

  static const small = DesignSize(360, 640, 24, 0);
  static const medium = DesignSize(390, 844, 47, 34);
  static const large = DesignSize(430, 932, 59, 34);
  static const all = [small, medium, large];

  static DesignSize parse(String name) => all.firstWhere(
        (s) => s.name == name,
        orElse: () => throw ArgumentError('Unknown SIZE "$name". '
            'Use one of ${all.map((s) => s.name).join(', ')}.'),
      );

  String get name => '${width.round()}x${height.round()}';
}

/// A look the app can have. There is one theme today (dark); the glass levels
/// are the same screen with a different amount of blur and transparency.
///
/// Add a line to [designThemes] when the app gets another theme and the whole
/// matrix covers it.
class DesignTheme {
  const DesignTheme(this.name, {this.prefs = const {}});

  final String name;

  /// Stored settings that switch this look on, set before the app starts.
  final Map<String, Object> prefs;

  static DesignTheme byName(String name) =>
      [...designThemes, ...extraDesignThemes].firstWhere(
        (t) => t.name == name,
        orElse: () => throw ArgumentError('Unknown THEME "$name".'),
      );
}

/// What a new phone shows once the frame probe has passed: full glass.
const designThemes = [
  DesignTheme('dark', prefs: {'glass.frameProbe.v1': 'smooth'}),
];

/// Not part of the matrix (same layout), but THEME=... can render them.
const extraDesignThemes = [
  DesignTheme('dark-tinted', prefs: {'glass.frameProbe.v1': 'slow'}),
  DesignTheme('dark-solid', prefs: {'settings.reduceTransparency': true}),
];

/// One way to look at a screen.
class ShotConfig {
  const ShotConfig({
    required this.size,
    required this.scale,
    required this.lang,
    required this.theme,
  });

  final DesignSize size;
  final double scale;
  final String lang;
  final DesignTheme theme;

  Locale get locale => Locale(lang);

  @override
  String toString() => '${size.name} @$scale $lang'
      '${designThemes.length > 1 ? ' ${theme.name}' : ''}';
}
