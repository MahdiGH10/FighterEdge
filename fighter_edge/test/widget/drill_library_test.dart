import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/screens/drill_library_screen.dart';
import 'package:fighter_edge/screens/paywall_screen.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/theme/app_colors.dart';
import 'package:fighter_edge/training/drills/drill.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:fighter_edge/widgets/glass_surface.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:fighter_edge/training/drills/drill_progress_store.dart';

import '../helpers/test_harness.dart';

/// The path rail and filter chips sit behind this row.
Future<void> _openBrowse(WidgetTester tester) async {
  final toggle = find.byKey(const ValueKey('drills-browse-toggle'));
  await tester.scrollUntilVisible(toggle, 200,
      scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

void main() {
  Future<void> pumpLibrary(WidgetTester tester, Plan plan) async {
    final repo = await makeRepo(signedIn: true, plan: plan);
    await DrillProgressStore(userId: repo.currentUser!.id)
        .selectDiscipline(DrillDiscipline.striking);
    await tester.pumpWidget(wrapApp(
      const Scaffold(body: DrillLibraryScreen()),
      repo: repo,
    ));
    await tester.pumpAndSettle();
  }

  group('Drill library', () {
    testWidgets(
        'a starter drill opens with its full coaching, and progress '
        'sticks', (tester) async {
      await pumpLibrary(tester, Plan.free);

      await tester.tap(find.text('Learn: The Jab'));
      await tester.pumpAndSettle();
      expect(find.text('Key points'), findsOneWidget);
      expect(find.text('Common mistakes'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('How to drill it'), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.text('How to drill it'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Drilled'), 200,
          scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.text('Drilled'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drilled'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Drilled'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Drilled'), findsOneWidget,
          reason: 'the card shows the saved progress');
    });

    testWidgets('a free account sees Pro drills locked, with a way in',
        (tester) async {
      await pumpLibrary(tester, Plan.free);

      await tester.scrollUntilVisible(find.text('The 1-2'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('The 1-2'));
      await tester.pumpAndSettle();
      expect(find.text('Key points'), findsNothing,
          reason: 'locked drills do not give away the content');
      expect(find.text('Unlock the full library'), findsOneWidget);
    });

    testWidgets('the path rail and filters are collapsed until asked for',
        (tester) async {
      await pumpLibrary(tester, Plan.free);

      // The learning card leads; the browse row is the only extra control.
      expect(find.text('Learn: The Jab'), findsOneWidget);
      expect(find.text('Browse by path'), findsOneWidget);
      expect(find.text('Search drills'), findsOneWidget);
      expect(find.text('Explore technique paths'), findsNothing);
      expect(find.text('Saved'), findsNothing);
      expect(
          find.byKey(const ValueKey('training-system-striking')), findsNothing);

      await _openBrowse(tester);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Explore technique paths'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.byKey(const ValueKey('training-system-striking')),
          findsOneWidget);

      await _openBrowse(tester);
      expect(find.text('Explore technique paths'), findsNothing);
    });

    testWidgets('a chosen path still shows its summary while collapsed',
        (tester) async {
      await pumpLibrary(tester, Plan.pro);
      await _openBrowse(tester);
      await tester.tap(find.byKey(const ValueKey('training-system-striking')));
      await tester.pumpAndSettle();
      await tester.tap(
          find.byKey(const ValueKey('training-category-striking.punches')));
      await tester.pumpAndSettle();
      await _openBrowse(tester);

      expect(find.text('Explore technique paths'), findsNothing);
      expect(find.byKey(const ValueKey('selected-technique-path')),
          findsOneWidget);
      expect(find.text('Browse by path · Striking'), findsOneWidget,
          reason: 'a hidden filter is still named');
    });

    testWidgets('a free account still sees the starter drills first',
        (tester) async {
      tester.view.physicalSize = const Size(390, 7000);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await pumpLibrary(tester, Plan.free);

      double top(Drill d) => tester.getTopLeft(find.text(d.title).last).dy;
      final starters = DrillCatalog.all.where((d) => d.starter).toList();
      final locked = DrillCatalog.all.where((d) => !d.starter).toList();
      expect(starters, isNotEmpty);
      final firstLocked = locked.map(top).reduce((a, b) => a < b ? a : b);
      for (final d in starters) {
        expect(top(d), lessThan(firstLocked), reason: d.title);
      }
    });

    testWidgets('a drill opens in a glass sheet', (tester) async {
      await pumpLibrary(tester, Plan.free);
      bool glassSheet() => find
          .byWidgetPredicate(
              (w) => w is GlassSurface && w.kind == GlassKind.sheet)
          .evaluate()
          .isNotEmpty;
      expect(glassSheet(), isFalse);
      await tester.tap(find.text('Learn: The Jab'));
      await tester.pumpAndSettle();
      expect(find.text('Key points'), findsOneWidget);
      expect(glassSheet(), isTrue);
    });

    testWidgets('the learning card has one lead action; View Pro is a link',
        (tester) async {
      final repo = await makeRepo(signedIn: true, plan: Plan.free);
      final store = DrillProgressStore(userId: repo.currentUser!.id);
      await store.selectDiscipline(DrillDiscipline.striking);
      await store.setProgress('jab', DrillProgress.sharp);
      await tester.pumpWidget(wrapApp(
        const Scaffold(body: DrillLibraryScreen()),
        repo: repo,
      ));
      await tester.pumpAndSettle();

      expect(find.text('View Pro options'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(GhostButton), findsNothing);
      expect(
          find.widgetWithText(TextButton, 'View Pro options'), findsOneWidget);
    });

    testWidgets('Pro opens every drill', (tester) async {
      await pumpLibrary(tester, Plan.pro);

      await tester.scrollUntilVisible(find.text('The 1-2'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('The 1-2'));
      await tester.pumpAndSettle();
      expect(find.text('Key points'), findsOneWidget);
    });

    testWidgets('the Saved filter explains itself when empty', (tester) async {
      await pumpLibrary(tester, Plan.free);

      await _openBrowse(tester);
      await tester.ensureVisible(find.text('Saved'));
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('No saved drills yet'), findsOneWidget);
    });

    testWidgets('a fighter can move from a system into a coach path',
        (tester) async {
      await pumpLibrary(tester, Plan.pro);

      await _openBrowse(tester);
      expect(find.text('Explore technique paths'), findsOneWidget);
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('training-system-striking')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(
        find.byKey(const ValueKey('training-system-striking')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('training-category-striking.punches')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('selected-technique-path')),
          findsOneWidget);
      expect(find.text('Striking / Punches'), findsOneWidget);
      expect(find.text('The Jab'), findsOneWidget);
      expect(find.text('Lead Hook'), findsOneWidget);
      expect(find.text('The Teep'), findsNothing);
    });

    testWidgets('the path rail survives 200 percent text', (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      await pumpLibrary(tester, Plan.pro);
      await _openBrowse(tester);
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('training-system-striking')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(
          find.byKey(const ValueKey('training-system-striking')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('training-system-striking')),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Punches'), 200,
          scrollable: find.byType(Scrollable).first);

      expect(find.text('Punches'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Round timer corner cues', () {
    Future<void> runToFirstRest(WidgetTester tester, Plan plan) async {
      final repo = await makeRepo(signedIn: true, plan: plan);
      await tester.pumpWidget(wrapApp(const RoundTimerScreen(), repo: repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Boxing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      // Boxing preset: 3-minute rounds.
      for (var i = 0; i < 181; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('Pro gets a corner cue on the rest', (tester) async {
      await runToFirstRest(tester, Plan.pro);
      expect(find.text('REST'), findsOneWidget);
      expect(find.text('Your corner'), findsOneWidget);
      expect(find.textContaining('Establish the jab'), findsOneWidget);
    });

    testWidgets('free sees a quiet teaser, not a lock', (tester) async {
      await runToFirstRest(tester, Plan.free);
      expect(find.text('Your corner'), findsNothing);
      expect(find.textContaining('Pro puts a corner in your rest'),
          findsOneWidget);
    });
  });

  testWidgets('the paywall only sells features that exist', (tester) async {
    final repo = await makeRepo(signedIn: true, plan: Plan.free);
    await tester.pumpWidget(wrapApp(const PaywallScreen(), repo: repo));
    await tester.pumpAndSettle();

    // The paywall sells outcomes the app really delivers.
    const outcomes = {
      'Your camp week',
      'Session mode',
      'Fuel for training days',
      'Weekly review',
      'Safe weight path',
      'Full Drill Library',
    };
    final seen = <String>{};
    for (var i = 0; i < 10; i++) {
      for (final title in outcomes) {
        if (find.text(title).evaluate().isNotEmpty) seen.add(title);
      }
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(seen, outcomes);
    expect(find.text('Full Recipe Library'), findsNothing);
    expect(find.text('All Timer Presets'), findsNothing);
    expect(find.text('Unlimited Weight History'), findsNothing);
    expect(find.text('Nutrition Analytics'), findsNothing);
  });
}
