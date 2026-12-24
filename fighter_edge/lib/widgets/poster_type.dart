import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/poster.dart';

/// One line set to fill the measure: its size and its place on the width axis.
@immutable
class PosterFitLine {
  const PosterFitLine(this.text, this.size, this.width);

  final String text;
  final double size;
  final double width;

  /// Empty space the first and the last letter carry with them.
  double get lead => text.isEmpty
      ? 0
      : size * PosterType.bearing(text.characters.first, width).$1;
  double get trail => text.isEmpty
      ? 0
      : size * PosterType.bearing(text.characters.last, width).$2;
}

/// The printer's rule: a drawer of wood type in many widths, and for every
/// line the width that fills the sheet.
///
/// 1. Too wide even in the narrowest cut: keep it and take a smaller size.
/// 2. Otherwise the width at which the line is as long as the measure.
/// 3. Still short in the widest cut: a little larger, then left as it is.
class PosterFit {
  PosterFit._();

  static final Map<(String, double, double, int, double), PosterFitLine>
      _cache = {};

  /// How far the ink of [text] reaches.
  static double _measure(String text, double size, double width, int weight) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: PosterType.fit(size, width: width, weight: weight),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final edges = PosterFitLine(text, size, width);
    final result = painter.width - edges.lead - edges.trail;
    painter.dispose();
    return result;
  }

  static PosterFitLine line(
    String text, {
    required double measure,
    required double size,
    int weight = 900,
    double grow = 1.3,
  }) {
    // A hair less than the measure, so rounding never wraps the line.
    final room = (measure - 1).floorToDouble();
    final key = (text, room, size, weight, grow);
    final known = _cache[key];
    if (known != null) return known;
    if (_cache.length > 200) _cache.clear();
    return _cache[key] = _fit(text, room, size, weight, grow);
  }

  static PosterFitLine _fit(
      String text, double room, double size, int weight, double grow) {
    if (text.isEmpty || room <= 0) {
      return PosterFitLine(text, size, PosterType.narrowest);
    }
    final narrow = _measure(text, size, PosterType.narrowest, weight);
    if (narrow > room) {
      return PosterFitLine(text, size * room / narrow, PosterType.narrowest);
    }
    final wide = _measure(text, size, PosterType.widest, weight);
    if (wide <= room) {
      final scale = (room / wide).clamp(1.0, grow);
      return PosterFitLine(text, size * scale, PosterType.widest);
    }
    var low = PosterType.narrowest;
    var high = PosterType.widest;
    for (var i = 0; i < 9; i++) {
      final middle = (low + high) / 2;
      if (_measure(text, size, middle, weight) > room) {
        high = middle;
      } else {
        low = middle;
      }
    }
    return PosterFitLine(text, size, low);
  }

  /// A title: one line while it can stay near its full size, otherwise two
  /// lines broken at the space that leaves them most alike.
  static List<PosterFitLine> title(
    String text, {
    required double measure,
    required double size,
    double grow = 1.3,
    double? maxHeight,
  }) {
    final one = line(text, measure: measure, size: size, grow: grow);
    var lines = [one];
    if (one.size < size * .84 && text.contains(' ')) {
      var best = double.infinity;
      for (var i = text.indexOf(' '); i > 0; i = text.indexOf(' ', i + 1)) {
        final first = text.substring(0, i);
        final second = text.substring(i + 1);
        final longest = [
          _measure(first, size, PosterType.narrowest, 900),
          _measure(second, size, PosterType.narrowest, 900),
        ].reduce((a, b) => a > b ? a : b);
        if (longest < best) {
          best = longest;
          lines = [
            line(first, measure: measure, size: size, grow: 1.15),
            line(second, measure: measure, size: size, grow: 1.15),
          ];
        }
      }
    }
    if (maxHeight != null) {
      final tall = height(lines);
      if (tall > maxHeight && size > 24) {
        return title(text,
            measure: measure, size: size - 4, grow: 1, maxHeight: maxHeight);
      }
    }
    return lines;
  }

  /// From the top of the first line's capitals to the last baseline, plus the
  /// tails of the letters that hang below it.
  static double height(List<PosterFitLine> lines) {
    var total = PosterType.capHeight * lines.first.size;
    for (var i = 1; i < lines.length; i++) {
      // Half of the leading is above the letters and half below.
      const above = PosterType.lineFactor / 2 + .334;
      total += lines[i - 1].size * (PosterType.lineFactor - above) +
          lines[i].size * above;
    }
    if (lines.last.text.contains(RegExp('[gjpqyQ,]'))) {
      total += PosterType.descent * lines.last.size;
    }
    return total;
  }
}

