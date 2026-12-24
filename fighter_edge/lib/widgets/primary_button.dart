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

  /// The tap was taken and the answer is on its way: the button keeps its
  /// colour and its words, shows a moving rule and cannot be pressed again.
  final bool busy;

  const PrimaryButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.expand = false,
    this.color,
    this.scale = ButtonScale.regular,
    this.bottomInset = 0,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = PosterInk.of(context);
    final off = onPressed == null && !busy;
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
      busy: busy,
      onPressed: busy ? null : onPressed,
      // The primary button is the screen's commitment: it starts the session,
      // saves the plan, takes the payment. It earns a heavier confirmation
      // than an ordinary card tap.
      haptic: AppHaptics.commit,
      fill: off ? ink.track : fill,
      pressedFill: color ?? ink.actionPressed,
      foreground: off ? ink.soft : onFill,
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

  /// Null when what the button does is felt by itself, like the bell after
  /// Skip: one event, one haptic.
  final VoidCallback? haptic;

  const GhostButton(this.label,
      {super.key,
      this.onPressed,
      this.icon,
      this.expand = false,
      this.scale = ButtonScale.regular,
      this.haptic = AppHaptics.tap});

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
      haptic: haptic,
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
    this.busy = false,
  });

  final String label;
  final IconData? icon;
  final bool expand;
  final ButtonScale scale;
  final VoidCallback? onPressed;
  final VoidCallback? haptic;
  final Color? fill;
  final Color pressedFill;
  final Color foreground;
  final Color? outline;
  final bool outlined;
  final double bottomInset;
  final bool busy;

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
    final metrics = PosterMetrics.of(context);
    final height = switch (widget.scale) {
      ButtonScale.regular => AppAccessibility.minTouchTarget,
      ButtonScale.medium => PosterTokens.buttonOutlined,
      ButtonScale.large =>
        widget.outlined ? PosterTokens.buttonLarge : metrics.buttonLarge,
      ButtonScale.foot => metrics.foot,
    };
    final style = switch (widget.scale) {
      ButtonScale.regular => PosterType.buttonRegular(color: widget.foreground),
      ButtonScale.medium => PosterType.button(color: widget.foreground),
      ButtonScale.large => widget.outlined
          ? PosterType.button(color: widget.foreground)
          : PosterType.buttonLarge(color: widget.foreground),
      ButtonScale.foot => PosterType.buttonFoot(
          color: widget.foreground, compact: metrics.compact),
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
          wash: false,
          focusBorderRadius: BorderRadius.zero,
          // On a filled block only the label's colour is sure to be seen.
          focusColor: widget.outlined ? null : widget.foreground,
          focusInset: FocusTokens.inset,
          child: AnimatedContainer(
            duration: metrics.press,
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
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _ButtonContent(
                      label: widget.label,
                      icon: widget.icon,
                      style: style,
                      expand: widget.expand,
                      oneLine: widget.scale != ButtonScale.regular,
                    ),
                    if (widget.busy)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _BusyRule(color: widget.foreground),
                      ),
                  ],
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

/// A rule that keeps growing across the foot of a busy button. With reduced
/// motion it is simply there.
class _BusyRule extends StatefulWidget {
  const _BusyRule({required this.color});

  final Color color;

  @override
  State<_BusyRule> createState() => _BusyRuleState();
}

class _BusyRuleState extends State<_BusyRule>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run =
      AnimationController(vsync: this, duration: MotionTokens.loadingPulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.value = 1;
    } else if (!_run.isAnimating) {
      _run.repeat();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _run,
          builder: (context, child) => FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: _run.value,
            child: child,
          ),
          child: SizedBox(
            height: PosterTokens.ruleHeavy,
            child: ColoredBox(color: widget.color),
          ),
        ),
      );
}
