import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fighter_edge/privacy/data_consent.dart';
import 'package:fighter_edge/screens/onboarding/onboarding_draft_store.dart';

void main() {
  const store = OnboardingDraftStore();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('guest draft', () {
    test('is kept on the phone and read back', () async {
      expect(await store.readGuest(), isNull);
      await store.writeGuest({'step': 4, 'campGoal': 'Gain muscle'});
      final draft = await store.readGuest();
      expect(draft!['step'], 4);
      expect(draft['campGoal'], 'Gain muscle');
      expect(await store.hasGuest(), isTrue);
    });

    test('is cleared on its own, leaving account drafts alone', () async {
      await store.write('fighter-a', {'step': 2});
      await store.writeGuest({'step': 5});
      await store.clearGuest();
      expect(await store.readGuest(), isNull);
      expect(await store.hasGuest(), isFalse);
      expect(await store.read('fighter-a'), {'step': 2});
    });

    test('never shares a key with an account', () async {
      // Even an account that happened to be called "guest".
      await store.writeGuest({'step': 5});
      expect(await store.read('guest'), isNull);
      expect(OnboardingDraftStore.key('guest'),
          isNot(OnboardingDraftStore.guestKey));
      await store.clear('guest');
      expect(await store.readGuest(), isNotNull);
    });

    test('is dropped after 30 days, and deleted when found stale', () async {
      final saved = DateTime(2026, 11, 1);
      await withClock(Clock.fixed(saved), () => store.writeGuest({'step': 1}));

      final nearly = saved.add(const Duration(days: 29));
      expect(await withClock(Clock.fixed(nearly), store.readGuest), isNotNull);

      final late = saved.add(const Duration(days: 31));
      expect(await withClock(Clock.fixed(late), store.readGuest), isNull);
      expect(await store.hasGuest(), isFalse,
          reason: 'an old draft is removed, not just ignored');
    });

    test('an unreadable draft reads as none', () async {
      SharedPreferences.setMockInitialValues(
          {OnboardingDraftStore.guestKey: 'not json'});
      expect(await store.readGuest(), isNull);
    });
  });

  group('guest consent record', () {
    test('names the purpose and the wording version', () {
      expect(OnboardingDraftStore.guestConsentRecord(), {
        'purpose': 'healthData',
        'version': DataConsentPurpose.healthData.currentVersion,
      });
    });

    test('covers the current wording, and only that or newer', () {
      Map<String, dynamic> draftWith(Object purpose, Object version) => {
            'consent': {'purpose': purpose, 'version': version},
          };
      final current = DataConsentPurpose.healthData.currentVersion;
      expect(
        OnboardingDraftStore.coversCurrentConsent(
            draftWith('healthData', current)),
        isTrue,
      );
      expect(
        OnboardingDraftStore.coversCurrentConsent(
            draftWith('healthData', current + 1)),
        isTrue,
      );
      expect(
        OnboardingDraftStore.coversCurrentConsent(
            draftWith('healthData', current - 1)),
        isFalse,
        reason: 'an older wording is asked again',
      );
      expect(
        OnboardingDraftStore.coversCurrentConsent(
            draftWith('somethingElse', current)),
        isFalse,
      );
      expect(OnboardingDraftStore.coversCurrentConsent(null), isFalse);
      expect(OnboardingDraftStore.coversCurrentConsent({}), isFalse);
      expect(
        OnboardingDraftStore.coversCurrentConsent({'consent': 'yes'}),
        isFalse,
      );
    });
  });
}
