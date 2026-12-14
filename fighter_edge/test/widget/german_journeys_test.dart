import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fighter_edge/features/edge_fuel/data/in_memory_edge_fuel_repository.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_enums.dart';
import 'package:fighter_edge/features/edge_fuel/domain/models/nutrition_setup_draft.dart';
import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_screen.dart';
import 'package:fighter_edge/screens/profile_screen.dart';
import 'package:fighter_edge/screens/first_run/first_week_checklist.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_block.dart';
import 'package:fighter_edge/features/training_plan/domain/models/planned_session.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/screens/session_finish_sheet.dart';
import 'package:fighter_edge/screens/training_camp_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_harness.dart';

void main() {
  testWidgets('German setup stays German through health screening',
      (tester) async {
    final repo = await makeRepo(signedIn: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', 'de');
    await tester.pumpWidget(wrapApp(const OnboardingScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Dein Camp, klar geplant.'), findsOneWidget);
    await tester.tap(find.text('Überspringen'));
    await tester.pumpAndSettle();
    expect(find.text('Womit soll Fighter Edge beginnen?'), findsOneWidget);
    await tester.tap(find.text('Technik verbessern'));
    await tester.ensureVisible(find.text('Weiter'));
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(
        find.text('Worauf soll EdgeFuel ausgerichtet sein?'), findsOneWidget);
    await tester.ensureVisible(find.text('Weiter'));
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(find.text('Wo stehst du gerade?'), findsOneWidget);
    // The health check is its own step after the body details.
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.enterText(find.byType(TextField).at(1), '180');
    await tester.enterText(find.byType(TextField).at(2), '80');
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(find.text('Kurzer Gesundheitscheck'), findsOneWidget);
    expect(
        find.text('Ich habe alle Gesundheitsfragen geprüft'), findsOneWidget);
  });

  testWidgets('German Profile labels describe available tools', (tester) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', 'de');
    await tester.pumpWidget(wrapApp(const ProfileScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('Trainingstage'), findsOneWidget);
    expect(find.text('Gewichtsverlauf'), findsOneWidget);
    expect(find.text('Einstellungen, Datenschutz und Konto'), findsOneWidget);
    expect(find.text('Training days'), findsNothing);
  });

  testWidgets('German Train empty week explains when the plan appears',
      (tester) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', 'de');
    await tester.pumpWidget(wrapApp(const TrainingCampScreen(), repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('WOCHE 1'), findsOneWidget);
    expect(find.textContaining('Noch keine Einheiten geplant'), findsOneWidget);
    expect(find.textContaining('No sessions planned yet'), findsNothing);
  });

  testWidgets('German Fuel setup and plan stay localized', (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await makeRepo(signedIn: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', 'de');
    final fuel = InMemoryEdgeFuelRepository();
    await fuel.saveProfileDraft(
      repo.currentUser!.id,
      const NutritionSetupDraft(
        currentStep: 6,
        goal: NutritionGoal.maintain,
        ageYears: 30,
        heightCm: 180,
        currentWeightKg: 80,
        equationProfile: EquationProfile.higherOffset,
        normalActivityLevel: ActivityLevel.moderate,
        screeningStatus: NutritionScreeningStatus.completed,
      ),
    );
    await tester.pumpWidget(
        wrapApp(const EdgeFuelSetupScreen(), repo: repo, edgeFuelRepo: fuel));
    await tester.pumpAndSettle();

    expect(find.text('Schritt 7 von 7 · Prüfen'), findsOneWidget);
    expect(find.text('Dein Plan'), findsOneWidget);
    expect(find.text('Annahmen'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Plan bestätigen'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Plan bestätigen'));
    await tester.pumpAndSettle();
    expect(find.text('So wurde das Ziel berechnet'), findsOneWidget);
    expect(find.text('Erneut einrichten'), findsOneWidget);
  });

  testWidgets('German first week and session dialog use translated copy',
      (tester) async {
    final repo = await makeRepo(signedIn: true, onboarded: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fe_locale', 'de');
    await tester.pumpWidget(wrapApp(
      Scaffold(
        body: FirstWeekChecklist(
          onStartTour: () {},
          onLogMeal: () {},
          onTrain: () {},
        ),
      ),
      repo: repo,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Deine erste Woche'), findsOneWidget);
    expect(find.text('Plan erstellen'), findsOneWidget);
    expect(find.text('30-Sekunden-Rundgang starten'), findsOneWidget);

    await tester.pumpWidget(wrapApp(
      Scaffold(
        body: SessionFinishSheet(
          session: PlannedSession(
            id: '2026-10-23.skill',
            date: DateTime(2026, 10, 23),
            kind: SessionKind.skill,
            intensity: Intensity.moderate,
            titleKey: 'skill',
            estimatedMinutes: 45,
            blocks: const [PlannedBlock(kind: BlockKind.main, minutes: 45)],
          ),
          title: 'Sparring',
        ),
      ),
      repo: repo,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Wie hart war es?'), findsOneWidget);
    expect(find.text('Sparring'), findsOneWidget);
    expect(find.text('6 locker · 10 am Limit'), findsOneWidget);
    expect(find.text('Notiz (optional)'), findsOneWidget);
  });
}
