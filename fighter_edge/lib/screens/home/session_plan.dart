import 'package:flutter/widgets.dart';

import '../../features/training_plan/domain/models/planned_block.dart';
import '../../features/training_plan/domain/models/session_template.dart';
import '../../features/training_plan/presentation/session_cue_labels.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_accessibility.dart';
import '../../theme/app_theme.dart';
import '../../theme/mat_theme.dart';
import '../../training/drills/drill_catalog.dart';
import '../../widgets/mat_floor.dart';

/// What a planned block is, in words: how long, what, and with which drills.
class BlockLine {
  const BlockLine({
    required this.minutes,
    required this.name,
    required this.hasRounds,
    this.contents,
  });

  final int minutes;
  final String name;
  final bool hasRounds;

  /// The drills or exercises of a rounds block, in order.
  final String? contents;

  static BlockLine of(L l, PlannedBlock block) {
    final rounds = block.rounds ?? 0;
    final hasRounds = rounds > 0 && (block.workSec ?? 0) > 0;
    final cues = [
      for (final key in block.cueKeys)
        if (SessionCueLabels.text(l, key) case final text?)
          SessionCueText.parse(text).title,
    ];
    if (!hasRounds) {
      return BlockLine(
        minutes: block.minutes ?? 0,
        // A timed conditioning block is named after what is done in it, so
        // the word does not stand in the list twice.
        name: block.kind == BlockKind.conditioning && cues.isNotEmpty
            ? cues.first
            : _kind(l, block.kind)!,
        hasRounds: false,
      );
    }
    final count = l.sessionFinishRounds(rounds);
    final kind = _kind(l, block.kind);
    final contents = {
      for (final id in block.drillIds)
        if (DrillCatalog.byId(id) case final drill?) drill.title,
      if (block.drillIds.isEmpty) ...cues,
    };
    return BlockLine(
      minutes:
          (rounds * ((block.workSec ?? 0) + (block.restSec ?? 0)) / 60).round(),
      name: kind == null ? count : '$kind, $count',
      hasRounds: true,
      contents: contents.isEmpty ? null : contents.join(', '),
    );
  }

  /// Null for drill rounds: "6 rounds" says it.
  static String? _kind(L l, BlockKind kind) => switch (kind) {
        BlockKind.warmUp => l.sessionPlayerWarmUp,
        BlockKind.drillRounds => null,
        BlockKind.conditioning => l.sessionPlayerConditioning,
        BlockKind.strength => l.sessionPlayerStrength,
        BlockKind.main => l.sessionPlayerMain,
        BlockKind.coolDown => l.sessionPlayerCoolDown,
        BlockKind.easyCardio => l.sessionPlayerEasyCardio,
        BlockKind.mobility => l.sessionPlayerMobility,
        BlockKind.breathing => l.sessionPlayerBreathing,
      };
}

/// The session's blocks as a list. Each row starts with a cut of the floor
/// above it, so the picture explains itself.
class SessionPlan extends StatelessWidget {
  const SessionPlan({super.key, required this.blocks});

  final List<PlannedBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final large = AppAccessibility.isLargeText(context);
    final lines = [for (final block in blocks) BlockLine.of(l, block)];
    final minuteStyle = MatType.minutes();
    var minuteWidth = 0.0;
    for (final line in lines) {
      final width = MatMeasure.width(
          context, l.planSessionMinutes(line.minutes), minuteStyle);
      if (width > minuteWidth) minuteWidth = width;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Insets.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FloorSwatch(
                    rounds: line.hasRounds,
                    // Centred on the first line of text, however large.
                    lineHeight: MediaQuery.textScalerOf(context).scale(28),
                  ),
                  const SizedBox(width: Insets.md),
                  if (!large) ...[
                    SizedBox(
                      width: minuteWidth,
                      child: Text(l.planSessionMinutes(line.minutes),
                          style: minuteStyle),
                    ),
                    const SizedBox(width: Insets.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (large)
                          Text(l.planSessionMinutes(line.minutes),
                              style: minuteStyle),
                        Text(line.name, style: MatType.row()),
                        if (line.contents case final contents?)
                          Text(contents, style: MatType.secondary()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
