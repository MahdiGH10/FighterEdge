import 'package:flutter/material.dart';

import '../../features/training_plan/domain/models/planned_block.dart';
import '../../features/training_plan/domain/models/planned_session.dart';
import '../../features/training_plan/domain/models/session_template.dart';
import '../../features/training_plan/presentation/session_cue_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/bout_sheet.dart';
import '../../training/drills/drill_catalog.dart';
import '../../widgets/bout_sheet.dart';
import '../../widgets/fit_text.dart';

/// The running order of a session: a ruled row per block, its minutes in the
/// narrow column on the left. The rows add up to the session's minutes.
///
/// Everything comes from `session.blocks`. A session without blocks (a gym
/// class) has no table.
class ProgramTable extends StatelessWidget {
  const ProgramTable({
    super.key,
    required this.session,
    this.done = false,
    this.quiet = false,
  });

  final PlannedSession session;

  /// A solid tick box stands where the minutes were.
  final bool done;

  /// Another day's session, all in soft ink.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final blocks = session.blocks;
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i == 0) const BoutRule.thin() else const BoutRule.hair(),
          _Row(
            minutes: _minutes(block),
            name: _name(l, block),
            // What the rounds are made of matters on the day they are done.
            detail: done || quiet ? null : _detail(l, block),
            strong: _isRounds(block),
            done: done,
            quiet: quiet,
          ),
        ],
      ],
    );
  }

  static bool _isRounds(PlannedBlock b) =>
      (b.rounds ?? 0) > 0 && (b.workSec ?? 0) > 0;

  static int _minutes(PlannedBlock b) => _isRounds(b)
      ? (b.rounds! * (b.workSec! + (b.restSec ?? 0)) / 60).round()
      : b.minutes ?? 0;

  static String _name(L l, PlannedBlock b) {
    final label = switch (b.kind) {
      BlockKind.warmUp => l.sessionPlayerWarmUp,
      BlockKind.drillRounds => l.trainTabDrills,
      BlockKind.conditioning => l.sessionPlayerConditioning,
      BlockKind.strength => l.sessionPlayerStrength,
      BlockKind.main => l.sessionPlayerMain,
      BlockKind.coolDown => l.sessionPlayerCoolDown,
      BlockKind.easyCardio => l.sessionPlayerEasyCardio,
      BlockKind.mobility => l.sessionPlayerMobility,
      BlockKind.breathing => l.sessionPlayerBreathing,
    };
    if (_isRounds(b)) return '$label, ${l.sessionFinishRounds(b.rounds!)}';
    // A timed conditioning block is the finisher: its first cue names it, so
    // "Conditioning" is not on the sheet twice.
    if (b.kind == BlockKind.conditioning) {
      return _cueTitles(l, b).firstOrNull ?? label;
    }
    return label;
  }

  /// What the rounds are made of, each thing once and in order.
  static String? _detail(L l, PlannedBlock b) {
    if (!_isRounds(b)) return null;
    final titles = b.drillIds.isNotEmpty
        ? [
            for (final id in b.drillIds)
              if (DrillCatalog.byId(id)?.title case final title?) title,
          ]
        : _cueTitles(l, b);
    return titles.isEmpty ? null : titles.toSet().join(', ');
  }

  static List<String> _cueTitles(L l, PlannedBlock b) => [
        for (final key in b.cueKeys)
          if (SessionCueLabels.text(l, key) case final text?)
            SessionCueText.parse(text).title,
      ];
}

class _Row extends StatelessWidget {
  const _Row({
    required this.minutes,
    required this.name,
    required this.detail,
    required this.strong,
    required this.done,
    required this.quiet,
  });

  final int minutes;
  final String name;
  final String? detail;
  final bool strong;
  final bool done;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final soft = BoutColors.soft(context);
    final color = quiet ? soft : BoutColors.ink;
    // The minutes are already the biggest thing in the row: they grow a
    // little with the text size, and leave the width to the words.
    final scaler = AppAccessibility.heroNumeralScaler(context);
    // The tick stands in the middle of the first line of the name.
    final tickTop = 4 +
        (MediaQuery.textScalerOf(context).scale(BoutSizes.rowLine) -
                BoutSizes.rowTick) /
            2;
    final column = scaler.scale(BoutSizes.minuteColumn);
    final nameStyle =
        strong ? BoutType.rowStrong(color: color) : BoutType.row(color: color);
    return MergeSemantics(
      child: Semantics(
        label: done ? null : l.planSessionMinutes(minutes),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: BoutSizes.sm),
          child: Row(
            crossAxisAlignment:
                done ? CrossAxisAlignment.start : CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: column,
                child: done
                    ? Padding(
                        padding: EdgeInsets.only(top: tickTop),
                        child: const Align(
                          alignment: AlignmentDirectional.centerEnd,
                          heightFactor: 1,
                          child: BoutTick(done: true, size: BoutSizes.rowTick),
                        ),
                      )
                    : ExcludeSemantics(
                        child: Text(
                          '$minutes',
                          textAlign: TextAlign.end,
                          textScaler: scaler,
                          style: BoutType.minutes(color: color),
                        ),
                      ),
              ),
              const SizedBox(width: BoutSizes.minuteGap),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: done ? 4 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(name, style: nameStyle),
                      if (detail != null)
                        Text(detail!, style: BoutType.small(color: soft)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
