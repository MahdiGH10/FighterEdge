import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'press_scale.dart';

/// How big a button is printed.
enum ButtonScale {
  /// Beside other controls, on any screen.
  regular,

  /// An outlined action that spans a screen with nothing filled on it.
  medium,

  /// A screen's one action, or a glove-sized control beside it.
  large,

  /// The whole foot of the session player.
  foot,
}

/// The screen's one filled action: a square block in the ink of the sheet it
/// is on (see [PosterInk]). Pressing changes its colour; nothing moves.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  /// The fill. Null takes the action colour of the sheet.
  final Color? color;
  final ButtonScale scale;

  /// Extra height under the label, for a home indicator the block runs behind.
  final double bottomInset;

  const PrimaryButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.expand = false,
    this.color,
    this.scale = ButtonScale.regular,
    this.bottomInset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final fill = color ?? ink.action;
    final onFill = color == null
        ? ink.onAction
        : ThemeData.estimateBrightnessForColor(color!) == Brightness.dark
            ? PosterColors.white
            : PosterColors.ink;
    return _Block(
      label: label,
      icon: icon,
      expand: expand,
      scale: scale,
      bottomInset: bottomInset,
      onPressed: onPressed,
      // The primary button is the screen's commitment: it starts the session,
      // saves the plan, takes the payment. It earns a heavier confirmation
      // than an ordinary card tap.
      haptic: AppHaptics.commit,
      fill: onPressed == null ? ink.track : fill,
      pressedFill: color ?? ink.actionPressed,
      foreground: onPressed == null ? ink.soft : onFill,
    );
  }
}

/// Secondary (outlined) button.
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final ButtonScale scale;

  const GhostButton(this.label,
      {super.key,
      this.onPressed,
      this.icon,
      this.expand = false,
      this.scale = ButtonScale.regular});

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final color = onPressed == null ? ink.soft : ink.display;
    return _Block(
      label: label,
      icon: icon,
      expand: expand,
      scale: scale,
      outlined: true,
      onPressed: onPressed,
      haptic: AppHaptics.tap,
      outline: color,
      pressedFill: ink.track,
      foreground: color,
    );
  }
}

/// The square block both buttons are.
class _Block extends StatefulWidget {
  const _Block({
    required this.label,
    required this.icon,
    required this.expand,
    required this.scale,
    required this.onPressed,
    required this.haptic,
    required this.pressedFill,
    required this.foreground,
    this.fill,
    this.outline,
    this.outlined = false,
    this.bottomInset = 0,
  });

  final String label;
  final IconData? icon;
  final bool expand;
  final ButtonScale scale;
  final VoidCallback? onPressed;
  final VoidCallback haptic;
  final Color? fill;
  final Color pressedFill;
  final Color foreground;
  final Color? outline;
  final bool outlined;
  final double bottomInset;

  @override
  State<_Block> createState() => _BlockState();
}

class _BlockState extends State<_Block> {
  bool _pressed = false;

  void _press(bool value) {
    if (widget.onPressed == null || value == _pressed) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).height < PosterTokens.compactHeight;
    final height = switch (widget.scale) {
      ButtonScale.regular => AppAccessibility.minTouchTarget,
      ButtonScale.medium => PosterTokens.buttonOutlined,
      ButtonScale.large => widget.outlined || !compact
          ? PosterTokens.buttonLarge
          : PosterTokens.buttonLargeCompact,
      ButtonScale.foot =>
        compact ? PosterTokens.footCompact : PosterTokens.foot,
    };
    final style = switch (widget.scale) {
      ButtonScale.regular => PosterType.buttonRegular(color: widget.foreground),
      ButtonScale.medium => PosterType.button(color: widget.foreground),
      ButtonScale.large => widget.outlined
          ? PosterType.button(color: widget.foreground)
          : PosterType.buttonLarge(color: widget.foreground),
      ButtonScale.foot =>
        PosterType.buttonFoot(color: widget.foreground, compact: compact),
    };
    return Semantics(
      container: true,
      button: true,
      enabled: widget.onPressed != null,
      child: Listener(
        onPointerDown: (_) => _press(true),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: PressScale(
          onTap: widget.onPressed,
          haptic: widget.haptic,
          pressedScale: 1,
          focusBorderRadius: BorderRadius.zero,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _pressed ? widget.pressedFill : widget.fill,
              border: widget.outline == null
                  ? null
                  : Border.all(
                      color: widget.outline!, width: PosterTokens.outline),
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.bottomInset),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: _ButtonContent(
                  label: widget.label,
                  icon: widget.icon,
                  style: style,
                  expand: widget.expand,
                  oneLine: widget.scale != ButtonScale.regular,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label and icon shared by both buttons, sized to the room they get.
///
/// Two buttons side by side on a 390pt phone leave each about 150pt; with
/// full padding and an icon, a label like "START CAMP" was cut to "START CA…".
/// Below [_compactWidth] the button drops its icon and tightens its padding,
/// because the words are the part the user has to read.
class _ButtonContent extends StatelessWidget {
  final String label;
  final IconData? icon;
  final TextStyle style;
  final bool expand;

  /// Big labels stay on one line and give way in size when the user's text
  /// setting makes them wider than the block.
  final bool oneLine;

  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.style,
    required this.expand,
    required this.oneLine,
  });

  static const double _compactWidth = 168;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _compactWidth;
        final text = Text(
          label,
          textAlign: TextAlign.center,
          style: AppAccessibility.adjustStyle(context, style),
        );
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? Insets.sm : Insets.xl,
            vertical: Insets.xs,
          ),
          child: Center(
            widthFactor: expand ? null : 1,
            heightFactor: 1,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null && !compact) ...[
                  Icon(icon, size: IconSizes.inline, color: style.color),
                  const SizedBox(width: Insets.sm),
                ],
                Flexible(
                  child: oneLine
                      ? FittedBox(fit: BoxFit.scaleDown, child: text)
                      : text,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