/// Draws [child] with its first baseline [ascent] below the top of a box that
/// is [height] tall, whatever the font's own line box is. Big type is placed
/// by its letters, not by its leading.
class LetterBox extends StatelessWidget {
  const LetterBox({
    super.key,
    required this.ascent,
    double? height,
    required this.child,
  }) : height = height ?? ascent;

  final double ascent;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        // The text may be taller than the box: it paints past it on purpose.
        child: Baseline(
          baseline: ascent,
          baselineType: TextBaseline.alphabetic,
          child: child,
        ),
      );
}

/// A line of the poster, as wide as the sheet. Bound to the width, so the
/// user's text size does not move it.
class FitLine extends StatelessWidget {
  const FitLine(
    this.text, {
    super.key,
    required this.size,
    this.weight = 900,
    this.color,
    this.grow = 1.3,
    this.slot,
    this.more = const [],
  });

  final String text;

  /// Further texts on the same line that share its size and width.
  final List<String> more;
  final double size;
  final int weight;
  final Color? color;

  /// How much larger than [size] a short line may get.
  final double grow;

  /// A fixed height with the line standing on its bottom edge, so what is
  /// below does not move when the words change.
  final double? slot;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? PosterInk.of(context).display;
    return LayoutBuilder(
      builder: (context, constraints) {
        final fit = PosterFit.line(
          [text, ...more].join(),
          measure: constraints.maxWidth,
          size: size,
          weight: weight,
          grow: grow,
        );
        final style = PosterType.fit(fit.size,
            width: fit.width, weight: weight, color: ink);
        Widget piece(String words) => Text(
              words,
              style: style,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
            );
        return LetterBox(
          ascent: slot ?? PosterType.capHeight * fit.size,
          height: slot ?? PosterFit.height([fit]),
          child: _Bleed(
            lead: fit.lead,
            maxWidth: constraints.maxWidth * 2,
            child: more.isEmpty
                ? piece(text)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [piece(text), for (final m in more) piece(m)],
                  ),
          ),
        );
      },
    );
  }
}

/// A title in one or two lines, each as wide as the sheet, read as one text.
class FitTitle extends StatelessWidget {
  const FitTitle(
    this.text, {
    super.key,
    required this.size,
    this.grow = 1.3,
    this.maxHeight,
    this.header = true,
  });

  final String text;
  final double size;
  final double grow;
  final double? maxHeight;
  final bool header;

