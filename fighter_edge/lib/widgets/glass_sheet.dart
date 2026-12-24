import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/poster.dart';
import 'glass_surface.dart';

/// Shows a bottom sheet: a solid sheet on ink with a heavy rule along its top
/// edge, whatever the ground of the screen behind it.
///
/// Use this instead of a bare `showModalBottomSheet`. Open one at a time.
///
/// Do not use it for a `DraggableScrollableSheet`: that widget fills the whole
/// modal height whatever the sheet's visible size, so the surface would cover
/// the screen. Give those an [AppColors.surface] sheet with [sheetShape]
/// instead.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = false,
  bool useSafeArea = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: useSafeArea,
    backgroundColor: AppColors.transparent,
    elevation: 0,
    barrierColor: AppColors.scrim,
    shape: sheetShape,
    builder: (sheetContext) => GlassSurface(
      kind: GlassKind.sheet,
      borderRadius: sheetRadius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDragHandle) const _Grabber(),
          Flexible(child: builder(sheetContext)),
        ],
      ),
    ),
  );
}

/// The top corners of every sheet.
const sheetRadius = BorderRadius.vertical(top: Radius.circular(Radii.sheet));

/// The same top rule as a shape, for a sheet that paints its own surface.
const sheetShape = Border(
  top: BorderSide(color: AppColors.textPrimary, width: PosterTokens.ruleHeavy),
);

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.only(top: Insets.md, bottom: Insets.xs),
        child: Center(
          child: SizedBox(
            width: Insets.xxxl,
            height: PosterTokens.ruleHeavy,
            child: ColoredBox(color: AppColors.borderStrong),
          ),
        ),
      ),
    );
  }
}
