import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'press_scale.dart';

class NavItem {
  final IconData icon;

  /// Shown while the tab is selected; the heavier weight of [icon].
  final IconData? activeIcon;
  final String label;
  const NavItem(this.icon, this.label, {this.activeIcon});
}

/// Persistent bottom navigation: a solid ink bar, the same on a training day
/// and a day off, so the way around the app never changes with the poster. The
/// selected tab is a filled icon and a heavier label in white under a heavy rule.
/// Never yellow: where you are is not something to press.
class AppBottomNav extends StatelessWidget {
  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Optional keys, one per item, so something outside the bar (the coach
  /// marks) can find where each tab sits on screen.
  final List<GlobalKey>? itemKeys;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.itemKeys,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: PosterColors.ink,
        border: Border(
          top: BorderSide(color: PosterColors.paused),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (int i = 0; i < items.length; i++)
              Expanded(
                child: KeyedSubtree(
                  key: itemKeys?[i],
                  child: _NavButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _NavButton(
      {required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? PosterInk.wall.text : PosterInk.wall.soft;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      child: ExcludeSemantics(
          child: PressScale(
        onTap: onTap,
        haptic: AppHaptics.selection,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: selected ? color : Colors.transparent,
                width: PosterTokens.ruleHeavy,
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
              Insets.xs, Insets.xs, Insets.xs, Insets.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? (item.activeIcon ?? item.icon) : item.icon,
                size: 24,
                color: color,
              ),
              const SizedBox(height: Insets.xxs),
              SizedBox(
                height: Insets.lg,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: AppAccessibility.adjustStyle(
                      context,
                      PosterType.nav(selected: selected, color: color),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }
}
