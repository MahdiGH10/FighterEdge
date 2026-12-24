@Tags(['design'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'harness/assets.dart';
import 'harness/config.dart';
import 'harness/driver.dart';
import 'harness/screens.dart';

/// Writes PNGs of the catalogue. Skipped unless SHOTS_DIR is given:
///
/// ```powershell
/// flutter test test/design/render_test.dart --dart-define=SHOTS_DIR=C:\shots `
///   --dart-define=ONLY=home --dart-define=SIZE=360x640 `
///   --dart-define=SCALE=2.0 --dart-define=LANG=de
/// ```
///
/// All parameters are listed in harness/config.dart.
void main() {
  const dir = DesignConfig.shotsDir;
  final picked = [
    for (final s in screens)
      if (DesignConfig.picks(s.id)) s,
  ];

  setUpAll(loadAppFonts);

  if (dir.isNotEmpty) {
    tearDownAll(() => File('$dir/manifest.json').writeAsStringSync(
          const JsonEncoder.withIndent(' ').convert([
            for (final s in screens)
              {
                'id': s.id,
                'screen': s.screen,
                'state': s.state,
                'title': s.title,
                'source': 'lib/${s.source}',
                'use': s.use.name,
                'from': s.from,
              },
          ]),
        ));
  }

  test('ids are unique', () {
    final ids = [for (final s in screens) s.id];
    expect(ids.toSet().length, ids.length);
    expect(picked, isNotEmpty, reason: 'ONLY matches no screen');
  });

  for (final entry in picked) {
    testWidgets(entry.id, (tester) async {
      final problems = await Driver.run(
        tester,
        entry,
        DesignConfig.render,
        then: (d) => d.eachPage(
          (page) => d.snap('$dir/${entry.id}${DesignConfig.suffix}'
              '${page == 1 ? '' : '_p$page'}.png'),
          max: DesignConfig.pages,
        ),
      );
      // The picture is written either way: a broken screen is worth seeing.
      expect(problems, isEmpty, reason: problems.join('\n'));
    }, skip: dir.isEmpty);
  }
}
