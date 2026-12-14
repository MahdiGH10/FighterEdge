import 'package:flutter/material.dart';

import '../../../../../l10n/gen/app_localizations.dart';
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_theme.dart';
import '../../../../../theme/app_typography.dart';
import '../../controllers/edge_fuel_setup_controller.dart';
import '../../widgets/safety_screening_fields.dart';

/// Step 3 of 7 — the health check (master prompt §6, "Validation and
/// safety"). It was the tail of the body step; on its own page the six yes/no
/// flags and the "I reviewed" box get the whole screen, and the body page is
/// short enough to finish in one go.
class HealthStep extends StatelessWidget {
  final EdgeFuelSetupController controller;
  const HealthStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final draft = controller.draft;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: Insets.lg),
      children: [
        Text(l.setupHealthTitle, style: AppType.title1()),
        const SizedBox(height: Insets.sm),
        Text(
          l.setupHealthHint,
          style: AppType.subhead(color: AppColors.textSecondary),
        ),
        const SizedBox(height: Insets.lg),
        SafetyScreeningFields(
          showHeading: false,
          flags: draft.safetyFlags,
          status: draft.screeningStatus,
          onFlagsChanged: controller.setSafetyFlags,
          onReviewedChanged: controller.setScreeningReviewed,
        ),
      ],
    );
  }
}
