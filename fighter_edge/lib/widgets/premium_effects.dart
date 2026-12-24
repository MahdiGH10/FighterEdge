import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/poster.dart';

/// The app's ground: one flat colour, the ink every sheet is printed on.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: PosterInk.of(context).ground, child: child);
}

/// Marks a block that used to float in on entry. Content is simply there now:
/// an entrance explains nothing and makes the reader wait. The parameters are
/// kept so that older screens still compile; they do nothing.
class PremiumReveal extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double distance;
  final int index;

  const PremiumReveal({
    super.key,
    required this.child,
    this.duration = MotionTokens.reveal,
    this.distance = 0,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) => child;
}

/// A short mark on a title or a row ("Pro"): an outline and a word. It states a
/// fact, so it is never yellow and never pressed.
class PremiumBadge extends StatelessWidget {
  final String label;
  final IconData icon;

  const PremiumBadge(this.label, {super.key, this.icon = AppIcons.lightning});

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: ink.outline, width: PosterTokens.rule),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: Insets.sm, vertical: Insets.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: IconSizes.small, color: ink.text),
            const SizedBox(width: Insets.xs),
            Flexible(child: Text(label, style: AppType.micro(color: ink.text))),
          ],
        ),
      ),
    );
  }
}
