import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/mat_theme.dart';
import 'press_scale.dart';

/// The main action: one solid pale mat, square and flat.
///
/// It is the brightest thing on the screen; nothing under or around it adds
/// to that.
class PrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  /// The fill. A dark fill takes pale text.
  final Color color;

  /// A line round a fill that is close to the ground it lies on.
  final BorderSide border;
  final double minHeight;

  /// Size and face of the label; the colour comes from [color].
  final TextStyle? labelStyle;

  const PrimaryButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.expand = false,
    this.color = MatColors.pale,
    this.border = BorderSide.none,
    this.minHeight = AppAccessibility.minTouchTarget,
    this.labelStyle,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final pale = widget.color.computeLuminance() > .3;
    final fill = !enabled
        ? MatColors.gone
        : _pressed && pale
            ? MatColors.paleWorn
            : widget.color;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: PressScale(
        onTap: widget.onPressed,
        onPressedChanged: (value) => setState(() => _pressed = value),
        focusBorderRadius: BorderRadius.circular(MatSizes.radius),
        // The primary button is the screen's commitment: it starts the session,
        // saves the plan, takes the payment. It earns a heavier confirmation
        // than an ordinary card tap.
        haptic: AppHaptics.commit,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(MatSizes.radius),
            border: Border.fromBorderSide(widget.border),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: widget.minHeight),
            child: _ButtonContent(
              label: widget.label,
              icon: widget.icon,
              color: !enabled
                  ? MatColors.soft
                  : pale
                      ? MatColors.deep
                      : MatColors.pale,
              expand: widget.expand,
              style: widget.labelStyle,
            ),
          ),
        ),
      ),
    );
  }
}

/// The second action: an outline in the ink of the ground it stands on.
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final double minHeight;
  final TextStyle? labelStyle;

  const GhostButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.expand = false,
    this.minHeight = AppAccessibility.minTouchTarget,
    this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    final field = MatField.of(context);
    final color = onPressed == null ? field.soft : field.ink;
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      child: PressScale(
        onTap: onPressed,
        focusBorderRadius: BorderRadius.circular(MatSizes.radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MatSizes.radius),
            border: Border.all(color: color, width: MatSizes.outline),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: _ButtonContent(
              label: label,
              icon: icon,
              color: color,
              expand: expand,
              style: labelStyle,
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
  final Color color;
  final bool expand;
  final TextStyle? style;

  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.color,
    required this.expand,
    this.style,
  });

  static const double _compactWidth = 168;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _compactWidth;
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? Insets.sm : Insets.xl,
            vertical: Insets.xs,
          ),
          child: Center(
            widthFactor: expand ? null : 1,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null && !compact) ...[
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: Insets.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppAccessibility.adjustStyle(
                      context,
                      style?.copyWith(color: color) ??
                          AppType.callout(
                            weight: FontWeight.w700,
                            color: color,
                            spacing: 0,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
