import 'package:flutter/material.dart';

import '../theme/app_accessibility.dart';
import '../theme/app_icons.dart';
import '../theme/bout_sheet.dart';
import 'fit_text.dart';
import 'press_scale.dart';

/// A printed rule. The three weights carry the order of the sheet: thick on
/// top of it, thin around a table, a hairline between rows.
class BoutRule extends StatelessWidget {
  const BoutRule.thick({super.key})
      : height = BoutSizes.ruleThick,
        color = BoutColors.ink;
  const BoutRule.thin({super.key})
      : height = BoutSizes.ruleThin,
        color = BoutColors.ink;
  const BoutRule.hair({super.key, this.color = BoutColors.hairline})
      : height = BoutSizes.ruleThin;

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, child: ColoredBox(color: color));
}

/// A square box, solid when done. No drawn tick: a filled box is the tick.
class BoutTick extends StatelessWidget {
  const BoutTick({super.key, required this.done, required this.size});

  final bool done;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(
          color: BoutColors.ink,
          width: BoutSizes.tickBorder,
        ),
      ),
      // Fills left to right the moment a session is saved.
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: done ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : BoutSizes.tick,
        curve: Curves.easeOut,
        builder: (context, value, _) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: value,
            heightFactor: 1,
            child: const ColoredBox(color: BoutColors.ink),
          ),
        ),
      ),
    );
  }
}

/// One box per planned session of the week.
class BoutTicks extends StatelessWidget {
  const BoutTicks({super.key, required this.done, required this.total});

  final int done;
  final int total;

  static double widthOf(int total) => total <= 0
      ? 0
      : total * BoutSizes.weekTick + (total - 1) * BoutSizes.weekTickGap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Wrap(
          spacing: BoutSizes.weekTickGap,
          runSpacing: BoutSizes.weekTickGap,
          children: [
            for (var i = 0; i < total; i++)
              BoutTick(done: i < done, size: BoutSizes.weekTick),
          ],
        ),
      );
}

