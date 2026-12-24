import 'package:flutter/material.dart';
import '../theme/app_icons.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/poster.dart';
import 'press_scale.dart';

/// Related rows printed on the ground: a rule above and below, a hairline
/// between two rows, no box. Text starts on the screen's margin like everything
/// else, so a row needs vertical padding only.
class GroupedList extends StatelessWidget {
  final List<Widget> children;
  const GroupedList({super.key, required this.children});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.symmetric(
            horizontal: BorderSide(
                color: PosterInk.of(context).outline, width: PosterTokens.rule),
          ),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                  height: Insets.hairline,
                  thickness: Insets.hairline,
                  color: AppAccessibility.border(context)),
            child,
          ],
        ]),
      );
}

/// A readable row with optional identifying glyph and a quiet accessory.
/// Accessories stack under the text at large sizes; labels never truncate.
class GroupedRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  const GroupedRow(
      {super.key,
      required this.title,
      this.subtitle,
      this.leading,
      this.trailing,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    final large = AppAccessibility.isLargeText(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.lg),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (leading != null) ...[leading!, const SizedBox(width: Insets.md)],
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: AppType.headline()),
          if (subtitle != null) ...[
            const SizedBox(height: Insets.xs),
            Text(subtitle!,
                style: AppType.subhead(
                    color: AppAccessibility.textSecondary(context))),
          ],
          if (large && trailing != null) ...[
            const SizedBox(height: Insets.sm),
            trailing!,
          ],
        ])),
        if (!large && trailing != null) ...[
          const SizedBox(width: Insets.md),
          trailing!
        ],
        if (onTap != null) ...[
          const SizedBox(width: Insets.sm),
          const Icon(AppIcons.caretRight,
              color: AppColors.textPrimary, size: IconSizes.row),
        ],
      ]),
    );
    return ConstrainedBox(
      constraints:
          const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
      child: onTap == null
          ? Semantics(container: true, child: content)
          : Semantics(
              container: true,
              button: true,
              child: PressScale(onTap: onTap, child: content)),
    );
  }
}
