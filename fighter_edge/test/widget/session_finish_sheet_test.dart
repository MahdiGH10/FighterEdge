import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/data/in_memory_data_repository.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/presentation/plan_controller.dart';
import 'package:fighter_edge/models/training_log_entry.dart';
import 'package:fighter_edge/screens/session_finish_sheet.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_harness.dart';

void main() {
  final wednesday = DateTime(2026, 9, 23, 20);

  Future<({AppState state, PlanController plan, PlannedSession session})>
      pumpHost(
    WidgetTester tester, {
    Duration? elapsed,
    int? rounds,
    bool readOnly = false,
    void Function(bool saved)? onResult,
  }) async {
    final repo = await makeRepo(signedIn: true);
    final data = InMemoryDataRepository();
    final userId = repo.currentUser!.id;
    final state = AppState(dataRepository: data, clock: () => wednesday)
      ..setUser(userId);
    final plan = PlanController(log: state, repository: data)
      ..configure(userId: userId)
      ..startFresh(
          weeklyTrainingDays: 3,
          goal: 'Build fight-camp structure',
          level: 'Beginner');
    if (readOnly) {
      state.accessSource = () => const AccessState.readOnly();
    }
    final session = plan.todaySession!.session;
    await tester.pumpWidget(wrapApp(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final saved = await showSessionFinishSheet(
                  context,
                  session: session,
                  elapsed: elapsed,
                  rounds: rounds,
                );
                onResult?.call(saved);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
      repo: repo,
      state: state,
      planController: plan,
    ));
    await tester.pumpAndSettle();
    return (state: state, plan: plan, session: session);
  }

  Finder effort(String value) => find.descendant(
        of: find.byKey(const ValueKey('session-finish-effort')),
        matching: find.text(value),
      );

  bool saveEnabled(WidgetTester tester) =>
      tester
          .widget<PrimaryButton>(
              find.byKey(const ValueKey('session-finish-save')))
          .onPressed !=
      null;

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('offers efforts 6 to 10 with a hint and nothing chosen',
      (tester) async {
    await pumpHost(tester);
    await open(tester);

    expect(find.text('How hard was it?'), findsOneWidget);
    for (final value in ['6', '7', '8', '9', '10']) {
      expect(effort(value), findsOneWidget, reason: value);
    }
    expect(effort('5'), findsNothing);
    expect(find.text('6 steady · 10 all out'), findsOneWidget);
    expect(find.text('Note (optional)'), findsOneWidget);
    expect(saveEnabled(tester), isFalse);
  });

  testWidgets('saving shows the recap with n of m this week', (tester) async {
    bool? result;
    final host = await pumpHost(
      tester,
      elapsed: const Duration(minutes: 45),
      rounds: 5,
      onResult: (saved) => result = saved,
    );
    await open(tester);

    await tester.tap(effort('8'));
    await tester.enterText(find.byType(TextField), 'Felt sharp');
    await tester.pump();
    expect(saveEnabled(tester), isTrue);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final entry = host.state.trainingLog.single;
    expect(entry.rpe, 8);
    expect(entry.note, 'Felt sharp');
    expect(entry.planSlotId, host.session.id);
    expect(find.text('Session logged'), findsOneWidget);
    expect(find.text('5 rounds · 45 min · Effort 8 of 10'), findsOneWidget);
    // The plan starts today (Wednesday): Wednesday and Friday are planned
    // this week, and one is done.
    expect(find.text('1 of 2 this week'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('session-finish-done')));
    await tester.pumpAndSettle();
    expect(find.text('Session logged'), findsNothing);
    expect(result, isTrue);
  });

  testWidgets('dismissing without saving logs nothing', (tester) async {
    bool? result;
    final host = await pumpHost(tester, onResult: (saved) => result = saved);
    await open(tester);

    await tester.tap(effort('9'));
    await tester.pump();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(host.state.trainingLog, isEmpty);
    expect(result, isFalse);
  });

  testWidgets('editing a log preselects its effort and note', (tester) async {
    final host = await pumpHost(tester);
    host.plan.complete(host.session, title: 'Skill session', rpe: 8, note: 'x');
    await tester.pump();
    await open(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Effort 8 of 10')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Effort 9 of 10')),
      isSemantics(isSelected: false),
    );
    expect(find.text('x'), findsOneWidget);
    expect(saveEnabled(tester), isTrue);

    await tester.tap(effort('10'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // The same entry is updated, not a second one added.
    expect(host.state.trainingLog.single.rpe, 10);
  });

  testWidgets('a stored effort below 6 shows none selected', (tester) async {
    final host = await pumpHost(tester);
    host.plan.complete(host.session, title: 'Skill session', rpe: 4);
    await tester.pump();
    await open(tester);

    for (final value in [6, 7, 8, 9, 10]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel('Effort $value of 10')),
        isSemantics(isSelected: false),
        reason: '$value',
      );
    }
    expect(saveEnabled(tester), isFalse);

    // Until a choice is made the stored value stays as it was.
    expect(host.state.trainingLog.single.rpe, 4);
    await tester.tap(effort('6'));
    await tester.pump();
    expect(saveEnabled(tester), isTrue);
  });

  testWidgets('effort 10 stays on one line at 200% text on 320 px',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHost(tester);
    await open(tester);

    expect(tester.takeException(), isNull);
    final ten = tester.getSize(effort('10'));
    final nine = tester.getSize(effort('9'));
    // One line of the same style has the same height whatever the digits.
    expect(ten.height, nine.height);
    expect(ten.width, greaterThan(nine.width));
    for (final value in ['6', '7', '8', '9', '10']) {
      final box = find.ancestor(
          of: effort(value), matching: find.byType(ConstrainedBox));
      final size = tester.getSize(box.first);
      expect(size.width, greaterThanOrEqualTo(48), reason: value);
      expect(size.height, greaterThanOrEqualTo(48), reason: value);
    }
    // The note and Save are reachable by scrolling, nothing is clipped away.
    await tester
        .ensureVisible(find.byKey(const ValueKey('session-finish-save')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a read-only account is told and no sheet opens', (tester) async {
    bool? result;
    final host =
        await pumpHost(tester, readOnly: true, onResult: (s) => result = s);
    var blocked = false;
    host.state.onWriteBlocked = () => blocked = true;
    await open(tester);

    expect(blocked, isTrue);
    expect(find.text('How hard was it?'), findsNothing);
    expect(result, isFalse);
  });

  testWidgets('the entry keeps the same data shape as before', (tester) async {
    final host = await pumpHost(tester);
    await open(tester);
    await tester.tap(effort('7'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final entry = host.state.trainingLog.single;
    expect(entry.source, TrainingSource.planned);
    expect(entry.title, 'Skill session');
    expect(entry.rpe, 7);
    expect(entry.note, '');
  });
}
