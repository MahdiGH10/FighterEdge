import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../privacy/data_consent.dart';

/// A device-only draft for an unfinished, consented onboarding flow.
/// Each account has its own key; account deletion removes that key.
///
/// Someone who has not made an account yet (value before account) has one
/// more draft, the guest draft. It never leaves the phone: it is read back
/// into the new account's setup once the account exists, and removed then.
class OnboardingDraftStore {
  const OnboardingDraftStore();

  static String key(String userId) => 'fe_onboarding_draft.v1.$userId';

  /// A different prefix from [key], so no account id can ever land on it.
  static const guestKey = 'fe_guest_onboarding_draft.v1';

  /// A guest draft nobody came back to is dropped after this long: it holds
  /// body measurements, so it is not kept on the phone indefinitely.
  static const guestMaxAge = Duration(days: 30);

  /// The draft entry that records the guest's local consent: the purpose and
  /// the wording version agreed to. It becomes the account's consent record
  /// (with the server's time) when the account is created.
  static Map<String, Object> guestConsentRecord() => {
        'purpose': DataConsentPurpose.healthData.key,
        'version': DataConsentPurpose.healthData.currentVersion,
      };

  /// Whether [draft] holds a guest consent that still covers the wording the
  /// app shows today. An older version means the person is asked again.
  static bool coversCurrentConsent(Map<String, dynamic>? draft) {
    final record = draft?['consent'];
    if (record is! Map) return false;
    final version = record['version'];
    return record['purpose'] == DataConsentPurpose.healthData.key &&
        version is num &&
        version >= DataConsentPurpose.healthData.currentVersion;
  }

  Future<Map<String, dynamic>?> read(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key(userId));
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String userId, Map<String, dynamic> draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key(userId), jsonEncode(draft));
    } catch (_) {
      // The current screen still works when device storage is unavailable.
    }
  }

  Future<void> clear(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key(userId));
    } catch (_) {
      // Server completion remains authoritative.
    }
  }

  // ---- Guest draft: before any account exists ----

  /// The guest's draft, or null when there is none, it is unreadable or it is
  /// older than [guestMaxAge] (an old one is deleted on the way).
  Future<Map<String, dynamic>?> readGuest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(guestKey);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final savedAt = decoded['savedAtMs'];
      final age = savedAt is int
          ? clock.now().difference(DateTime.fromMillisecondsSinceEpoch(savedAt))
          : null;
      if (age == null || age > guestMaxAge) {
        await prefs.remove(guestKey);
        return null;
      }
      return decoded;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeGuest(Map<String, dynamic> draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        guestKey,
        jsonEncode({
          ...draft,
          'savedAtMs': clock.now().millisecondsSinceEpoch,
        }),
      );
    } catch (_) {
      // The setup still works when device storage is unavailable.
    }
  }

  /// Whether any guest draft is stored, fresh or not, without parsing it.
  Future<bool> hasGuest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(guestKey);
    } catch (_) {
      return false;
    }
  }

  Future<void> clearGuest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(guestKey);
    } catch (_) {
      // The account's own answers are authoritative from here on.
    }
  }
}
