import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'press_scale.dart';

/// A short set of sections in one outlined strip (Train: Week, History, Drills,
/// Reaction; Fuel: Today, Meals, Recipes). The chosen one is a solid block of
/// the text colour, like every selected thing in the app.
///
/// At large text sizes ([AppAccessibility.isLargeText]) the segments stack as
/// full-width rows instead, so no label is ever cut or pushed off-screen.
class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final stacked = AppAccessibility.isLargeText(context);
    final segments = [
      for (final (index, label) in labels.indexed)
        _Segment(
          label: label,
          selected: selected == index,
          fit: !stacked,
          onTap: () => onSelected(index),
        ),
    ];
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: ink.outline, width: PosterTokens.rule),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: segments,
            )
          : Row(children: [for (final s in segments) Expanded(child: s)]),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.fit,
    required this.onTap,
  });

  final String label;
  final bool selected;

  /// Side by side a long label gives way in size; stacked it wraps.
  final bool fit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: fit ? 1 : null,
      style: PosterType.segment(color: selected ? ink.ground : ink.text),
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: PressScale(
        onTap: onTap,
        haptic: AppHaptics.selection,
        focusColor: selected ? ink.ground : null,
        focusInset: FocusTokens.inset,
        child: ColoredBox(
          color: selected ? ink.text : ink.ground,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Insets.xs, vertical: Insets.sm),
              child: Center(
                heightFactor: 1,
                child:
                    fit ? FittedBox(fit: BoxFit.scaleDown, child: text) : text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
