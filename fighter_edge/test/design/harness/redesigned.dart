/// The gate. Add to these lists when a screen has been redesigned; from then
/// on every normal `flutter test` holds it to the full set of checks.
library;

/// Catalogue ids, or prefixes of them (`home` covers `home_training_day`,
/// `home_rest_day`, ...). Listed screens run the full matrix (every size, text
/// scale, language and theme) and the accessibility guidelines.
const redesignedScreens = <String>['session_player'];

/// Files that must take every colour, text style and size from the theme:
/// paths from `lib/`, with `/`. A folder ends in `/`.
const lintedFiles = <String>[
  'screens/session_player_screen.dart',
  'screens/corner_cue_widgets.dart',
  'widgets/poster_live.dart',
  'widgets/primary_button.dart',
  'widgets/press_scale.dart',
];

/// Whether [id] is covered by [redesignedScreens].
bool isRedesigned(String id) =>
    redesignedScreens.any((r) => id == r || id.startsWith('${r}_'));