/// A row of the sheet that leads somewhere: words, then a caret.
class BoutLinkRow extends StatelessWidget {
  const BoutLinkRow({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.filled = false,
    required this.onTap,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;

  /// Solid ink with white words: the selected row of a section.
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = filled ? BoutColors.white : BoutColors.ink;
    return Semantics(
      container: true,
      button: true,
      child: PressScale(
        onTap: onTap,
        pressedScale: 1,
        focusBorderRadius: BorderRadius.zero,
        child: ColoredBox(
          color: filled ? BoutColors.ink : BoutColors.paper,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppAccessibility.minTouchTarget,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: filled ? BoutSizes.md : 0,
                vertical: BoutSizes.md,
              ),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: BoutSizes.icon, color: iconColor ?? color),
                    const SizedBox(width: BoutSizes.sm),
                  ],
                  Expanded(
                    child:
                        Text(title, style: BoutType.bodyStrong(color: color)),
                  ),
                  const SizedBox(width: BoutSizes.sm),
                  Icon(AppIcons.caretRight, size: BoutSizes.icon, color: color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet underlined words that act. Links are ink, never red.
class BoutTextAction extends StatelessWidget {
  const BoutTextAction(
    this.label, {
    super.key,
    required this.onTap,
    this.color = BoutColors.ink,
    this.underline = true,
    this.alignment = Alignment.center,
    this.padding = EdgeInsets.zero,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool underline;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      child: PressScale(
        onTap: onTap,
        focusBorderRadius: BorderRadius.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppAccessibility.minTouchTarget,
            minHeight: AppAccessibility.minTouchTarget,
          ),
          child: Padding(
            padding: padding,
            child: Align(
              alignment: alignment,
              widthFactor: 1,
              heightFactor: 1,
              // A drawn rule under the words, clear of their feet.
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: underline
                      ? Border(
                          bottom: BorderSide(
                              color: color, width: BoutSizes.underline),
                        )
                      : null,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: BoutType.bodyStrong(color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One sentence about the account and what to do about it.
class BoutNotice extends StatelessWidget {
  const BoutNotice({
    super.key,
    required this.message,
    required this.action,
    required this.onAction,
    this.icon,
  });

  final String message;
  final String action;
  final VoidCallback? onAction;

  /// Only for a warning, in the warning colour.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final words = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: BoutSizes.icon, color: BoutColors.warning),
          ),
          const SizedBox(width: BoutSizes.sm),
        ],
        Expanded(child: Text(message, style: BoutType.bodyStrong())),
      ],
    );
    final link = BoutTextAction(action, onTap: onAction);
    // At large text the action drops under the sentence.
    if (AppAccessibility.isLargeText(context)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: BoutSizes.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [words, link],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BoutSizes.md),
      child: Row(
        children: [
          Expanded(child: words),
          const SizedBox(width: BoutSizes.lg),
          link,
        ],
      ),
    );
  }
}

/// How a button looks on the bout sheet. `PrimaryButton` and `GhostButton`
/// take one; without it they keep the look of the dark screens.
@immutable
class BoutButtonStyle {
  const BoutButtonStyle({
    required this.fill,
    required this.pressed,
    required this.text,
    this.border,
    this.height = BoutSizes.mainButton,
    this.large = false,
  });

  /// The one main action.
  const BoutButtonStyle.main(
      {double height = BoutSizes.mainButton, bool large = false})
      : this(
          fill: BoutColors.red,
          pressed: BoutColors.redPressed,
          text: BoutColors.white,
          height: height,
          large: large,
        );

  /// Pause on the paper.
  const BoutButtonStyle.ink({required double height})
      : this(
          fill: BoutColors.ink,
          pressed: BoutColors.inkPressed,
          text: BoutColors.white,
          height: height,
          large: true,
        );

  /// Pause on the blue rest screen.
  const BoutButtonStyle.white({required double height})
      : this(
          fill: BoutColors.white,
          pressed: BoutColors.whitePressed,
          text: BoutColors.ink,
          height: height,
          large: true,
        );

  /// An outline on [ground].
  BoutButtonStyle.outline({
    BoutGround ground = BoutGround.paper,
    double height = BoutSizes.outlineButton,
  }) : this(
          fill: ground.fill,
          pressed: ground.line,
          text: ground.text,
          border: ground.text,
          height: height,
        );

  final Color fill;
  final Color pressed;
  final Color text;
  final Color? border;
  final double height;

  /// Sized for gloves and for two metres.
  final bool large;

  TextStyle get type => large
      ? BoutType.buttonGlove(color: text)
      : border == null
          ? BoutType.button(color: text)
          : BoutType.buttonOutline(color: text);
}

/// The face of a bout sheet button: flat, square, the label on one line.
class BoutButtonFace extends StatefulWidget {
  const BoutButtonFace({
    super.key,
    required this.label,
    required this.style,
    required this.enabled,
  });

  final String label;
  final BoutButtonStyle style;
  final bool enabled;

  @override
  State<BoutButtonFace> createState() => _BoutButtonFaceState();
}

class _BoutButtonFaceState extends State<BoutButtonFace> {
  bool _down = false;

  void _set(bool down) {
    if (widget.enabled && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final enabled = widget.enabled;
    final border = enabled ? style.border : BoutColors.inkSoft;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: !enabled
              ? BoutColors.paper
              : _down
                  ? style.pressed
                  : style.fill,
          borderRadius: BorderRadius.circular(BoutSizes.radius),
          border: border == null
              ? null
              : Border.all(
                  color: border,
                  width: enabled ? BoutSizes.buttonBorder : BoutSizes.ruleThin,
                ),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: style.height),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BoutSizes.md),
            child: Center(
              heightFactor: 1,
              child: FitText(
                widget.label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: enabled
                    ? style.type
                    : style.type.copyWith(color: BoutColors.inkSoft),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