  @override
  Widget build(BuildContext context) {
    final color = PosterInk.of(context).display;
    return LayoutBuilder(
      builder: (context, constraints) {
        final lines = PosterFit.title(
          text,
          measure: constraints.maxWidth,
          size: size,
          grow: grow,
          maxHeight: maxHeight,
        );
        return LetterBox(
          ascent: PosterType.capHeight * lines.first.size,
          height: PosterFit.height(lines),
          child: _Bleed(
            lead: lines.map((l) => l.lead).reduce((a, b) => a < b ? a : b),
            // Room for the longest line's own edges, never for another word.
            maxWidth: constraints.maxWidth +
                lines
                    .map((l) => l.lead + l.trail)
                    .reduce((a, b) => a > b ? a : b),
            child: Semantics(
              header: header,
              child: Text.rich(
                TextSpan(children: [
                  for (final (i, line) in lines.indexed)
                    TextSpan(
                      // The space that was broken at ends the first line.
                      text: i < lines.length - 1 ? '${line.text} ' : line.text,
                      style: PosterType.fit(line.size,
                          width: line.width, weight: 900, color: color),
                    ),
                ]),
                overflow: TextOverflow.visible,
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Hangs the empty edge of the first letter outside the margin, so the ink
/// starts on it.
class _Bleed extends StatelessWidget {
  const _Bleed({
    required this.lead,
    required this.maxWidth,
    required this.child,
  });

  final double lead;
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: 0,
        maxWidth: maxWidth,
        minHeight: 0,
        maxHeight: double.infinity,
        child: Transform.translate(offset: Offset(-lead, 0), child: child),
      );
}

/// Digits that stand on the bottom edge of their own height.
class PosterDigits extends StatelessWidget {
  const PosterDigits(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LetterBox(
        ascent: PosterType.digitHeight * style.fontSize!,
        child: Text(
          text,
          style: style,
          softWrap: false,
          overflow: TextOverflow.visible,
          textScaler: TextScaler.noScaling,
        ),
      );
}

/// A running time across the sheet.
///
/// The height comes from [longest], the time it started at, and never changes.
/// The width of the digits then fills the measure, so "9:59" is as wide as the
/// "10:00" before it. All digits are equally wide: nothing moves in between.
class PosterClock extends StatelessWidget {
  const PosterClock({
    super.key,
    required this.time,
    required this.longest,
    required this.tallest,
  });

  final String time;
  final String longest;

  /// The most height the digits may take.
  final double tallest;

  static final Map<(String, double), double> _widths = {};

  /// The width of [time]'s pattern at size 1, without its outer edges.
  static double _pattern(String time, double width) {
    final zeros = time.replaceAll(RegExp(r'\d'), '0');
    return _widths.putIfAbsent((zeros, width), () {
      final painter = TextPainter(
        text: TextSpan(text: zeros, style: PosterType.clock(100, width: width)),
        textDirection: TextDirection.ltr,
      )..layout();
      final edge = PosterType.bearing('0', width).$1;
      final result = painter.width / 100 - 2 * edge;
      painter.dispose();
      return result;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxWidth;
          final byWidth = room / _pattern(longest, PosterType.narrowest);
          final byHeight = tallest / PosterType.digitHeight;
          final size = byWidth < byHeight ? byWidth : byHeight;
          var width = PosterType.narrowest;
          while (width + 1 <= PosterType.widest &&
              _pattern(time, width + 1) * size <= room) {
            width++;
          }
          return LetterBox(
            ascent: PosterType.digitHeight * size,
            child: _Bleed(
              lead: size * PosterType.bearing('0', width).$1,
              maxWidth: room * 2,
              child: Text(
                time,
                style: PosterType.clock(size,
                    width: width, color: PosterInk.of(context).display),
                softWrap: false,
                overflow: TextOverflow.visible,
                textScaler: TextScaler.noScaling,
              ),
            ),
          );
        },
      );
}

/// A column that never cuts a line at the edge of the first view: a child that
/// would cross [fold] starts below it instead, one swipe away.
class FoldColumn extends MultiChildRenderObjectWidget {
  const FoldColumn({super.key, required this.fold, required super.children});

  final double fold;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFold(fold);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFold).fold = fold;
}

class _FoldData extends ContainerBoxParentData<RenderBox> {}

class _RenderFold extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FoldData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FoldData> {
  _RenderFold(this._fold);

  double _fold;
  set fold(double value) {
    if (value == _fold) return;
    _fold = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FoldData) child.parentData = _FoldData();
  }

  Size _place(BoxConstraints constraints,
      Size Function(RenderBox child, BoxConstraints inner) measure,
      {bool move = false}) {
    final inner = BoxConstraints.tightFor(width: constraints.maxWidth);
    var y = 0.0;
    var folded = false;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final height = measure(child, inner).height;
      // Only once, and never the first child: that one has nowhere better.
      if (!folded && y > 0 && y < _fold && y + height > _fold) {
        y = _fold;
        folded = true;
      }
      if (move) (child.parentData! as _FoldData).offset = Offset(0, y);
      y += height;
    }
    return constraints.constrain(Size(constraints.maxWidth, y));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, (child, inner) => child.getDryLayout(inner));

  @override
  void performLayout() {
    size = _place(constraints, (child, inner) {
      child.layout(inner, parentUsesSize: true);
      return child.size;
    }, move: true);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// A printed rule across the sheet.
class PosterRule extends StatelessWidget {
  const PosterRule({super.key, this.thickness = PosterTokens.rule});

  const PosterRule.heavy({super.key}) : thickness = PosterTokens.ruleHeavy;

  final double thickness;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: thickness,
        width: double.infinity,
        child: ColoredBox(color: PosterInk.of(context).display),
      );
}

/// The ground of a screen. When the sheet changes, the old one is cut away
/// from the bottom up: no fade, and nothing moves with reduced motion.
class PosterWipe extends StatefulWidget {
  const PosterWipe({super.key, required this.ink, required this.child});

  final PosterInk ink;
  final Widget child;

  @override
  State<PosterWipe> createState() => _PosterWipeState();
}

class _PosterWipeState extends State<PosterWipe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cut =
      AnimationController(vsync: this, duration: PosterTokens.wipe, value: 1);
  Color? _old;

  @override
  void didUpdateWidget(PosterWipe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ink.ground == widget.ink.ground) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _old = oldWidget.ink.ground;
    _cut.forward(from: 0);
  }

  @override
  void dispose() {
    _cut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ink: widget.ink,
      child: ColoredBox(
        color: widget.ink.ground,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _cut,
                builder: (context, _) => _cut.isCompleted || _old == null
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.topCenter,
                        child: FractionallySizedBox(
                          heightFactor: 1 - _cut.value,
                          widthFactor: 1,
                          child: ColoredBox(color: _old!),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
