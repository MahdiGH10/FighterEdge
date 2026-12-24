import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'primary_button.dart';

/// Honest "not built yet / no data" placeholder so a selectable tab never
/// looks silently broken.
///
/// Give it an action whenever there is one: an empty state should teach the
/// next step, not just describe the absence.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Icon(icon,
                  size: IconSizes.statusGlyph, color: AppColors.textSecondary),
            ),
            const SizedBox(height: Insets.md),
            Text(title, style: AppType.title1()),
            const SizedBox(height: Insets.xs),
            Text(message,
                style: AppType.callout(
                    color: AppAccessibility.textSecondary(context))),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Insets.xl),
              GhostButton(actionLabel!, expand: true, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}
