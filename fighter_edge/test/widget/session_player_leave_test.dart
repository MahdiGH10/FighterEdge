import 'package:fighter_edge/billing/subscription.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/state/app_state.dart';
import 'package:fighter_edge/widgets/poster_type.dart';
import 'package:fighter_edge/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_harness.dart';

void main() {
  final session = PlannedSession(
    id: '2026-10-23.skill',
    date: DateTime(2026, 10, 23),
    kind: SessionKind.skill,
    intensity: Intensity.moderate,
    titleKey: 'skill',
    estimatedMinutes: 6,
    blocks: const [
      PlannedBlock(
        kind: BlockKind.drillRounds,
        rounds: 2,
        workSec: 120,
        restSec: 60,
        drillIds: ['jab'],
      ),
    ],
  );

  Future<void> open(WidgetTester tester, {AppState? state}) async {
    final repo = await makeRepo(signedIn: true, plan: Plan.pro);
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
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  final question = find.text('Leave the session?');
  Finder close() => find.bySemanticsLabel('Close session');

  testWidgets('X pauses and asks; keep going runs on', (tester) async {
    await open(tester);
    await tap(tester, close());
    expect(question, findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);

    await tap(tester, find.text('Keep going'));
    expect(question, findsNothing);
    expect(find.widgetWithText(PrimaryButton, 'Pause'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('system back asks too, and Leave leaves without a log',
      (tester) async {
    final state = AppState();
    await open(tester, state: state);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(question, findsOneWidget);
    expect(find.byType(SessionPlayerScreen), findsOneWidget);

    await tap(tester, find.text('Leave'));
    expect(find.byType(SessionPlayerScreen), findsNothing);
    expect(state.trainingLog, isEmpty);
  });

  testWidgets('a paused session asks and stays paused', (tester) async {
    await open(tester);
    await tap(tester, find.text('Pause'));
    await tap(tester, close());
    expect(question, findsOneWidget);
    await tap(tester, find.text('Keep going'));
    expect(find.widgetWithText(PrimaryButton, 'Resume'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a finished session is left without a question', (tester) async {
    await open(tester);
    while (find.text('Skip').evaluate().isNotEmpty) {
      await tap(tester, find.text('Skip'));
    }
    expect(find.text('Done'), findsOneWidget);
    await tap(tester, close());
    expect(question, findsNothing);
    expect(find.byType(SessionPlayerScreen), findsNothing);
  });

  testWidgets('one event is felt once', (tester) async {
    final felt = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        felt.add('${call.arguments}');
      }
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester);
    // Opening is the tap on Start, not another one in here.
    expect(felt, isEmpty);

    for (final control in ['Pause', 'Resume', 'Skip']) {
      felt.clear();
      await tap(tester, find.text(control));
      expect(felt, hasLength(1), reason: control);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a long German word makes the title smaller, not broken',
      (tester) async {
    late double full;
    late PosterTitleFit fit;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        full = PosterTitle.fit(context, 'Jab', 350).size;
        fit = PosterTitle.fit(context, 'Geschwindigkeitsausdauer heute', 350);
        return const SizedBox.shrink();
      }),
    ));
    expect(fit.size, lessThan(full));
    expect(fit.width, lessThanOrEqualTo(350));
    // Two lines, from the first capitals to the last tails.
    expect(fit.height, lessThan(2 * fit.size));
  });
}
