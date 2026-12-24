@Tags(['design'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'harness/assets.dart';
import 'harness/config.dart';
import 'harness/driver.dart';
import 'harness/redesigned.dart';
import 'harness/screens.dart';

/// Every size x text scale x language x theme, for every screen that has been
/// redesigned (harness/redesigned.dart). Reports every exception and overflow,
/// not just the first.
///
/// `--dart-define=ONLY=home` checks any screen; `DESIGN_MATRIX=true` checks
/// the whole catalogue; `REPORT=<file.md>` writes the result down.
void main() {
  final found = <Problem>[];
  final configs = DesignConfig.matrix;
  final picked = [
    for (final s in screens)
      if (DesignConfig.picks(s.id,
          orElse: DesignConfig.matrixAll || isRedesigned(s.id)))
        s,
  ];

  setUpAll(loadAppFonts);
  tearDownAll(() {
    if (DesignConfig.report.isEmpty) return;
    File(DesignConfig.report)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(_report(picked, configs, found));
  });

  test('every redesigned id exists', () {
    for (final r in redesignedScreens) {
      expect(screens.any((s) => s.id == r || s.id.startsWith('${r}_')), isTrue,
          reason: '"$r" matches nothing in screens.dart');
    }
  });

  for (final entry in picked) {
    testWidgets(entry.id, (tester) async {
      final problems = <Problem>[];
      for (final config in configs) {
        problems.addAll(await Driver.run(
          tester,
          entry,
          config,
          // Content below the fold overflows too.
          then: (d) => d.eachPage((_) async {}),
        ));
      }
      found.addAll(problems);
      if (problems.isNotEmpty) {
        fail('${problems.length} problems:\n${problems.join('\n')}');
      }
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}

String _report(
    List<ScreenEntry> checked, List<ShotConfig> configs, List<Problem> found) {
  final failing = {for (final p in found) p.entry};
  final failedChecks = {for (final p in found) '${p.entry} ${p.config}'};
  final out = StringBuffer()
    ..writeln('# Layout matrix')
    ..writeln()
    ..writeln('${checked.length} screen states x ${configs.length} setups '
        '(size, text scale, language) = ${checked.length * configs.length} '
        'checks.')
    ..writeln()
    ..writeln('- States with a problem: ${failing.length}')
    ..writeln('- Failed checks (state + setup): ${failedChecks.length}')
    ..writeln('- Problems in all: ${found.length}')
    ..writeln();
  if (found.isEmpty) {
    out.writeln('Nothing failed.');
    return '$out';
  }

  final byPlace = <(String, String), List<Problem>>{};
  for (final p in found) {
    (byPlace[(p.where ?? 'unknown', _kind(p.message))] ??= []).add(p);
  }
  final places = byPlace.entries.toList()
    ..sort((a, b) => b.value.length.compareTo(a.value.length));
  out
    ..writeln('## By place in the code')
    ..writeln()
    ..writeln('| Place | Problem | Times | States |')
    ..writeln('|---|---|---|---|');
  for (final MapEntry(key: (where, kind), :value) in places) {
    final states = {for (final p in value) p.entry}.join(', ');
    out.writeln('| `$where` | $kind | ${value.length} | $states |');
  }
  out
    ..writeln()
    ..writeln('## Every problem')
    ..writeln();
  for (final id in failing) {
    out
      ..writeln('### $id')
      ..writeln();
    for (final p in found.where((p) => p.entry == id)) {
      final where = p.where == null ? '' : ' (`${p.where}`)';
      out.writeln('- ${p.config}: ${p.message}$where');
    }
    out.writeln();
  }
  return '$out';
}

/// The message without its numbers, so the same overflow groups together.
String _kind(String message) =>
    message.replaceAll(RegExp(r'\d+(\.\d+)?'), 'N').replaceAll('|', '/');
