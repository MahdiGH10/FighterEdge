/// The gate. Add to these lists when a screen has been redesigned; from then
/// on every normal `flutter test` holds it to the full set of checks.
library;

/// Catalogue ids, or prefixes of them (`home` covers `home_training_day`,
/// `home_rest_day`, ...). Listed screens run the full matrix (every size, text
/// scale, language and theme) and the accessibility guidelines.
const redesignedScreens = <String>[];

/// Files that must take every colour, text style and size from the theme:
/// paths from `lib/`, with `/`. A folder ends in `/`.
const lintedFiles = <String>[];

/// Whether [id] is covered by [redesignedScreens].
bool isRedesigned(String id) =>
    redesignedScreens.any((r) => id == r || id.startsWith('${r}_'));
