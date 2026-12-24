import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/bout_sheet.dart';
import '../training/drills/drill.dart';
import '../features/training_plan/presentation/session_cue_labels.dart';
import '../widgets/bout_sheet.dart';
import '../widgets/fit_text.dart';
import '../widgets/press_scale.dart';

/// The measures of the player on this phone. Short phones get one step less
/// of everything, so the clock and the controls never have to scroll.
class PlayerMetrics {
  PlayerMetrics.of(BuildContext context)
      : size = MediaQuery.sizeOf(context),
        top = MediaQuery.paddingOf(context).top,
        bottom = MediaQuery.paddingOf(context).bottom,
        large = AppAccessibility.isLargeText(context),
        compact = MediaQuery.sizeOf(context).height -
                MediaQuery.paddingOf(context).vertical <
            700;

  final Size size;
  final double top;
  final double bottom;
  final bool large;
  final bool compact;

  static const double strip = 6;

  double get pauseHeight => compact ? 72 : 88;
  double get skipHeight => compact ? 64 : 72;
  double get controlsPad => compact ? 12 : 16;

  /// The controls with the home indicator under them.
  double get controls => pauseHeight + 2 * controlsPad + bottom;

  /// Where the session strip ends and the live block starts.
  double get blockTop => top + AppAccessibility.minTouchTarget + strip;

  double get blockPad => compact ? 16 : 24;

  double get workBar => large ? 24 : (compact ? 40 : 64);
  double get restBar => large ? 24 : (compact ? 24 : 48);

  double get textWidth => size.width - 2 * BoutSizes.margin;

  /// The clock fills the width from margin to margin, unless the phone is too
  /// low for that. [long] is for stages of ten minutes and more.
  double clockSize({required bool long}) {
    final byWidth =
        textWidth / (long ? BoutType.clockLong : BoutType.clockShort);
    final byHeight = (size.height - blockTop - controls) * .36;
    return byWidth < byHeight ? byWidth : byHeight;
  }
}

/// Everything behind the words: the paper, the red block of live work, or the
/// blue of rest over the whole screen. When the stage changes, the new ground
/// comes down from the session strip over the old one; everything else is an
/// instant swap.
class PlayerGround extends StatefulWidget {
  const PlayerGround({
    super.key,
    required this.ground,
    required this.stage,
    required this.metrics,
  });

  final BoutGround ground;
  final int stage;
  final PlayerMetrics metrics;

  @override
  State<PlayerGround> createState() => _PlayerGroundState();
}

class _PlayerGroundState extends State<PlayerGround>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wipe =
      AnimationController(vsync: this, duration: BoutSizes.wipe, value: 1);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _wipe, curve: Curves.easeOut);
  BoutGround? _from;

  @override
  void didUpdateWidget(PlayerGround old) {
    super.didUpdateWidget(old);
    if (old.stage != widget.stage &&
        old.ground != widget.ground &&
        !MediaQuery.disableAnimationsOf(context)) {
      _from = old.ground;
      _wipe.forward(from: 0);
    } else if (old.ground != widget.ground) {
      _wipe.value = 1;
    }
  }

  @override
  void dispose() {
    _wipe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _GroundPainter(
          from: _from ?? widget.ground,
          to: widget.ground,
          wipe: _curve,
          top: widget.metrics.blockTop,
          controls: widget.metrics.controls,
        ),
      );
}

class _GroundPainter extends CustomPainter {
  _GroundPainter({
    required this.from,
    required this.to,
    required this.wipe,
    required this.top,
    required this.controls,
  }) : super(repaint: wipe);

  final BoutGround from;
  final BoutGround to;
  final Animation<double> wipe;
  final double top;
  final double controls;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    // The header belongs to the new stage at once.
    canvas.drawRect(
      screen,
      Paint()
        ..color = to == BoutGround.blue ? BoutColors.blue : BoutColors.paper,
    );
    final t = wipe.value;
    if (t < 1) {
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(0, top, size.width, size.height));
      _paint(canvas, size, from);
      canvas
        ..restore()
        ..save()
        ..clipRect(
            Rect.fromLTRB(0, top, size.width, top + (size.height - top) * t));
    }
    _paint(canvas, size, to);
    if (t < 1) canvas.restore();
  }

  void _paint(Canvas canvas, Size size, BoutGround ground) {
    final end = size.height - controls;
    final below = Rect.fromLTRB(0, top, size.width, size.height);
    final block = Rect.fromLTRB(0, top, size.width, end);
    final paper = Paint()..color = BoutColors.paper;
    switch (ground) {
      case BoutGround.blue:
        canvas.drawRect(below, Paint()..color = BoutColors.blue);
      case BoutGround.red:
        canvas
          ..drawRect(below, paper)
          ..drawRect(block, Paint()..color = BoutColors.red);
      case BoutGround.paper:
        final ink = Paint()..color = BoutColors.ink;
        canvas
          ..drawRect(below, paper)
          ..drawRect(
              Rect.fromLTWH(0, end - BoutSizes.ruleThick, size.width,
                  BoutSizes.ruleThick),
              ink);
    }
  }

  @override
  bool shouldRepaint(_GroundPainter old) =>
      old.from != from ||
      old.to != to ||
      old.top != top ||
      old.controls != controls;
}

