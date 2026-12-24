import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';

/// Wraps a tappable surface so it responds on press-*down*, not on release.
///
/// Respond on pointer-down: waiting for touch-up to show feedback feels dead.
/// The surface changes colour under the finger (a wash of the text colour, on
/// yellow and on ink) and a haptic confirms the tap. Nothing is scaled or
/// moved, so there is nothing to drop under reduced motion.
///
/// ## Keyboard
///
/// An enabled surface is a tab stop. Enter and Space activate it once per key
/// press (holding the key does not repeat, so a held Enter cannot submit twice).
/// While focus came from the keyboard, a ring in the accent text role outlines
/// the surface; a touch or mouse press hides it again. A surface with no
/// [onTap] is not focusable.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Off for a surface that draws its own pressed colour.
  final bool wash;

  /// Haptic fired on tap. Defaults to [AppHaptics.tap]; pass a different one
  /// for commits or selections, or null for surfaces that shouldn't buzz.
  final VoidCallback? haptic;

  /// Corner radius of the keyboard focus ring. Match the surface's own shape:
  /// [Radii.tile] for a chip, [Radii.card] for a card.
  final BorderRadius focusBorderRadius;

  /// Colour of the focus ring where the sheet's own ([PosterInk.focus]) would
  /// not be seen: on a filled block, the colour of its label.
  final Color? focusColor;

  /// How far inside the edge the ring is drawn. A surface with an outline or a
  /// fill of its own needs a gap, or the ring melts into it.
  final double focusInset;

  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.wash = true,
    this.haptic = AppHaptics.tap,
    this.focusBorderRadius =
        const BorderRadius.all(Radius.circular(Radii.button)),
    this.focusColor,
    this.focusInset = 0,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  /// Enter and Space, on every platform. Repeats are excluded so a held key
  /// activates once.
  static const Map<ShortcutActivator, Intent> _activationKeys = {
    SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false):
        ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter, includeRepeats: false):
        ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
        ActivateIntent(),
  };

  final FocusNode _focusNode = FocusNode(debugLabel: 'PressScale');
  bool _pressed = false;
  bool _keyboardFocused = false;

  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
      if (widget.onTap != null) _handleTap();
      return null;
    }),
  };

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  /// A held Enter or Space reaches the app-wide default shortcuts as repeat
  /// events, which would activate the surface again and again. Consume them
  /// while this surface has focus.
  KeyEventResult _swallowActivationRepeats(FocusNode _, KeyEvent event) {
    final activationKey = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space;
    if (event is KeyRepeatEvent &&
        activationKey &&
        _focusNode.hasPrimaryFocus) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _setKeyboardFocused(bool value) {
    if (_keyboardFocused == value) return;
    setState(() => _keyboardFocused = value);
  }

  void _handleTap() {
    widget.haptic?.call();
    widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final showRing = enabled && _keyboardFocused;

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _swallowActivationRepeats,
      child: FocusableActionDetector(
        focusNode: _focusNode,
        enabled: enabled,
        shortcuts: _activationKeys,
        actions: _actions,
        onShowFocusHighlight: _setKeyboardFocused,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _setPressed(true) : null,
          // Cancel-by-dragging-away is part of the tap contract: pressing, sliding
          // off, and releasing must not fire the action, and the surface must
          // visibly let go.
          onTapCancel: enabled ? () => _setPressed(false) : null,
          onTapUp: enabled ? (_) => _setPressed(false) : null,
          onTap: enabled ? _handleTap : null,
          onLongPress: widget.onLongPress,
          // Always present, so focus moving on or off never rebuilds the child's
          // subtree. It only paints while the keyboard has focus.
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              color: enabled && _pressed && widget.wash
                  ? PosterInk.of(context).pressed
                  : null,
              borderRadius: widget.focusBorderRadius,
              border: showRing
                  ? Border.all(
                      color: widget.focusColor ?? PosterInk.of(context).focus,
                      width: FocusTokens.ringWidth,
                      // -1 is just inside the edge, each further -2 one ring
                      // width deeper.
                      strokeAlign: BorderSide.strokeAlignInside -
                          2 * widget.focusInset / FocusTokens.ringWidth,
                    )
                  : null,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
