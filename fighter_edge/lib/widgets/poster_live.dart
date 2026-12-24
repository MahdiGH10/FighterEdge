import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'poster_parts.dart';
import 'poster_type.dart';
import 'press_scale.dart';
import 'primary_button.dart';

/// The frame of a screen that runs a clock (session player, round timer): the
/// ground that says work, rest or paused, the header, the page, and the one
/// control as wide as the phone. See `design/DESIGN.md` 7.2.
class LiveSheet extends StatelessWidget {
  const LiveSheet({
    super.key,
    required this.ink,
    required this.header,
    required this.child,
    required this.footLabel,
    required this.onFoot,
  });

  final PosterInk ink;
  final Widget header;
  final Widget child;

  /// Pause, Resume or Finish. Alone at the foot in every state.
  final String footLabel;
  final VoidCallback onFoot;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ink.overlay,
      child: Scaffold(
        backgroundColor: ink.ground,
        body: PosterWipe(
          ink: ink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: inset.top),
              header,
              Expanded(child: child),
              PrimaryButton(
                footLabel,
                scale: ButtonScale.foot,
                expand: true,
                bottomInset: inset.bottom,
                onPressed: onFoot,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Leave on the left, one word on the right, both on the sheet's margins.
class LiveHeader extends StatelessWidget {
  const LiveHeader({
    super.key,
    required this.closeLabel,
    required this.onClose,
    this.actionLabel,
    this.onAction,
  });

  final String closeLabel;
  final VoidCallback onClose;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The empty edge of the X inside its own glyph box, as a share of its size:
  /// the strokes start on the margin, not the box.
  static const double _glyphEdge = .19;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      child: Row(
        children: [
          _HeaderAction(
            label: closeLabel,
            alignment: AlignmentDirectional.centerStart,
            onTap: onClose,
            child: Transform.translate(
              offset: const Offset(-IconSizes.statusGlyph * _glyphEdge, 0),
              child:
                  Icon(AppIcons.x, size: IconSizes.statusGlyph, color: color),
            ),
          ),
          if (actionLabel case final label?)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _HeaderAction(
                  label: label,
                  alignment: AlignmentDirectional.centerEnd,
                  onTap: onAction!,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: PosterType.button(color: color)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A header control: a 48 pt target with its mark on the sheet's margin.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.label,
    required this.alignment,
    required this.onTap,
    required this.child,
  });

  final String label;
  final AlignmentGeometry alignment;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: PressScale(
          onTap: onTap,
          focusBorderRadius: BorderRadius.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppAccessibility.minTouchTarget,
              minHeight: AppAccessibility.minTouchTarget,
              maxHeight: AppAccessibility.minTouchTarget,
            ),
            child: Align(
              alignment: alignment,
              widthFactor: 1,
              heightFactor: 1,
              child: child,
            ),
          ),
        ),
      );
}

/// A thin strip across the sheet for the whole session. It stays where the
/// athlete left it while paused.
class LiveStrip extends StatelessWidget {
  const LiveStrip({super.key, required this.progress, required this.label});

