import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../features/training_plan/domain/models/planned_block.dart';
import '../theme/mat_theme.dart';

/// What a slab of the session floor stands for.
enum SlabKind {
  work(MatColors.pale),
  rest(MatColors.rest),
  timed(MatColors.light);

  const SlabKind(this.color);
  final Color color;
}

/// How the session floor is laid.
enum FloorLook {
  /// Today's session, every slab in its own colour.
  laid,

  /// A session that is still to come: outlines only.
  open,

  /// A finished session: one lit floor.
  done,
}

/// One stretch of the session, as long as its minutes.
class FloorSlab {
  const FloorSlab(this.kind, this.minutes);

  final SlabKind kind;
  final double minutes;

  /// The session's slabs in order: every work round, every rest, every timed
  /// block.
  static List<FloorSlab> of(List<PlannedBlock> blocks) {
    final slabs = <FloorSlab>[];
    for (final block in blocks) {
      final rounds = block.rounds ?? 0;
      final work = block.workSec ?? 0;
      if (rounds > 0 && work > 0) {
        final rest = block.restSec ?? 0;
        for (var i = 0; i < rounds; i++) {
          slabs.add(FloorSlab(SlabKind.work, work / 60));
          if (rest > 0) slabs.add(FloorSlab(SlabKind.rest, rest / 60));
        }
      } else if ((block.minutes ?? 0) > 0) {
        slabs.add(FloorSlab(SlabKind.timed, block.minutes!.toDouble()));
      }
    }
    return slabs;
  }
}

/// A planned session seen from above: ten minutes to a row, read like text.
/// The list beside it says the same in words, so it is silent.
class SessionFloor extends StatelessWidget {
  const SessionFloor({
    super.key,
    required this.blocks,
    this.look = FloorLook.laid,
    this.maxHeight = MatSizes.floorMax,
  });

  static const double minutesPerRow = 10;

  final List<PlannedBlock> blocks;
  final FloorLook look;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final slabs = FloorSlab.of(blocks);
    final minutes = slabs.fold(0.0, (sum, slab) => sum + slab.minutes);
    if (minutes <= 0) return const SizedBox.shrink();
    final rows = (minutes / minutesPerRow - .001).ceil();
    final rowHeight = math.min(MatSizes.floorRow, maxHeight / rows);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SessionFloorPainter(slabs, look, rowHeight),
        child: SizedBox(width: double.infinity, height: rowHeight * rows),
      ),
    );
  }
}

class _SessionFloorPainter extends CustomPainter {
  _SessionFloorPainter(this.slabs, this.look, this.rowHeight);

  final List<FloorSlab> slabs;
  final FloorLook look;
  final double rowHeight;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    const half = MatSizes.seam / 2;
    final perMinute = size.width / SessionFloor.minutesPerRow;
    final paint = Paint();
    if (look == FloorLook.open) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = MatSizes.outline;
    }
    var at = 0.0;
    for (final slab in slabs) {
      final end = at + slab.minutes;
      var from = at;
      while (end - from > .001) {
        final row = ((from + .001) / SessionFloor.minutesPerRow).floor();
        final rowStart = row * SessionFloor.minutesPerRow;
        final to = math.min(end, rowStart + SessionFloor.minutesPerRow);
        final top = row * rowHeight;
        // A slab cut by the screen's edge goes on in the next row: it runs
        // off the edge instead of ending at a seam.
        final startsAtEdge = from - rowStart < .001;
        final endsAtEdge = rowStart + SessionFloor.minutesPerRow - to < .001;
        var rect = Rect.fromLTRB(
          startsAtEdge ? 0 : (from - rowStart) * perMinute + half,
          top,
          endsAtEdge ? size.width : (to - rowStart) * perMinute - half,
          top + rowHeight - MatSizes.seam,
        );
        if (look == FloorLook.open) {
          // One line where two slabs meet, none at the screen's edge.
          rect = Rect.fromLTRB(
            startsAtEdge ? -MatSizes.seam : rect.left - half,
            top + 1,
            endsAtEdge ? size.width + MatSizes.seam : rect.right + half,
            math.min(top + rowHeight, size.height - 2) + 1,
          );
        }
        paint.color = switch (look) {
          FloorLook.laid => slab.kind.color,
          FloorLook.open => MatColors.light,
          FloorLook.done => MatColors.pale,
        };
        canvas.drawRect(rect, paint);
        from = to;
      }
      at = end;
    }
  }

  @override
  bool shouldRepaint(_SessionFloorPainter old) =>
      old.slabs != slabs || old.look != look || old.rowHeight != rowHeight;
}

