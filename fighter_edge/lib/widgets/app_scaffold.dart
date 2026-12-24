import 'package:flutter/material.dart';
import '../theme/app_icons.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'glass_surface.dart';
import 'premium_effects.dart';
import 'press_scale.dart';

/// Standard screen scaffold: title on the left with optional actions,
/// then a scrollable body. Used by the secondary (non-tab) screens.
class ScreenScaffold extends StatefulWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final bool showBack;
  final Widget? floatingActionButton;
  final Widget? bottomNav;
  final bool includeScaffold;
  final bool collapsingHeader;

  /// Tab screens whose body is one scrolling list: the body runs behind the
  /// header, and once scrolled the header becomes a solid bar with a rule over
  /// the content passing under it. The body's top
  /// `MediaQuery.padding` then includes the header, so its list must use it as
  /// top padding. Tabs that pin controls above their list leave this off:
  /// nothing scrolls under their header, so there is nothing to cover.
  final bool scrollsUnderHeader;

  /// Bottom padding for a tab's scrolling content. The home shell draws the
  /// nav over the body (`extendBody`), and the Scaffold folds the bar's
  /// height into the body's `MediaQuery.padding.bottom`, so the last row ends
  /// above the bar.
  static double tabBottomPadding(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + Insets.xxl;

  const ScreenScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.showBack = false,
    this.floatingActionButton,
    this.bottomNav,
  })  : includeScaffold = true,
        collapsingHeader = false,
        scrollsUnderHeader = false;

  const ScreenScaffold.tab({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.scrollsUnderHeader = false,
  })  : showBack = false,
        floatingActionButton = null,
        bottomNav = null,
        includeScaffold = false,
        collapsingHeader = true;

  @override
  State<ScreenScaffold> createState() => _ScreenScaffoldState();
}

class _ScreenScaffoldState extends State<ScreenScaffold> {
  double _scrollOffset = 0;

  bool _handleScroll(ScrollNotification notification) {
    if (!widget.collapsingHeader ||
        notification.metrics.axis != Axis.vertical ||
        notification.depth > 1) {
      return false;
    }

    final nextOffset = notification.metrics.pixels.clamp(0.0, 80.0);
    if ((nextOffset - _scrollOffset).abs() >= 0.5) {
      setState(() => _scrollOffset = nextOffset);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.collapsingHeader
        ? _CollapsingTabHeader(
            title: widget.title,
            actions: widget.actions,
            scrollOffset: _scrollOffset,
          )
        : AppHeader(
            title: widget.title,
            actions: widget.actions,
            showBack: widget.showBack,
          );
    final Widget content;
    if (widget.scrollsUnderHeader) {
      final media = MediaQuery.of(context);
      // A solid bar only once something is under it: at the top of the list the
      // large title sits on the ground. Switched, never faded.
      final covered = _scrollOffset >= 4;
      final top = SafeArea(bottom: false, child: header);
      content = AppBackground(
        child: NotificationListener<ScrollNotification>(
          onNotification: _handleScroll,
          child: Stack(
            children: [
              Positioned.fill(
                child: MediaQuery(
                  data: media.copyWith(
                    padding: media.padding.copyWith(
                      top: media.padding.top +
                          _CollapsingTabHeader.expandedHeight,
                    ),
                  ),
                  child: widget.body,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: covered
                    ? GlassSurface(
                        kind: GlassKind.nav,
                        edge: GlassEdge.bottom,
                        child: top,
                      )
                    : top,
              ),
            ],
          ),
        ),
      );
    } else {
      content = AppBackground(
        child: SafeArea(
          bottom: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: Column(
              children: [
                header,
                Expanded(child: widget.body),
              ],
            ),
          ),
        ),
      );
    }
    if (!widget.includeScaffold && Scaffold.maybeOf(context) != null) {
      return content;
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.bottomNav,
      body: content,
    );
  }
}

class _CollapsingTabHeader extends StatelessWidget {
  static const expandedHeight = 96.0;
  static const _collapsedHeight = 56.0;
  static const _collapseDistance = 64.0;

  final String title;
  final List<Widget> actions;
  final double scrollOffset;

  const _CollapsingTabHeader({
    required this.title,
    required this.actions,
    required this.scrollOffset,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (scrollOffset / _collapseDistance).clamp(0.0, 1.0);
    final height =
        expandedHeight + ((_collapsedHeight - expandedHeight) * progress);
    final largeOpacity = 1 - progress;
    final compactOpacity = progress;

    return Semantics(
      container: true,
      header: true,
      label: title,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
          child: Stack(
            children: [
              if (compactOpacity > 0.01)
                Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    height: _collapsedHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: compactOpacity,
                          // Scales down to fit rather than ending in "...":
                          // a title cut to "NUTRIT..." names nothing.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              title,
                              maxLines: 1,
                              softWrap: false,
                              style: AppAccessibility.adjustStyle(
                                context,
                                AppType.title1(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (largeOpacity > 0.01)
                Positioned(
                  left: 0,
                  right: actions.isEmpty ? 0 : 56,
                  bottom: Insets.md * (1 - progress),
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: largeOpacity,
                      child: Transform.translate(
                        offset: Offset(0, -8 * progress),
                        // Same as the compact title: shrink, never "NUTRIT...".
                        // Still grows with the user's text size until the
                        // word no longer fits the line.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            maxLines: 1,
                            softWrap: false,
                            style: AppAccessibility.adjustStyle(
                              context,
                              AppType.largeTitle(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (actions.isNotEmpty)
                Positioned(
                  top: Insets.xs,
                  right: 0,
                  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final bool showBack;
  const AppHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The back caret's own empty space hangs in the margin, so the title
      // starts close to the line the content starts on.
      padding: EdgeInsets.fromLTRB(
          showBack ? Insets.xs : Insets.lg, Insets.sm, Insets.lg, Insets.sm),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
        child: Row(
          children: [
            if (showBack)
              _IconBtn(
                icon: AppIcons.caretLeft,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            Expanded(
              child: Text(
                title,
                style: AppAccessibility.adjustStyle(context, AppType.title1()),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: PressScale(
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppAccessibility.minTouchTarget,
          child: Icon(icon, color: AppColors.textPrimary, size: 26),
        ),
      ),
    );
  }
}

class HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? label;
  const HeaderIcon(this.icon, {super.key, this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: onTap != null,
      label: label,
      child: PressScale(
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppAccessibility.minTouchTarget,
          child: Icon(icon,
              color: AppAccessibility.textSecondary(context), size: 22),
        ),
      ),
    );
  }
}