  /// 0 to 1.
  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      label: label,
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: SizedBox(
        height: PosterTokens.strip,
        child: ColoredBox(
          color: ink.track,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: progress,
              heightFactor: 1,
              child: ColoredBox(color: ink.display),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a [LiveStage] shows under its time bar.
@immutable
class LiveBody {
  const LiveBody({
    required this.children,
    this.stops = const [],
    this.extras = const [],
  });

  /// The first child is what the stage is about; the rest is one swipe away.
  final List<Widget> children;

  /// Heights, smallest first, at which the first child can end without cutting
  /// a line of text. The last one shows all of it.
  final List<double> stops;

  /// Where the children after it end. The clock gives way a little when that
  /// lets one more of them in, instead of leaving a hole.
  final List<double> extras;
}

/// One stage of a clock, the same from top to bottom in work, rest, paused and
/// the last ten seconds, so that nothing jumps: the phase word with Skip at its
/// right, the round, the clock, the bar, and what to do.
///
/// When the phone is short the clock gives way to what to do, down to
/// [PosterTokens.clockFloor].
class LiveStage extends StatelessWidget {
  const LiveStage({
    super.key,
    required this.id,
    required this.phase,
    required this.round,
    required this.skipLabel,
    required this.onSkip,
    this.skipHaptic,
    required this.time,
    required this.longest,
    required this.timeLabel,
    required this.left,
    this.lastDigit,
    this.isRest = false,
    this.nextUp,
    this.nextUpKey,
    required this.body,
  });

  /// Changes with the stage: a new one starts at its first line.
  final Object id;

  /// "WORK", "Rest", "Paused", "Warm-up".
  final String phase;

  /// "Drill round 1 of 3", "10 min".
  final String round;
  final String skipLabel;
  final VoidCallback onSkip;

  /// What Skip itself is felt as; null when the change of stage is.
  final VoidCallback? skipHaptic;

  final String time;

  /// The time the clock started at. It sets the height of the digits.
  final String longest;

  /// The time in words for a screen reader.
  final String timeLabel;

  /// Share of the stage (or of the last ten seconds) that is left, 0 to 1.
  final double left;

  /// The last ten seconds of a round: one digit in place of the clock.
  final int? lastDigit;

  /// A rest has a smaller clock: the corner's note needs the room.
  final bool isRest;

  /// Stays directly above the foot while it takes at most two lines. From 140%
  /// text on, or when it is longer, [body] gets it to put under the note.
  final String? nextUp;
  final Key? nextUpKey;

  final LiveBody Function(
      BuildContext context, double width, double room, Widget? nextUp) body;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final metrics = PosterMetrics.of(context);
    final compact = metrics.compact;
    final gap = compact ? Insets.md : Insets.lg;
    final usable = media.size.height - media.padding.vertical;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final text = nextUp;
          final pinned = text != null &&
              !AppAccessibility.isLargeText(context) &&
              LiveNextUp.linesOf(context, text, width) <= 2;
          final nextWidget =
              text == null ? null : LiveNextUp(text, textKey: nextUpKey);
          final next = pinned
              ? LiveNextUp.heightOf(context, text, width) +
                  (compact ? Insets.sm : Insets.md)
              : 0.0;
          final fixed = PosterTokens.phaseRow +
              PosterFact.slotOf(context) +
              4 * gap +
              metrics.bar +
              LiveScroll.height +
              next;
          final free = constraints.maxHeight - fixed;
          final content = body(context, width, free - PosterTokens.clockFloor,
              pinned ? null : nextWidget);

          // The clock first: as tall as its share, or as the words allow.
          final share = !isRest
              ? usable * PosterTokens.clockShare
              : compact
                  ? PosterTokens.restClockCompact
                  : usable * PosterTokens.restClockShare;
          final most = PosterClock.heightOf(longest, width, share);
          final words = content.stops
                  .where((stop) => free - stop >= PosterTokens.clockFloor)
                  .lastOrNull ??
              content.stops.firstOrNull ??
              0;
          // On the narrowest phones the width alone can ask for less.
          final least = math.min(PosterTokens.clockLeast, most);
          var clock = (free - words).clamp(least, most).toDouble();
          if (words == content.stops.lastOrNull) {
            final more = content.extras
                .where((end) => free - end >= clock * PosterTokens.clockYield)
                .lastOrNull;
            if (more != null && free - more < clock) clock = free - more;
          }

          // Then the digit that replaces it: larger, never smaller, and never
          // at the cost of the first line of what to do.
          final digit = usable * PosterTokens.lastDigitShare;
          final stops = content.stops.where((stop) => free - stop >= clock);
          final whole = content.stops.lastOrNull;
          final digitWords = whole != null &&
                  free - whole >= clock * PosterTokens.lastDigitGain
              ? whole
              : stops.where((stop) => free - stop <= digit).firstOrNull;
          final digitHeight = (digitWords == null ? digit : free - digitWords)
              .clamp(clock, digit < clock ? clock : digit)
              .toDouble();
          final last = lastDigit;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LivePhaseRow(
                phase: phase,
                skipLabel: skipLabel,
                onSkip: onSkip,
                skipHaptic: skipHaptic,
              ),
              SizedBox(height: gap),
              PosterFact(round),
              SizedBox(height: gap),
              Semantics(
                label: timeLabel,
                excludeSemantics: true,
                child: last == null
                    ? PosterClock(time: time, longest: longest, tallest: clock)
                    : PosterLastDigit(last, height: digitHeight),
              ),
              SizedBox(height: gap),
              PosterBar(value: left),
              SizedBox(height: gap),
              Expanded(
                child: LiveScroll(
                  key: ValueKey(id),
                  stops: content.stops,
                  ruled: pinned,
                  children: content.children,
                ),
              ),
              if (pinned) ...[
                nextWidget!,
                SizedBox(height: compact ? Insets.sm : Insets.md),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The phase word, its letters as tall as the Skip button at its right. Skip
/// is at this place in every state, a whole screen away from Pause.
class LivePhaseRow extends StatelessWidget {
  const LivePhaseRow({
    super.key,
    required this.phase,
    required this.skipLabel,
    required this.onSkip,
    this.skipHaptic,
  });

  final String phase;
  final String skipLabel;
  final VoidCallback onSkip;
  final VoidCallback? skipHaptic;

  @override
  Widget build(BuildContext context) {
    final compact = PosterMetrics.of(context).compact;
    return SizedBox(
      height: PosterTokens.phaseRow,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: FitTitle(
                phase,
                size: PosterTokens.phase,
                grow: 1,
                maxHeight: PosterTokens.phaseRow,
              ),
            ),
          ),
          const SizedBox(width: Insets.lg),
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: compact
                  ? PosterTokens.skipWidthCompact
                  : PosterTokens.skipWidth,
              maxWidth: PosterTokens.skipMaxWidth,
            ),
            child: GhostButton(
              skipLabel,
              scale: ButtonScale.large,
              onPressed: onSkip,
              haptic: skipHaptic,
            ),
          ),
        ],
      ),
    );
  }
}