/// A cut of the session floor beside a row of the list: one mat of a timed
/// block, or a work mat with its rest.
class FloorSwatch extends StatelessWidget {
  const FloorSwatch(
      {super.key, required this.rounds, required this.lineHeight});

  final bool rounds;

  /// Height of the text line it stands beside.
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    final height = MatSizes.swatch.height;
    return ExcludeSemantics(
      child: SizedBox(
        width: MatSizes.swatch.width,
        height: lineHeight,
        child: Center(
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                Expanded(
                  child: ColoredBox(
                    color: (rounds ? SlabKind.work : SlabKind.timed).color,
                    child: const SizedBox.expand(),
                  ),
                ),
                if (rounds) ...[
                  const SizedBox(width: MatSizes.outline),
                  ColoredBox(
                    color: SlabKind.rest.color,
                    child: SizedBox(width: MatSizes.swatchRest, height: height),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fight week as seven slabs, one a day: behind you, today, still open.
class FightWeekFloor extends StatelessWidget {
  const FightWeekFloor({super.key, required this.day, required this.height});

  static const int days = 7;

  /// 1 to 7.
  final int day;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.infinite,
          painter: _FightWeekPainter(day),
          child: SizedBox(width: double.infinity, height: height),
        ),
      );
}

class _FightWeekPainter extends CustomPainter {
  _FightWeekPainter(this.day);

  final int day;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    const half = MatSizes.seam / 2;
    final width = size.width / FightWeekFloor.days;
    for (var i = 0; i < FightWeekFloor.days; i++) {
      final rect = Rect.fromLTRB(
        i == 0 ? 0 : i * width + half,
        0,
        // The last slab runs off the screen's edge.
        i == FightWeekFloor.days - 1
            ? size.width + MatSizes.outline
            : (i + 1) * width - half,
        size.height,
      );
      if (i + 1 > day) {
        canvas.drawRect(
          rect.deflate(MatSizes.outline / 2),
          Paint()
            ..color = MatColors.light
            ..style = PaintingStyle.stroke
            ..strokeWidth = MatSizes.outline,
        );
      } else {
        canvas.drawRect(
          rect,
          Paint()..color = i + 1 == day ? MatColors.pale : MatColors.light,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FightWeekPainter old) => old.day != day;
}

/// A short row of mats: pale is done, an outline is open. The words beside it
/// say the same.
class MatRow extends StatelessWidget {
  const MatRow({
    super.key,
    required this.done,
    required this.total,
    this.size = const Size.square(MatSizes.weekMat),
    this.stretch = false,
  });

  final int done;
  final int total;

  /// One mat. With [stretch] the mats share the width and only the height
  /// counts.
  final Size size;
  final bool stretch;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          painter: _MatRowPainter(done, total),
          child: SizedBox(
            width: stretch
                ? double.infinity
                : total * size.width + (total - 1) * MatSizes.seam,
            height: size.height,
          ),
        ),
      );
}

class _MatRowPainter extends CustomPainter {
  _MatRowPainter(this.done, this.total);

  final int done;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final width = (size.width - (total - 1) * MatSizes.seam) / total;
    for (var i = 0; i < total; i++) {
      final rect =
          Rect.fromLTWH(i * (width + MatSizes.seam), 0, width, size.height);
      if (i < done) {
        canvas.drawRect(rect, Paint()..color = MatColors.pale);
      } else {
        canvas.drawRect(
          rect.deflate(MatSizes.outline / 2),
          Paint()
            ..color = MatColors.rest
            ..style = PaintingStyle.stroke
            ..strokeWidth = MatSizes.outline,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MatRowPainter old) =>
      old.done != done || old.total != total;
}

/// How a stage is laid out in mats: equal lengths, full rows.
class StageMats {
  const StageMats(this.seconds, this.count, this.columns);

  /// The last ten seconds of a round: one mat a second.
  static const lastTen = StageMats(1, 10, 5);

  factory StageMats.of(Duration length) {
    final total = math.max(1, length.inSeconds);
    final unit = switch (total) {
      <= 60 => 5,
      <= 240 => 10,
      <= 300 => 15,
      <= 600 => 30,
      _ => 60,
    };
    final count = (total / unit).ceil();
    final wide = total <= 240 ? const [6, 5, 7, 4, 3] : const [5, 6, 4, 7, 3];
    final columns = count <= wide.first
        ? count
        : wide.firstWhere((c) => count % c == 0, orElse: () => wide.first);
    return StageMats(unit, count, columns);
  }

  final int seconds;
  final int count;
  final int columns;

  int get rows => (count / columns).ceil();
}

/// The current stage as a floor. Its mats go dark from the top left, in steps
/// of a second; what is still lit is the time left.
class StageFloor extends StatefulWidget {
  const StageFloor({
    super.key,
    required this.mats,
    required this.gone,
    required this.field,
    required this.height,
    this.left,
  });

  final StageMats mats;

  /// Whole seconds of these mats that are over.
  final int gone;
  final MatField field;
  final double height;

  /// Colour of the mats still lit, when it is not the field's own.
  final Color? left;

  @override
  State<StageFloor> createState() => _StageFloorState();
}

class _StageFloorState extends State<StageFloor> with TickerProviderStateMixin {
  late final AnimationController _lay =
      AnimationController(vsync: this, duration: MatMotion.layFloor, value: 1);
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: MatMotion.matFade, value: 1);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(StageFloor old) {
    super.didUpdateWidget(old);
    if (_still) return;
    final before = old.gone ~/ old.mats.seconds;
    final now = widget.gone ~/ widget.mats.seconds;
    // Only a mat that just finished fades. A skip or a new floor does not.
    if (old.mats == widget.mats &&
        widget.gone == old.gone + 1 &&
        now == before + 1) {
      _fade.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A new floor (the player keys it by stage) is laid once.
    if (!_laid) {
      _laid = true;
      if (!_still) _lay.forward(from: 0);
    }
  }

  bool _laid = false;

  @override
  void dispose() {
    _lay.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _StageFloorPainter(
              mats: widget.mats,
              gone: widget.gone,
              field: widget.field,
              left: widget.left ?? widget.field.matLeft,
              lay: _lay,
              fade: _fade,
            ),
            child: SizedBox(width: double.infinity, height: widget.height),
          ),
        ),
      );
}

class _StageFloorPainter extends CustomPainter {
  _StageFloorPainter({
    required this.mats,
    required this.gone,
    required this.field,
    required this.left,
    required this.lay,
    required this.fade,
  }) : super(repaint: Listenable.merge([lay, fade]));

  final StageMats mats;
  final int gone;
  final MatField field;
  final Color left;
  final Animation<double> lay;
  final Animation<double> fade;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = mats.columns;
    final rows = mats.rows;
    const seam = MatSizes.seam;
    final width = (size.width - (columns - 1) * seam) / columns;
    final height = (size.height - (rows - 1) * seam) / rows;
    final over = gone ~/ mats.seconds;
    final step =
        MatMotion.layRow.inMilliseconds / MatMotion.layFloor.inMilliseconds;
    for (var i = 0; i < mats.count; i++) {
      final row = i ~/ columns;
      if (lay.value < math.min(row * step, .8)) continue;
      final rect = Rect.fromLTWH(
        (i % columns) * (width + seam),
        row * (height + seam),
        width,
        height,
      );
      final lit = Paint()..color = left;
      final dark = Paint()..color = field.matGone;
      if (i > over || gone <= 0) {
        canvas.drawRect(rect, lit);
      } else if (i < over) {
        canvas.drawRect(rect, dark);
        if (i == over - 1 && fade.value < 1) {
          final last = width * (mats.seconds - 1) / mats.seconds;
          canvas.drawRect(
            Rect.fromLTRB(rect.left + last, rect.top, rect.right, rect.bottom),
            Paint()..color = Color.lerp(left, field.matGone, fade.value)!,
          );
        }
      } else {
        final part = (gone % mats.seconds) / mats.seconds;
        canvas.drawRect(rect, lit);
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, width * part, height),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StageFloorPainter old) =>
      old.mats != mats ||
      old.gone != gone ||
      old.field != field ||
      old.left != left;
}
