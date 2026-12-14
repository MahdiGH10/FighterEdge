import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/state/first_run_controller.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('begin with the Day 1 flag keeps it through a slow load', () async {
    final c = FirstRunController()..setUser('u1');
    // Setup finishes before the saved flags have been read.
    await c.begin(dayOne: true);
    await Future<void>.delayed(Duration.zero);
    expect(c.loaded, isTrue);
    expect(c.isActive, isTrue);
    expect(c.dayOnePending, isTrue);
  });

  test('the flag is spent once and stays spent after a restart', () async {
    final c = FirstRunController()..setUser('u1');
    await c.begin(dayOne: true);
    c.markDayOneShown();
    expect(c.dayOnePending, isFalse);
    await Future<void>.delayed(Duration.zero);

    final again = FirstRunController()..setUser('u1');
    await Future<void>.delayed(Duration.zero);
    expect(again.loaded, isTrue);
    expect(again.isActive, isTrue);
    expect(again.dayOnePending, isFalse);
  });

  test('a setup without the trial never offers Day 1', () async {
    final c = FirstRunController()..setUser('u1');
    await c.begin();
    expect(c.dayOnePending, isFalse);
  });

  test('the flag belongs to one account', () async {
    final c = FirstRunController()..setUser('u1');
    await c.begin(dayOne: true);
    c.setUser('u2');
    await Future<void>.delayed(Duration.zero);
    expect(c.dayOnePending, isFalse);
  });
}