/// What comes after a rest, in exactly one text: tests and screen readers take
/// it whole. Two lines break after the dot between the round and its drill.
class LiveNextUp extends StatelessWidget {
  const LiveNextUp(this.text, {super.key, this.textKey});

  final String text;
  final Key? textKey;

  /// The text as it is, or with the words after the dot tied together when
  /// they would be torn apart and fit on a line of their own.
  static String _broken(BuildContext context, String text, double width) {
    final at = text.lastIndexOf(' · ');
    if (at < 0 || PosterText.of(context, text, _style, width).lines != 2) {
      return text;
    }
    final head = text.substring(0, at + 3);
    final tail = text.substring(at + 3);
    double reach(String words) =>
        PosterText.of(context, words, _style, double.infinity).width;
    return reach(head.trimRight()) <= width &&
            reach('$head${tail.split(' ').first}') <= width &&
            reach(tail) <= width
        ? '$head${tail.replaceAll(' ', '\u00a0')}'
        : text;
  }

  static TextStyle get _style => PosterType.next();

  static double heightOf(BuildContext context, String text, double width) =>
      PosterText.of(context, _broken(context, text, width), _style, width)
          .height;

  static int linesOf(BuildContext context, String text, double width) =>
      PosterText.of(context, _broken(context, text, width), _style, width)
          .lines;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => Text(
          _broken(context, text, constraints.maxWidth),
          key: textKey,
          style: PosterType.next(color: PosterInk.of(context).display),
        ),
      );
}

/// One thing to read in a rest: who or what it is about, the note, and a quiet
/// line under it.
class LiveNote extends StatelessWidget {
  const LiveNote({
    super.key,
    required this.label,
    required this.note,
    this.detail,
    this.opens = false,
  });

  /// Marks the label with a caret: the note is a button.
  final bool opens;
  final String label;
  final String note;
  final String? detail;

  /// See [LiveBody.stops].
  static List<double> stopsOf(
    BuildContext context,
    double width, {
    required String label,
    required String note,
    String? detail,
  }) {
    final compact = PosterMetrics.of(context).compact;
    final top =
        PosterText.of(context, label, PosterType.strong(), width).height +
            Insets.xxs;
    final lines = PosterText.of(
        context, note, PosterType.corner(compact: compact), width);
    final stops = lines.stops(top);
    return [
      ...stops,
      if (detail != null)
        stops.last +
            Insets.sm +
            PosterText.of(context, detail, PosterType.body(), width).height,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final compact = PosterMetrics.of(context).compact;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(label, style: PosterType.strong(color: ink.display)),
            ),
            if (opens)
              Icon(AppIcons.caretRight,
                  size: IconSizes.row, color: ink.display),
          ],
        ),
        const SizedBox(height: Insets.xxs),
        Text(note, style: PosterType.corner(color: ink.text, compact: compact)),
        if (detail case final detail?) ...[
          const SizedBox(height: Insets.sm),
          Text(detail, style: PosterType.body(color: ink.text)),
        ],
      ],
    );
  }
}

/// The scrolling part of a live screen. While there is more below, a rule with
/// a caret at its end closes the view; it is never cut through a line at rest.
class LiveScroll extends StatefulWidget {
  const LiveScroll({
    super.key,
    this.ruled = false,
    this.stops = const [],
    required this.children,
  });

  /// See [LiveBody.stops]: the view ends at one of them, not inside a line.
  final List<double> stops;

  /// Keep the rule when there is nothing more, to part it from "Next up".
  final bool ruled;
  final List<Widget> children;

  static const double height = IconSizes.row + Insets.md;

  @override
  State<LiveScroll> createState() => _LiveScrollState();
}

class _LiveScrollState extends State<LiveScroll> {
  bool _more = false;

  bool _update(ScrollMetrics metrics) {
    final more = metrics.extentAfter > 1;
    if (more == _more) return false;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _more = more);
      });
    } else {
      setState(() => _more = more);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final room = constraints.maxHeight;
              final cut = widget.stops.isNotEmpty && widget.stops.last > room;
              final view = cut
                  ? widget.stops.where((stop) => stop <= room).lastOrNull
                  : null;
              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  height: view ?? room,
                  child: _scroll(view ?? room),
                ),
              );
            },
          ),
        ),
        SizedBox(
          height: LiveScroll.height,
          child: ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_more || widget.ruled) const Expanded(child: PosterRule()),
                if (_more) ...[
                  const SizedBox(width: Insets.sm),
                  Icon(AppIcons.caretDown, size: IconSizes.row, color: color),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _scroll(double view) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _update(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _update(n.metrics),
          child: SingleChildScrollView(
            child: FoldColumn(fold: view, children: widget.children),
          ),
        ),
      );
}
