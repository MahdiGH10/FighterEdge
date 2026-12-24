import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fighter_edge/main.dart';
import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/widgets/app_scaffold.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';

import 'helpers/test_harness.dart';

/// Smoke tests for the top-level app routing (AuthGate).
void main() {
  testWidgets('boots to the start screen when signed out', (tester) async {
    final repo = await makeRepo();
    await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
    await tester.pump();

    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    // Sign-in is one tap away, not the first thing shown.
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('boots straight to the dashboard when a session exists',
      (tester) async {
    final repo =
        await makeRepo(signedIn: true, plan: Plan.pro, onboarded: true);
    await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
    await tester.pump();

    expect(find.text('Ayoub'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('primary navigation exposes the core product areas',
      (tester) async {
    final repo =
        await makeRepo(signedIn: true, plan: Plan.free, onboarded: true);
    await tester.pumpWidget(FighterEdgeApp(authRepo: repo));
    await tester.pump();

    // Home also has a Fuel action, so look inside the bottom nav only.
    Finder navLabel(String label) => find.descendant(
        of: find.byType(AppBottomNav), matching: find.text(label));
    // The title in the header; the tab bar carries the same word.
    Finder header(String title) => find.descendant(
        of: find.byType(ScreenScaffold), matching: find.text(title));

    expect(navLabel('Train'), findsOneWidget);
    expect(navLabel('Fuel'), findsOneWidget);
    expect(navLabel('Profile'), findsOneWidget);

    await tester.tap(navLabel('Train'));
    await tester.pumpAndSettle();
    expect(header('Train'), findsOneWidget);

    await tester.tap(find.text('Drills'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a discipline'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('choose-path-striking')));
    await tester.pumpAndSettle();
    expect(find.text('Learn: The Jab'), findsOneWidget);

    await tester.tap(navLabel('Fuel'));
    await tester.pumpAndSettle();

    expect(header('Fuel'), findsOneWidget);
  });
}
