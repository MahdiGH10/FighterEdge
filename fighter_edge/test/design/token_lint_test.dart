@Tags(['design'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'harness/config.dart';
import 'harness/redesigned.dart';

/// Colours, text styles and sizes belong in lib/theme/. Files listed in
/// `lintedFiles` (harness/redesigned.dart) may not write their own.
///
/// `--dart-define=LINT_ALL=true --dart-define=REPORT=<file.md>` counts the
/// whole app without failing.
final _rules = {
  'Color(0x': RegExp(r'\bColor\(0x'),
  'Colors.': RegExp(r'\bColors\.(?!transparent\b)\w+'),
  'TextStyle(': RegExp(r'\bTextStyle\('),
  'fontSize:': RegExp(r'\bfontSize:'),
};

/// The one place that may define them.
bool _definesTokens(String path) => path.startsWith('theme/');

void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.path.replaceAll(r'\', '/').substring('lib/'.length))
      .toList()
    ..sort();

  /// The lines of [path] that break each rule.
  Map<String, List<int>> scan(String path) {
    final lines = File('lib/$path').readAsLinesSync();
    return {
      for (final MapEntry(:key, :value) in _rules.entries)
        key: [
          for (var i = 0; i < lines.length; i++)
            if (!lines[i].trimLeft().startsWith('//') &&
                value.hasMatch(lines[i]))
              i + 1,
        ],
    };
  }

  test('redesigned files take their look from the theme', () {
    final broken = <String>[];
    for (final listed in lintedFiles) {
      final matching = files.where(
          (f) => listed.endsWith('/') ? f.startsWith(listed) : f == listed);
      expect(matching, isNotEmpty, reason: '"$listed" is not in lib/');
      for (final path in matching) {
        scan(path).forEach((rule, lines) {
          for (final line in lines) {
            broken.add('lib/$path:$line has $rule');
          }
        });
      }
    }
    expect(broken, isEmpty, reason: broken.join('\n'));
  });

  test('count for the whole app', () {
    final rows = <(String, List<int>)>[];
    for (final path in files) {
      final counts = [for (final lines in scan(path).values) lines.length];
      if (counts.any((c) => c > 0)) rows.add((path, counts));
    }
    int sum((String, List<int>) row) => row.$2.reduce((a, b) => a + b);
    rows.sort((a, b) => sum(b).compareTo(sum(a)));
    final outside = rows.where((r) => !_definesTokens(r.$1));
    final totals = [
      for (var i = 0; i < _rules.length; i++)
        outside.fold(0, (n, row) => n + row.$2[i]),
    ];
    final report = [
      '# Hardcoded colours and text styles',
      '',
      'Lines in lib/ (comments left out; `Colors.transparent` is allowed). '
          'Files in lib/theme/ define the tokens, so theirs are expected.',
      '',
      '| File | ${_rules.keys.map((r) => '`$r`').join(' | ')} |',
      '|---|---|---|---|---|',
      '| **All outside lib/theme/** (${outside.length} files) '
          '| ${totals.join(' | ')} |',
      for (final row in outside) '| ${row.$1} | ${row.$2.join(' | ')} |',
      for (final row in rows.where((r) => _definesTokens(r.$1)))
        '| _${row.$1}_ | ${row.$2.join(' | ')} |',
    ].join('\n');
    if (DesignConfig.report.isNotEmpty) {
      File(DesignConfig.report)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('$report\n');
    }
  }, skip: !DesignConfig.lintAll);
}
