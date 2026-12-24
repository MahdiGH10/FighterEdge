import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import 'poster_section.dart';

/// "Trial · N days left", one quiet row at the end of the sheet. It is about
/// the account, not about today, so it never comes before the training.
class TrialChip extends StatelessWidget {
  const TrialChip({super.key, required this.daysLeft, this.onTap});

  final int daysLeft;

  /// Where a tap goes (usually the paywall). Null leaves a plain line.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => PosterRow(
        title: L.of(context).trialChipDaysLeft(daysLeft),
        onTap: onTap,
      );
}
