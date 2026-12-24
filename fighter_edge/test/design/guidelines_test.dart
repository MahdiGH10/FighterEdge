@Tags(['design'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'harness/assets.dart';
import 'harness/config.dart';
import 'harness/contrast.dart';
import 'harness/driver.dart';
import 'harness/redesigned.dart';
import 'harness/screens.dart';

/// Tap targets, labels and contrast for every redesigned screen
/// (harness/redesigned.dart), on every screenful. ONLY=... checks any screen.
void main() {
  final tapGuidelines = {
    'Android tap target': androidTapTargetGuideline,
    'iOS tap target': iOSTapTargetGuideline,
    'tap target label': labeledTapTargetGuideline,
  };

  setUpAll(loadAppFonts);

  for (final entry in screens) {
    if (!DesignConfig.picks(entry.id, orElse: isRedesigned(entry.id))) continue;
    testWidgets(entry.id, (tester) async {
      final failures = <String>{};
      final targets = _TapTargets();
      final semantics = tester.ensureSemantics();
      final problems = await Driver.run(
        tester,
        entry,
        DesignConfig.render,
        then: (d) => d.eachPage((page) async {
          // The contrast check reads pixels: images must be there.
          await loadImagesOnScreen(tester);
          for (final MapEntry(:key, :value) in tapGuidelines.entries) {
            final result = await value.evaluate(tester);
            if (!result.passed) {
              targets.failed(key, page, result.reason ?? '');
            }
          }
          targets.seen(page, tester);
          final contrast = await textContrastGuideline.evaluate(tester);
          final low = await lowContrastTexts(tester, d.canvas);
          for (final text in low) {
            failures.add('text contrast, page $page: $text');
          }
          if (!contrast.passed && DesignConfig.strict) {
            failures.add('1x contrast, page $page: ${contrast.reason}');
          } else if (!contrast.passed && low.isEmpty) {
            // See lowContrastTexts for why the two can disagree.
            printOnFailure('Not counted: textContrastGuideline on page $page '
                'disagrees with the 4x measurement: ${contrast.reason}');
          }
        }),
      );
      semantics.dispose();
      final all = [...problems, ...targets.failures, ...failures];
      expect(all, isEmpty, reason: all.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('no screen is listed twice', () {
    expect(redesignedScreens.toSet().length, redesignedScreens.length);
  });
}

/// Tap-target failures of one screen. Between two pages a control can sit
/// half under a header or the edge of its list and look too small; one that
/// is big enough on another page is fine.
class _TapTargets {
  final _failed = <(String, int, String, String)>[];
  final _pages = <int, Set<String>>{};

  void failed(String guideline, int page, String reason) {
    for (final node in reason.split(RegExp('(?=SemanticsNode#)'))) {
      final label = RegExp('label: "(.*?)"', dotAll: true).firstMatch(node);
      if (node.trim().isEmpty) continue;
      _failed.add((guideline, page, label?.group(1) ?? '', node.trim()));
    }
  }

  void seen(int page, WidgetTester tester) => _pages[page] = {
        for (final n in tester.semantics.simulatedAccessibilityTraversal())
          n.label,
      };

  Iterable<String> get failures => {
        for (final (guideline, page, label, node) in _failed)
          if (label.isEmpty || !_fineElsewhere(guideline, label))
            '$guideline, page $page: $node',
      };

  bool _fineElsewhere(String guideline, String label) =>
      _pages.entries.any((page) =>
          page.value.contains(label) &&
          !_failed.any(
              (f) => f.$1 == guideline && f.$2 == page.key && f.$3 == label));
}