/// How much of the whole session is behind you: a thin strip under the
/// header.
class SessionStrip extends StatelessWidget {
  const SessionStrip({
    super.key,
    required this.progress,
    required this.label,
    required this.ground,
  });

  final double progress;
  final String label;
  final BoutGround ground;

  @override
  Widget build(BuildContext context) {
    final onBlue = ground == BoutGround.blue;
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('session-progress'),
        height: PlayerMetrics.strip,
        child: ColoredBox(
          color: onBlue ? BoutColors.blueLine : BoutColors.hairline,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: progress,
              heightFactor: 1,
              child: ColoredBox(
                color: onBlue ? BoutColors.white : BoutColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The time left of this stage as a shape: a bar in minutes (or tens of
/// seconds) that empties to the left, once a second, with the clock.
class StageBar extends StatelessWidget {
  const StageBar({
    super.key,
    required this.left,
    required this.length,
    required this.height,
    required this.ground,
  });

  final Duration left;
  final Duration length;
  final double height;
  final BoutGround ground;

  /// What one part of the bar stands for: the smallest of these that gives
  /// twelve parts at most.
  static const List<int> _steps = [1, 10, 60, 300, 600];

  @override
  Widget build(BuildContext context) {
    final seconds = length.inSeconds;
    final step =
        _steps.firstWhere((s) => seconds <= s * 12, orElse: () => _steps.last);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: _BarPainter(
          left: (left.inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0),
          part: seconds == 0 ? 1 : step / seconds,
          ground: ground,
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.left, required this.part, required this.ground});

  final double left;
  final double part;
  final BoutGround ground;

  @override
  void paint(Canvas canvas, Size size) {
    const line = BoutSizes.ruleThick;
    final on = Paint()..color = ground.text;
    final off = Paint()..color = ground.fill;
    final inner =
        Rect.fromLTRB(line, line, size.width - line, size.height - line);
    canvas
      ..drawRect(Offset.zero & size, on)
      ..drawRect(inner, off);
    // A sliver at either end reads as a double line, not as time.
    final gone = inner.width * (1 - left);
    final end = gone < 2 * line ? inner.right : inner.right - gone;
    canvas.drawRect(
        Rect.fromLTRB(inner.left, inner.top, end, inner.bottom), on);
    for (var at = part; at < .999; at += part) {
      final x = inner.left + inner.width * at;
      if ((x - end).abs() < 3 * line) continue;
      canvas.drawRect(
        Rect.fromLTRB(x - line / 2, inner.top, x + line / 2, inner.bottom),
        x < end ? off : on,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.left != left || old.part != part || old.ground != ground;
}

/// The clock. Tabular digits, a colon that is not, and a size that is chosen
/// once for the stage, so nothing moves while it runs. The box is as tall as
/// the digits.
class StageClock extends StatelessWidget {
  const StageClock({
    super.key,
    required this.time,
    required this.size,
    required this.color,
    required this.label,
  });

  final String time;
  final double size;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final parts = time.split(':');
    final height = size * BoutType.digitHeight;
    return SizedBox(
      height: height,
      child: OverflowBox(
        alignment: AlignmentDirectional.topStart,
        minWidth: 0,
        minHeight: 0,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Transform.translate(
          offset: Offset(-size * BoutType.digitBearing, 0),
          child: Baseline(
            baseline: height,
            baselineType: TextBaseline.alphabetic,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: parts.first),
                const TextSpan(text: ':', style: BoutType.colon),
                TextSpan(text: parts.last),
              ]),
              semanticsLabel: label,
              softWrap: false,
              // Already as wide as the screen.
              textScaler: TextScaler.noScaling,
              style: BoutType.clock(size, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// The last seconds of a round: one digit, as big as the block, on a field of
/// its own.
class LastSeconds extends StatelessWidget {
  const LastSeconds({super.key, required this.seconds, required this.label});

  final int seconds;
  final String label;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: BoutColors.white,
        child: LayoutBuilder(builder: (context, constraints) {
          final byHeight = constraints.maxHeight * .84 / BoutType.digitHeight;
          final byWidth = constraints.maxWidth * .84 / BoutType.digitWidth;
          final size = byHeight < byWidth ? byHeight : byWidth;
          final height = size * BoutType.digitHeight;
          return Center(
            child: SizedBox(
              width: size * BoutType.digitWidth,
              height: height,
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minWidth: 0,
                minHeight: 0,
                maxWidth: double.infinity,
                maxHeight: double.infinity,
                child: Baseline(
                  baseline: height,
                  baselineType: TextBaseline.alphabetic,
                  child: Text(
                    '$seconds',
                    semanticsLabel: label,
                    textScaler: TextScaler.noScaling,
                    style: BoutType.clock(size, color: BoutColors.red)
                        .copyWith(letterSpacing: 0),
                  ),
                ),
              ),
            ),
          );
        }),
      );
}

/// The one line to act on, as large as two lines allow.
class CueTitle extends StatelessWidget {
  const CueTitle(this.text,
      {super.key,
      required this.color,
      required this.compact,
      this.alone = false});

  final String text;
  final Color color;
  final bool compact;

  /// Nothing stands under it, so a short name may take the whole width.
  final bool alone;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final scaler = AppAccessibility.heroNumeralScaler(context);
          final style = BoutType.cue(color: color);
          final big = compact ? BoutType.cueAloneCompact : BoutType.cueAlone;
          final oneLine = alone &&
              FitText.widthOf(context, text, BoutType.resize(style, big),
                      scaler: scaler) <=
                  constraints.maxWidth;
          return FitText(
            text,
            style: style,
            sizes: [
              if (oneLine) big,
              ...compact ? BoutType.cueSizesCompact : BoutType.cueSizes,
            ],
            maxLines: 2,
            scaler: scaler,
          );
        },
      );
}

/// The drill of the round. Tap for the full drill, as in the library.
class DrillTitle extends StatelessWidget {
  const DrillTitle({
    super.key,
    required this.drill,
    required this.color,
    required this.compact,
    required this.alone,
    required this.onTap,
  });

  final Drill drill;
  final Color color;
  final bool compact;
  final bool alone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        hint: L.of(context).sessionPlayerOpenDrill(drill.title),
        child: PressScale(
          key: const ValueKey('session-drill-card'),
          onTap: onTap,
          focusBorderRadius: BorderRadius.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: CueTitle(drill.title,
                  color: color, compact: compact, alone: alone),
            ),
          ),
        ),
      );
}

/// The first key points of a drill, one ruled row each.
class KeyPoints extends StatelessWidget {
  const KeyPoints({super.key, required this.drill, required this.ground});

  /// More than this belongs in the drill sheet.
  static const int count = 3;

  final Drill drill;
  final BoutGround ground;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final point in drill.keyPoints.take(count)) ...[
            BoutRule.hair(color: ground.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: BoutSizes.md),
              child: Text(point, style: BoutType.body(color: ground.text)),
            ),
          ],
        ],
      );
}

