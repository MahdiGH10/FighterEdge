@Tags(['design'])
library;

import 'package:fighter_edge/features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_path_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_setup_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/screens/fight_week_screen.dart';
import 'package:fighter_edge/features/fight_camp/presentation/widgets/fight_countdown_card.dart';
import 'package:fighter_edge/features/weekly_review/presentation/weekly_review_screen.dart';
import 'package:fighter_edge/screens/auth/auth_gate.dart';
import 'package:fighter_edge/screens/home_shell.dart';
import 'package:fighter_edge/screens/legal_screen.dart';
import 'package:fighter_edge/screens/notifications/notification_settings_screen.dart';
import 'package:fighter_edge/screens/reaction_drill_screen.dart';
import 'package:fighter_edge/screens/round_timer_screen.dart';
import 'package:fighter_edge/screens/session_player_screen.dart';
import 'package:fighter_edge/screens/settings_screen.dart';
import 'package:fighter_edge/screens/weight_tracker_screen.dart';
import 'package:fighter_edge/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness/assets.dart';
import 'harness/config.dart';
import 'harness/driver.dart';
import 'harness/screens.dart';
import 'harness/world.dart';

/// The app as a person uses it, on fake data, in both languages. Steps go by
/// keys and l10n strings, so a restyle does not break them; a step that no
/// longer exists does, on purpose.
void main() {
  setUpAll(loadAppFonts);

  for (final lang in const ['en', 'de']) {
    group(lang, () {
      _flow('start, pause, resume, finish and log a session', lang, (d) async {
        final w = await _signedIn(d);
        final before = w.state.trainingLog.length;

        // From Home when it can start a session, otherwise through Train.
        final onHome = d.key('home-start-session');
        if (onHome.evaluate().isNotEmpty) {
          await d.tap(onHome, settle: false);
        } else {
          await _tab(d, d.l.navTrain);
          await d.tap(d.key('train-start-session'), settle: false);
        }
        await d.wait(const Duration(seconds: 1));
        expect(find.byType(SessionPlayerScreen), findsOneWidget);

        await d.wait(const Duration(seconds: 30));
        await d.tap(d.label(d.l.sessionPlayerPause));
        final paused = _playerTexts();
        await d.wait(const Duration(seconds: 20));
        expect(_playerTexts(), paused, reason: 'the clock ran while paused');

        await d.tap(d.label(d.l.sessionPlayerResume), settle: false);
        await d.wait(const Duration(seconds: 20));
        expect(_playerTexts(), isNot(paused), reason: 'resume did nothing');

        await d.tap(d.label(d.l.sessionPlayerFinish));
        await d.tap(find.descendant(
            of: d.key('session-finish-effort'), matching: find.text('7')));
        await d.tap(d.key('session-finish-save'));
        await d.tap(d.key('session-finish-done'));
        expect(w.state.trainingLog.length, before + 1);
        expect(find.byType(SessionPlayerScreen), findsNothing);
        expect(find.byType(HomeShell), findsOneWidget);
      });

      _flow('open every screen and go back', lang, (d) async {
        final w = await _signedIn(d);
        final l = d.l;

        await _visit(d, find.byType(AddFightRow), FightSetupScreen);

        await _tab(d, l.navTrain);
        await _visit(d, d.label(l.timerTitle), RoundTimerScreen);
        await _sheet(d, d.key('primary-session-log'));
        await d.tap(d.label(l.trainTabReaction));
        await _sheet(d, d.key('reaction-change'));
        await _visit(d, d.key('reaction-start'), ReactionDrillScreen);
        await d.tap(d.label(l.trainTabDrills));
        await d.tap(d.label(l.trainTabHistory));
        await d.tap(d.label(l.trainTabWeek));

        await _tab(d, l.navFuel);
        await _sheet(d, d.key('fuel-log-food'));
        await _visit(d, d.label(l.nutritionViewPlan), EdgeFuelPlanScreen);
        await d.tap(d.label(l.nutritionTabMeals));
        await d.tap(d.label(l.nutritionTabToday));

        await _tab(d, l.navProfile);
        await _visit(d, d.label(l.profileWeightTracker), WeightTrackerScreen);
        await d.tap(d.label(l.settingsTitle));
        expect(find.byType(SettingsScreen), findsOneWidget);
        await _sheet(d, d.label(l.settingsLanguage));
        await _visit(
            d, d.label(l.settingsNotifications), NotificationSettingsScreen);
        await _sheet(d, d.label(l.settingsNutritionDisplay));
        await _sheet(d, d.label(l.settingsChangePassword));
        for (final legal in [
          l.settingsTerms,
          l.settingsPrivacy,
          l.settingsEthics,
        ]) {
          await _visit(d, d.label(legal), LegalScreen);
        }
        await _sheet(d, d.label(l.settingsDeleteAccount));
        await _back(d);
        expect(find.byType(SettingsScreen), findsNothing);

        // With a fight on the calendar Home leads to the weight path.
        await _tab(d, l.navHome);
        await w.addFight(daysToWeighIn: 40, limit: 75);
        await d.settle();
        await _visit(d, find.byType(FightCountdownCard), FightPathScreen);
      });

      _flow('fight week and weekly review open from Home', lang, (d) async {
        final w = await _signedIn(d, Scenario.reviewWeek);
        await _visit(d, d.label(d.l.weeklyCardReview), WeeklyReviewScreen);
        await w.addFight(daysToWeighIn: 3, limit: 76.5);
        await d.settle();
        await _visit(d, find.byType(FightCountdownCard), FightWeekScreen);
      });
    });
  }
}

