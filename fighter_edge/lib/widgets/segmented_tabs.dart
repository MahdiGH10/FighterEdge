import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// A short set of sections on one line (Train: Week, History, Drills,
/// Reaction; Fuel: Today, Meals, Recipes). One thumb slides under the chosen
/// label.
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
    if (AppAccessibility.isLargeText(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (index, label) in labels.indexed)
          Semantics(
              selected: selected == index,
              child: TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                          AppAccessibility.minTouchTarget),
                      backgroundColor: selected == index
                          ? AppColors.surfaceElevated
                          : AppColors.surface,
                      foregroundColor: AppColors.textPrimary),
                  onPressed: () => onSelected(index),
                  child: Text(label, style: AppType.callout()))),
      ]);
    }
    return SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<int>(
          groupValue: selected,
          backgroundColor: AppColors.surface,
          thumbColor: AppColors.surfaceElevated,
          padding: const EdgeInsets.all(Insets.xs),
          onValueChanged: (value) {
            if (value != null) {
              AppHaptics.selection();
              onSelected(value);
            }
          },
          children: {
            for (final (index, label) in labels.indexed)
              index: ConstrainedBox(
                  constraints: const BoxConstraints(
                      minHeight: AppAccessibility.minTouchTarget),
                  child: Center(
                      child: Text(label,
                          style: AppType.subhead(
                              color: selected == index
                                  ? AppColors.textPrimary
                                  : AppAccessibility.textSecondary(context)))))
          },
        ));
  }
}
