import 'package:flutter/material.dart';

/// Swaps peers in place: the tabs of the home shell. A straight cut, because
/// nothing moved and the selected tab already says what changed.
///
/// The child stays mounted across switches. The shell keeps its tabs in an
/// `IndexedStack` underneath, so a tab keeps its scroll position and its own
/// selections when the athlete comes back.
class FadeThrough extends StatelessWidget {
  /// What is on show. A change is drawn in the next frame, with no animation.
  final Object switchKey;
  final Widget child;

  const FadeThrough({
    super.key,
    required this.switchKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => child;
}
