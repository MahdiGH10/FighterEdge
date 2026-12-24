import 'package:fighter_edge/screens/training_camp_screen.dart';
import 'package:fighter_edge/widgets/filter_chips.dart';
import 'package:fighter_edge/widgets/segmented_tabs.dart';
import 'package:fighter_edge/theme/poster.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_harness.dart';

void main() {
  Widget host(ValueNotifier<int> selected) => MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: selected,
            builder: (context, value, _) => SegmentedTabs(
              labels: const ['Week', 'History', 'Drills', 'Reaction'],
              selected: value,
              onSelected: (index) => selected.value = index,
            ),
          ),
        ),
      );

  /// The label colours: the chosen section is ink on a solid block.
  Color labelColor(WidgetTester tester, String label) =>
      tester.widget<Text>(find.text(label)).style!.color!;

  testWidgets('one strip selects the tapped section', (tester) async {
    final selected = ValueNotifier(0);
    addTearDown(selected.dispose);
    await tester.pumpWidget(host(selected));
    final top = tester.getCenter(find.text('Week')).dy;
    for (final label in ['History', 'Drills', 'Reaction']) {
      expect(tester.getCenter(find.text(label)).dy, top,
          reason: '$label sits in the same strip');
    }
    expect(labelColor(tester, 'Week'), PosterInk.wall.ground);
    expect(labelColor(tester, 'Drills'), PosterInk.wall.text);

    await tester.tap(find.text('Drills'));
    await tester.pumpAndSettle();
    expect(selected.value, 2);
    expect(labelColor(tester, 'Week'), PosterInk.wall.text);
    expect(labelColor(tester, 'Drills'), PosterInk.wall.ground);
  });

  testWidgets('at large text the sections stack and keep every label',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final selected = ValueNotifier(1);
    addTearDown(selected.dispose);
    await tester.pumpWidget(host(selected));

    for (final (above, below) in [
      ('Week', 'History'),
      ('History', 'Drills'),
      ('Drills', 'Reaction')
    ]) {
      expect(tester.getTopLeft(find.text(below)).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(find.text(above)).dy));
    }
    for (final label in ['Week', 'History', 'Drills', 'Reaction']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Reaction'));
    await tester.pump();
    expect(selected.value, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Train sections are a segmented control, not chips',
      (tester) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    await tester.pumpWidget(wrapApp(const TrainingCampScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.byType(SegmentedTabs), findsOneWidget);
    expect(find.byType(FilterChips), findsNothing);
    for (final label in ['Week', 'History', 'Drills', 'Reaction']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Complete or log a session to build history'),
        findsOneWidget);
  });
}
