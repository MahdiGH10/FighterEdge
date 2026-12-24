import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';

/// Time left or work done: a solid rule inside an outline. The app has no other
/// way to draw progress. A number beside it says the same, so it is silent for
/// a screen reader; without one, wrap it in [Semantics].
class PosterBar extends StatelessWidget {
  const PosterBar({super.key, required this.value, this.height});

  /// 0 to 1.
  final double value;

  /// Null takes the size for this phone, as in the live player.
  final double? height;

  /// Under a line of text, in a list or a setup header.
  const PosterBar.thin({super.key, required this.value})
      : height = PosterTokens.barThin;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    return ExcludeSemantics(
      child: Container(
        height: height ?? PosterMetrics.of(context).bar,
        // Over the fill, so no seam shows between the two.
        foregroundDecoration: BoxDecoration(
          border: Border.all(
              color: color,
              width: height == PosterTokens.barThin
                  ? PosterTokens.rule
                  : PosterTokens.outline),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}

/// One block for each planned session, solid once it is done. The words beside
/// it ("1 of 4 done") say the same to a screen reader.
class WeekBlocks extends StatelessWidget {
  const WeekBlocks({super.key, required this.completed, required this.planned});

  final int completed;
  final int planned;

  /// Weeks with more sessions than this get narrower blocks.
  static const int _full = 4;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    final count = math.max(planned, completed);
    const span = _full * PosterTokens.weekBlockWidth +
        (_full - 1) * PosterTokens.weekBlockGap;
    final width = count <= _full
        ? PosterTokens.weekBlockWidth
        : (span - (count - 1) * PosterTokens.weekBlockGap) / count;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: PosterTokens.weekBlockGap),
            Container(
              width: width,
              height: PosterTokens.weekBlockHeight,
              decoration: BoxDecoration(
                color: i < completed ? color : null,
                border: Border.all(color: color, width: PosterTokens.outline),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One line of a [MinutesTable]: a block of the session and what is in it.
@immutable
class MinutesEntry {
  const MinutesEntry(this.minutes, this.name, {this.detail});

  /// Already in words, with its unit: "36 min".
  final String minutes;
  final String name;

  /// The drills inside the block, on a second line.
  final String? detail;
}

/// What a session is made of: minutes in one column on the right, the name of
/// each block beside it and its drills under the name, a hairline between rows.
/// At large text the minutes go under the name.
class MinutesTable extends StatelessWidget {
  const MinutesTable({super.key, required this.entries});

  final List<MinutesEntry> entries;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final stacked = AppAccessibility.isLargeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, entry) in entries.indexed) ...[
          if (index > 0)
            SizedBox(
                height: Insets.hairline, child: ColoredBox(color: ink.track)),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.name,
                            style: PosterType.strong(color: ink.text)),
                        if (entry.detail case final detail?)
                          Text(detail,
                              style: PosterType.secondary(color: ink.soft)),
                        if (stacked)
                          Text(entry.minutes,
                              style: PosterType.rowFigure(color: ink.text)),
                      ],
                    ),
                  ),
                  if (!stacked) ...[
                    const SizedBox(width: Insets.md),
                    Text(entry.minutes,
                        style: PosterType.rowFigure(color: ink.text)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The app's switch in the ink of the sheet it is on. Material's own [Switch]
/// already looks like this on ink, through the theme; use this one wherever the
/// ground can be yellow. Say what it switches with [label].
class PosterSwitch extends StatelessWidget {
  const PosterSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      label: label,
      child: Switch(
        value: value,
        activeTrackColor: ink.text,
        activeThumbColor: ink.ground,
        inactiveTrackColor: ink.ground,
        inactiveThumbColor: ink.text,
        trackOutlineColor: WidgetStatePropertyAll(ink.text),
        onChanged: onChanged,
      ),
    );
  }
}
