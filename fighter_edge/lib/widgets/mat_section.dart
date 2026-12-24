import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/mat_theme.dart';
import 'press_scale.dart';

/// Text and buttons keep the margin; only the floor runs edge to edge.
class MatMargin extends StatelessWidget {
  const MatMargin({super.key, required this.child, this.top = 0});

  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(MatSizes.margin, top, MatSizes.margin, 0),
        child: child,
      );
}

/// A page title. It follows the text size, and takes a smaller cut rather
/// than breaking a word.
class MatTitle extends StatelessWidget {
  const MatTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: LayoutBuilder(builder: (context, box) {
          final scaler = MediaQuery.textScalerOf(context);
          // One line if any size allows it, so no single word is left over;
          // otherwise the largest size that breaks between words.
          final sizes = [
            for (final size in MatType.titleSizes) scaler.scale(size),
          ];
          final size = sizes.take(MatType.titleSizes.length - 1).firstWhere(
                (size) =>
                    MatMeasure.width(context, text, MatType.title(size),
                        scaler: TextScaler.noScaling) <=
                    box.maxWidth,
                orElse: () => MatMeasure.fit(
                  context,
                  text,
                  [...sizes, ...MatType.titleSizes],
                  (size) => MatType.title(size),
                  box.maxWidth,
                  maxLines: 2,
                ),
              );
          return Text(text,
              style: MatType.title(size), textScaler: TextScaler.noScaling);
        }),
      );
}

/// One row that leads somewhere: words, an optional icon, a caret.
class MatLinkRow extends StatelessWidget {
  const MatLinkRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.iconColor = MatColors.pale,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: PressScale(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: IconSizes.row, color: iconColor),
                  const SizedBox(width: Insets.md),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: MatType.body(strong: true)),
                      if (subtitle != null)
                        Text(subtitle!, style: MatType.secondary()),
                    ],
                  ),
                ),
                const SizedBox(width: Insets.sm),
                const Icon(AppIcons.caretRight,
                    size: IconSizes.inline, color: MatColors.soft),
              ],
            ),
          ),
        ),
      );
}

/// A message with one action, framed by a pale line: something about the
/// account that concerns today. The action drops under the words when they
/// need the room.
class MatNotice extends StatelessWidget {
  const MatNotice({
    super.key,
    this.icon,
    required this.text,
    required this.action,
    required this.onAction,
    this.iconColor = MatColors.pale,
  });

  final IconData? icon;
  final Color iconColor;
  final String text;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final link = MatTextAction(action, onTap: onAction);
    final words = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: IconSizes.row, color: iconColor),
          const SizedBox(width: Insets.md),
        ],
        Expanded(child: Text(text, style: MatType.body())),
      ],
    );
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MatSizes.radius),
          border: Border.all(color: MatColors.pale, width: MatSizes.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: MatSizes.row),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
            child: AppAccessibility.isLargeText(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: Insets.md),
                      words,
                      link,
                      const SizedBox(height: Insets.sm),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: Insets.md),
                          child: words,
                        ),
                      ),
                      const SizedBox(width: Insets.lg),
                      link,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A quiet action: underlined words on a full touch target.
class MatTextAction extends StatelessWidget {
  const MatTextAction(this.label, {super.key, required this.onTap, this.style});

  final String label;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        button: true,
        enabled: onTap != null,
        child: PressScale(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppAccessibility.minTouchTarget,
              minHeight: AppAccessibility.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: MatType.link(style ??
                    MatType.body(
                        strong: true,
                        color:
                            onTap == null ? MatColors.soft : MatColors.pale)),
              ),
            ),
          ),
        ),
      );
}
