import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A loading placeholder shaped like the content it stands in for.
///
/// A centred spinner says "wait" and nothing else; a skeleton says what is
/// coming and where, so the page does not jump when it lands. The whole group
/// breathes on one shared animation rather than each block on its own.
class Skeleton extends StatefulWidget {
  final Widget child;
  const Skeleton({super.key, required this.child});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: MotionTokens.loadingPulse,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion: hold still at the resting shade instead of pulsing.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      excludeSemantics: true,
      child: FadeTransition(
        opacity: Tween<double>(begin: .45, end: 1).animate(
          CurvedAnimation(parent: _pulse, curve: MotionTokens.pulse),
        ),
        child: widget.child,
      ),
    );
  }
}

/// One block inside a [Skeleton].
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = Radii.button,
  });

  /// A line of text at body size.
  const SkeletonBox.line({super.key, this.width})
      : height = Insets.lg,
        radius = Insets.xs;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Stands in for one step of a setup flow (Fuel setup, first-run onboarding)
/// while its saved draft loads: the step label and bar, a question, and a
/// column of choices. With [pinnedAction] it also holds the place of the
/// bottom bar's button, so nothing jumps when the real step lands.
class SetupStepSkeleton extends StatelessWidget {
  final bool pinnedAction;
  const SetupStepSkeleton({super.key, this.pinnedAction = false});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            Insets.lg, Insets.sm, Insets.lg, Insets.none),
        child: Column(
          children: [
            // Clipped, never scrolled: a short screen or large text must not
            // overflow a placeholder.
            Expanded(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SkeletonBox.line(width: 120),
                    const SizedBox(height: Insets.sm),
                    const SkeletonBox(
                        height: Insets.xs + Insets.xxs, radius: Radii.chip),
                    const SizedBox(height: Insets.xxl),
                    const SkeletonBox(width: 240, height: Insets.xxl),
                    const SizedBox(height: Insets.md),
                    const SkeletonBox.line(),
                    const SizedBox(height: Insets.xl),
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(height: Insets.sm),
                      const SkeletonBox(height: 72, radius: Radii.card),
                    ],
                  ],
                ),
              ),
            ),
            if (pinnedAction) ...[
              const SizedBox(height: Insets.md),
              // Where the bar's button will be: the bar insets it a little
              // further than the page.
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Insets.xs),
                child: SkeletonBox(
                    height: AppAccessibility.minTouchTarget,
                    radius: Radii.button),
              ),
              const SizedBox(height: Insets.xl),
            ],
          ],
        ),
      ),
    );
  }
}
