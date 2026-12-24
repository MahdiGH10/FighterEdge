import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/mat_theme.dart';
import 'press_scale.dart';

class NavItem {
  final IconData icon;

  /// Shown while the tab is selected; the heavier weight of [icon].
  final IconData? activeIcon;
  final String label;
  const NavItem(this.icon, this.label, {this.activeIcon});
}

/// Persistent bottom navigation: a solid deep bar. The selected tab is a slab
/// of the page's own ground laid into it, with a filled icon and a bolder
/// word; nothing floats and nothing is drawn as a line.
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
    return Material(
      color: MatColors.deep,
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
    // Soft on the deep bar is 9 to 1; the selected tab is pale on its slab.
    final color = selected ? MatColors.pale : MatColors.soft;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      child: ExcludeSemantics(
          child: PressScale(
        onTap: onTap,
        haptic: AppHaptics.selection,
        // The slab stays joined to the page while it is pressed.
        pressedScale: 1,
        child: Container(
          color: selected ? MatColors.ground : null,
          constraints: const BoxConstraints(minHeight: MatSizes.navBar),
          padding: const EdgeInsets.fromLTRB(
              Insets.xs, Insets.sm, Insets.xs, Insets.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? (item.activeIcon ?? item.icon) : item.icon,
                color: color,
              ),
              const SizedBox(height: Insets.xxs),
              SizedBox(
                height: Insets.md + Insets.xxs,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: AppAccessibility.adjustStyle(
                      context,
                      MatType.nav(color: color, selected: selected),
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
