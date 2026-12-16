import '../../../l10n/gen/app_localizations.dart';

/// A cue as the player shows it: a short [title] and what to do ([body]).
class SessionCueText {
  const SessionCueText(this.title, this.body);

  final String title;
  final String body;

  /// Every cue string is written "Title: what to do". A string with no
  /// colon is all title.
  static SessionCueText parse(String text) {
    final at = text.indexOf(': ');
    if (at <= 0) return SessionCueText(text, '');
    return SessionCueText(
      text.substring(0, at),
      text.substring(at + 2).trim(),
    );
  }
}

/// Words for the cue keys of the template set. The domain only knows the
/// keys; this is the one place they become text.
class SessionCueLabels {
  SessionCueLabels._();

  /// The text for [key], or null when this build has none (a key from a
  /// later template set).
  static String? text(L l, String key) => switch (key) {
        'cueWarmUpEasy' => l.cueWarmUpEasy,
        'cueWarmUpMobility' => l.cueWarmUpMobility,
        'cueFinisherCore' => l.cueFinisherCore,
        'cueFinisherForm' => l.cueFinisherForm,
        'cueCoolDownWalk' => l.cueCoolDownWalk,
        'cueCoolDownStretch' => l.cueCoolDownStretch,
        'cueCondBag' => l.cueCondBag,
        'cueCondShadow' => l.cueCondShadow,
        'cueIntervalSprawl' => l.cueIntervalSprawl,
        'cueIntervalBag' => l.cueIntervalBag,
        'cueIntervalShadow' => l.cueIntervalShadow,
        'cueStrengthSquat' => l.cueStrengthSquat,
        'cueStrengthPushUp' => l.cueStrengthPushUp,
        'cueStrengthRow' => l.cueStrengthRow,
        'cueStrengthHinge' => l.cueStrengthHinge,
        'cueStrengthSplitSquat' => l.cueStrengthSplitSquat,
        'cueStrengthPlank' => l.cueStrengthPlank,
        'cueRecoveryCardio' => l.cueRecoveryCardio,
        'cueRecoveryHips' => l.cueRecoveryHips,
        'cueRecoveryShoulders' => l.cueRecoveryShoulders,
        'cueRecoveryBreathing' => l.cueRecoveryBreathing,
        _ => null,
      };
}