void _flow(String name, String lang, Future<void> Function(Driver d) walk) {
  testWidgets(name, (tester) async {
    final problems = await Driver.run(
      tester,
      ScreenEntry(
        'flow',
        name,
        screen: 'Flow',
        source: '',
        use: Use.daily,
        from: '',
        open: walk,
      ),
      ShotConfig(
        size: DesignSize.medium,
        scale: 1,
        lang: lang,
        theme: designThemes.first,
      ),
    );
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

Future<World> _signedIn(Driver d,
    [Scenario scenario = Scenario.trainingDay]) async {
  final w = await World.build(scenario: scenario, lang: d.config.lang);
  await d.openWorld(w, const AuthGate());
  expect(find.byType(HomeShell), findsOneWidget);
  return w;
}

Future<void> _tab(Driver d, String name) => d.tap(
    find.descendant(of: find.byType(AppBottomNav), matching: d.label(name)));

Future<void> _back(Driver d) async {
  await d.tester.binding.handlePopRoute();
  await d.settle();
}

/// Opens [screen] and leaves it with the back gesture.
Future<void> _visit(Driver d, Finder door, Type screen) async {
  await d.tap(door);
  expect(find.byType(screen), findsOneWidget, reason: 'opening $door');
  await _back(d);
  // A running drill asks before it lets go.
  final leave = d.label(d.l.reactionLeaveConfirm);
  if (leave.evaluate().isNotEmpty) await d.tap(leave);
  expect(find.byType(screen), findsNothing, reason: 'back from $screen');
}

/// Opens a sheet or dialog and closes it with the back gesture.
Future<void> _sheet(Driver d, Finder door) async {
  final open = find.byWidgetPredicate((w) => w is BottomSheet || w is Dialog);
  await d.tap(door);
  expect(open, findsOneWidget, reason: 'opening $door');
  await _back(d);
  expect(open, findsNothing, reason: 'closing $door');
}

List<String?> _playerTexts() => [
      for (final e in find
          .descendant(
              of: find.byType(SessionPlayerScreen), matching: find.byType(Text))
          .evaluate())
        (e.widget as Text).data,
    ];
