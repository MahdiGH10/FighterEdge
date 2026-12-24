import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'poster_type.dart';
import 'press_scale.dart';

/// A part of the sheet: a rule across, then the content on the ground. There
/// are no cards on a poster.
class PosterSection extends StatelessWidget {
  const PosterSection({
    super.key,
    required this.child,
    this.onTap,
    this.ruled = true,
    this.space = Insets.lg,
  });

  /// Off right under a heavy rule: two rules in a row say nothing.
  final bool ruled;

  /// Above and below the content; less around a row with a 48 pt target.
  final double space;

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: EdgeInsets.symmetric(vertical: space),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ruled) const PosterRule(),
        if (onTap == null)
          body
        else
          PressScale(
            onTap: onTap,
            focusBorderRadius: BorderRadius.zero,
            child: body,
          ),
      ],
    );
  }
}

/// One line that leads somewhere, with a caret at the margin.
class PosterRow extends StatelessWidget {
  const PosterRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      container: true,
      button: onTap != null,
      child: PressScale(
        onTap: onTap,
        focusBorderRadius: BorderRadius.zero,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: Insets.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: PosterType.strong(color: ink.text)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: PosterType.secondary(color: ink.soft)),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: Insets.sm),
                Icon(AppIcons.caretRight, size: IconSizes.row, color: ink.text),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A quiet action in words: underlined, no box, a full-size target.
class PosterLink extends StatelessWidget {
  const PosterLink(this.label, {super.key, required this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? PosterInk.of(context).text;
    return Semantics(
      container: true,
      button: true,
      child: PressScale(
        onTap: onTap,
        focusBorderRadius: BorderRadius.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppAccessibility.minTouchTarget,
            minHeight: AppAccessibility.minTouchTarget,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(label, style: PosterType.link(color: ink)),
          ),
        ),
      ),
    );
  }
}

/// A message about the account in a square outline, with an icon and one way
/// to act on it.
class PosterNotice extends StatelessWidget {
  const PosterNotice({
    super.key,
    required this.icon,
    required this.message,
    this.alert = false,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final bool alert;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
              color: alert ? ink.alert : ink.display, width: PosterTokens.rule),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              Insets.md, Insets.md, Insets.md, Insets.none),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon,
                  size: IconSizes.row, color: alert ? ink.alert : ink.text),
              const SizedBox(width: Insets.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message, style: PosterType.body(color: ink.text)),
                    if (action != null)
                      PosterLink(action!, onTap: onAction, color: ink.action)
                    else
                      const SizedBox(height: Insets.md),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
