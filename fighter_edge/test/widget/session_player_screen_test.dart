import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_harness.dart';

void main() {
  final session = PlannedSession(
    id: '2026-10-23.skill',
    date: DateTime(2026, 10, 23),
    kind: SessionKind.skill,
    intensity: Intensity.moderate,
    titleKey: 'skill',
    estimatedMinutes: 45,
    blocks: const [PlannedBlock(kind: BlockKind.main, minutes: 45)],
  );

  testWidgets('neutral session player fits a small phone at 200% text',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: session), repo: repo));
    await tester.pump();

    expect(find.text('Session'), findsWidgets);
    expect(find.text('Pause'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('read-only session cannot save an effort', (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState()..accessSource = () => const AccessState.readOnly();
    var blocked = false;
    state.onWriteBlocked = () => blocked = true;
    await tester.pumpWidget(wrapApp(SessionPlayerScreen(session: session),
        repo: repo, state: state));
    await tester.pump();

    await tester.tap(find.text('Finish').first);
    await tester.pump();
    expect(blocked, isTrue);
    expect(find.text('How hard was it?'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('controls are the app buttons, no stock Material buttons',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: session), repo: repo));
    await tester.pump();

    expect(find.widgetWithText(PrimaryButton, 'Pause'), findsOneWidget);
    expect(find.widgetWithText(GhostButton, 'Skip'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsNothing);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a thin progress bar advances with the stages', (tester) async {
    final staged = PlannedSession(
      id: '2026-10-23.skill',
      date: DateTime(2026, 10, 23),
      kind: SessionKind.skill,
      intensity: Intensity.moderate,
      titleKey: 'skill',
      estimatedMinutes: 40,
      blocks: const [
        PlannedBlock(kind: BlockKind.warmUp, minutes: 10),
        PlannedBlock(kind: BlockKind.main, minutes: 30),
      ],
    );
    final repo = await makeRepo(signedIn: true);
    await tester
        .pumpWidget(wrapApp(SessionPlayerScreen(session: staged), repo: repo));
    await tester.pump();

    double factor() => tester
        .widget<FractionallySizedBox>(find.descendant(
            of: find.byKey(const ValueKey('session-progress')),
            matching: find.byType(FractionallySizedBox)))
        .widthFactor!;
    expect(find.text('Warm-up'), findsWidgets);
    expect(factor(), closeTo(0, .01));
    // The bar is thin and labelled for screen readers.
    expect(
        tester.getSize(find.byKey(const ValueKey('session-progress'))).height,
        lessThanOrEqualTo(8));
    expect(find.bySemanticsLabel('Session progress'), findsOneWidget);

    // Skipping the 10 minute warm-up is a quarter of the 40 minutes.
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.text('Session'), findsWidgets);
    expect(factor(), closeTo(.25, .01));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('finishing opens the finish sheet and saves once confirmed',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState();
    await tester.pumpWidget(wrapApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SessionPlayerScreen(session: session),
            ),
          ),
          child: const Text('Go'),
        ),
      ),
      repo: repo,
      state: state,
    ));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    await tester.tap(find.text('Finish').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('How hard was it?'), findsOneWidget);
    expect(state.trainingLog, isEmpty);

    await tester.tap(find.text('9'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(state.trainingLog.single.rpe, 9);
    expect(find.text('Session logged'), findsOneWidget);

    // After the recap the player closes.
    await tester.tap(find.text('Done').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(SessionPlayerScreen), findsNothing);
  });

  testWidgets('leaving the finish sheet keeps the session open',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    final state = AppState();
    await tester.pumpWidget(wrapApp(SessionPlayerScreen(session: session),
        repo: repo, state: state));
    await tester.pump();

    await tester.tap(find.text('Finish').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.byType(SessionPlayerScreen), findsOneWidget);
    expect(state.trainingLog, isEmpty);
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