/// A cue: what it is in the big type, then how to do it.
class CueBlock extends StatelessWidget {
  const CueBlock({
    super.key,
    required this.cue,
    required this.ground,
    required this.compact,
    this.lead = false,
  });

  final SessionCueText cue;
  final BoutGround ground;
  final bool compact;

  /// The cue of a warm-up or cool-down: nobody is punching, so how to do it
  /// is set to be read from the floor.
  final bool lead;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead)
            CueTitle(cue.title, color: ground.text, compact: compact)
          else
            Text(cue.title, style: BoutType.figure(color: ground.text)),
          if (cue.body.isNotEmpty) ...[
            SizedBox(height: lead ? BoutSizes.sm : BoutSizes.xs),
            Text(
              cue.body,
              style: lead
                  ? BoutType.guide(color: ground.text, compact: compact)
                  : BoutType.body(color: ground.text),
            ),
          ],
        ],
      );
}

/// The opt-in for called strikes, off until chosen.
class CallStrikesSwitch extends StatelessWidget {
  const CallStrikesSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.ground,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final BoutGround ground;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final text = ground.text;
    return Column(
      key: const ValueKey('session-call-strikes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BoutRule.hair(color: ground.line),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: BoutSizes.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.sessionPlayerCallStrikes,
                        style: BoutType.rowStrong(color: text)),
                    Text(l.sessionPlayerCallStrikesHint,
                        style: BoutType.small(color: text)),
                  ],
                ),
              ),
              const SizedBox(width: BoutSizes.lg),
              Semantics(
                label: l.sessionPlayerCallStrikes,
                child: Switch(
                  value: value,
                  onChanged: onChanged,
                  trackOutlineWidth:
                      const WidgetStatePropertyAll(BoutSizes.buttonBorder),
                  trackOutlineColor: WidgetStatePropertyAll(text),
                  trackColor: WidgetStateProperty.resolveWith((states) =>
                      states.contains(WidgetState.selected)
                          ? text
                          : ground.fill),
                  thumbColor: WidgetStateProperty.resolveWith((states) =>
                      states.contains(WidgetState.selected)
                          ? ground.fill
                          : text),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What a free account sees in the rest instead of the corner's note: one
/// line, never a lock in the middle of a session.
class CornerTeaserRow extends StatelessWidget {
  const CornerTeaserRow({super.key, required this.color, required this.onTap});

  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: PressScale(
          onTap: onTap,
          pressedScale: 1,
          focusBorderRadius: BorderRadius.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget),
            child: Row(
              children: [
                Expanded(
                  child: Text(L.of(context).timerCornerTeaser,
                      style: BoutType.body(color: color)),
                ),
                const SizedBox(width: BoutSizes.sm),
                Icon(AppIcons.caretRight, size: BoutSizes.icon, color: color),
              ],
            ),
          ),
        ),
      );
}
