import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';

/// Which edge of a [GlassSurface] faces the content that scrolls under it.
/// The rule runs along that edge.
enum GlassEdge { top, bottom }

/// A surface that content scrolls under: a collapsed header, a purchase dock,
/// a sheet. Solid, with a rule along the edge that faces the content: a heavy
/// one on a sheet, which is a new object, and a thin one on a bar.
///
/// It was glass once, which is where the name comes from. It is opaque at every
/// setting now, so nothing behind it can make its text harder to read.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.kind,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.edge,
  }) : assert(
          kind == GlassKind.nav || kind == GlassKind.sheet,
          'GlassSurface is for the navigation layer. Cards use GlassCard.',
        );

  /// [GlassKind.nav] (bar, header) or [GlassKind.sheet].
  final GlassKind kind;
  final Widget child;
  final BorderRadius borderRadius;

  /// The edge facing the content. Defaults to the top.
  final GlassEdge? edge;

  @override
  Widget build(BuildContext context) {
    final rule = kind == GlassKind.sheet
        ? const BorderSide(
            color: AppColors.textPrimary, width: PosterTokens.ruleHeavy)
        : BorderSide(
            color: PosterInk.of(context).outline, width: PosterTokens.rule);
    final atTop = (edge ?? GlassEdge.top) == GlassEdge.top;
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(
        color: GlassColors.solidFill(kind),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(
              top: atTop ? rule : BorderSide.none,
              bottom: atTop ? BorderSide.none : rule,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// What a [GlassCard] is about.
enum GlassTone {
  /// Today, the weekly target, a review recommendation.
  ember(GlassKind.hero),

  /// A second card of the same sort.
  cool(GlassKind.hero),

  /// Trial and Pro.
  gold(GlassKind.heroGold);

  const GlassTone(this.kind);

  /// The contrast kind text on this tone must follow.
  final GlassKind kind;
}

/// The one block on a screen that stands apart from the list around it: a
/// raised square under a heavy rule. One per screen; lists and text stay on the
/// ground. The tone changes nothing you can see: the words say what it is.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.tone = GlassTone.ember,
    this.padding = const EdgeInsets.all(Insets.lg),
  });

  final Widget child;
  final GlassTone tone;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: GlassColors.solidFill(tone.kind),
          border: const Border(
            top: BorderSide(
                color: AppColors.textPrimary, width: PosterTokens.ruleHeavy),
          ),
        ),
        child: Padding(padding: padding, child: child),
      );
}
