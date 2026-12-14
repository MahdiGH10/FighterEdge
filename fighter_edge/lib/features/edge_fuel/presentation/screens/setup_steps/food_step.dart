import 'package:flutter/material.dart';
import '../../../../../l10n/gen/app_localizations.dart';
import '../../../../../theme/app_icons.dart';

import '../../../../../theme/app_accessibility.dart';
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_theme.dart';
import '../../../../../theme/app_typography.dart';
import '../../../../../widgets/app_text_field.dart';
import '../../controllers/edge_fuel_setup_controller.dart';
import '../../../../../widgets/press_scale.dart';

/// Step 5 of 6 — food preferences (master prompt §6.5). Nothing here is
/// consumed by the deterministic engine or by EF-1 — it's captured now so
/// the recipe system (a later sprint) doesn't need a second onboarding pass.
class FoodStep extends StatefulWidget {
  final EdgeFuelSetupController controller;
  const FoodStep({super.key, required this.controller});

  @override
  State<FoodStep> createState() => _FoodStepState();
}

class _FoodStepState extends State<FoodStep> {
  static const _diets = [
    'omnivore',
    'vegetarian',
    'vegan',
    'pescatarian',
    'halal',
  ];
  static const _budgets = ['low', 'medium', 'high'];
  static const _cookingTimes = ['quick', 'moderate', 'extended'];

  late final TextEditingController _allergens;
  late final TextEditingController _dislikes;

  @override
  void initState() {
    super.initState();
    final draft = widget.controller.draft;
    _allergens = TextEditingController(text: draft.allergens.join(', '));
    _dislikes = TextEditingController(text: draft.dislikedFoods.join(', '));
  }

  @override
  void dispose() {
    _allergens.dispose();
    _dislikes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final controller = widget.controller;
    final draft = controller.draft;
    final mealsPerDay = draft.mealsPerDay ?? 3;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: Insets.lg),
      children: [
        Text(l.fuelFoodQuestion, style: AppType.title1()),
        const SizedBox(height: Insets.sm),
        Text(
          l.fuelFoodHint,
          style: AppType.subhead(color: AppColors.textSecondary),
        ),
        const SizedBox(height: Insets.xl),
        Text(l.fuelDietType, style: AppType.subhead(weight: FontWeight.w800)),
        const SizedBox(height: Insets.sm),
        _ChipRow(
          options: _diets,
          selected: draft.dietType,
          onSelected: (v) => controller.setFoodPreferences(dietType: v),
        ),
        const SizedBox(height: Insets.lg),
        AppTextField(
          controller: _allergens,
          label: l.fuelAllergens,
          icon: AppIcons.warning,
          onChanged: (_) => _commitList(_allergens,
              (list) => controller.setFoodPreferences(allergens: list)),
        ),
        const SizedBox(height: Insets.md),
        AppTextField(
          controller: _dislikes,
          label: l.fuelDislikes,
          icon: AppIcons.thumbsDown,
          onChanged: (_) => _commitList(_dislikes,
              (list) => controller.setFoodPreferences(dislikedFoods: list)),
        ),
        const SizedBox(height: Insets.lg),
        Text(l.fuelMealsPerDay,
            style: AppType.subhead(weight: FontWeight.w800)),
        const SizedBox(height: Insets.sm),
        Row(
          children: [
            _StepButton(
              icon: AppIcons.minus,
              semanticLabel: l.fuelFewerMeals,
              onTap: mealsPerDay <= 2
                  ? null
                  : () => controller.setFoodPreferences(
                      mealsPerDay: mealsPerDay - 1),
            ),
            SizedBox(
              width: LayoutTokens.stepperValue,
              child: Text('$mealsPerDay',
                  textAlign: TextAlign.center, style: AppType.title1()),
            ),
            _StepButton(
              icon: AppIcons.plus,
              semanticLabel: l.fuelMoreMeals,
              onTap: mealsPerDay >= 6
                  ? null
                  : () => controller.setFoodPreferences(
                      mealsPerDay: mealsPerDay + 1),
            ),
          ],
        ),
        const SizedBox(height: Insets.lg),
        Text(l.fuelBudget, style: AppType.subhead(weight: FontWeight.w800)),
        const SizedBox(height: Insets.sm),
        _ChipRow(
          options: _budgets,
          selected: draft.budgetBand,
          onSelected: (v) => controller.setFoodPreferences(budgetBand: v),
        ),
        const SizedBox(height: Insets.lg),
        Text(l.fuelCookingTime,
            style: AppType.subhead(weight: FontWeight.w800)),
        const SizedBox(height: Insets.sm),
        _ChipRow(
          options: _cookingTimes,
          selected: draft.cookingTimeBand,
          onSelected: (v) => controller.setFoodPreferences(cookingTimeBand: v),
        ),
      ],
    );
  }

  void _commitList(
    TextEditingController controller,
    void Function(List<String>) apply,
  ) {
    final list = controller.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    apply(list);
  }
}

class _ChipRow extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;
  const _ChipRow(
      {required this.options,
      required this.selected,
      required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        for (final value in options)
          ChoiceChip(
            label: Text(_optionLabel(l, value)),
            selected: value == selected,
            onSelected: (_) => onSelected(value),
            selectedColor: AppColors.surfaceElevated,
            backgroundColor: AppColors.backgroundRaised,
            side: BorderSide(
              color:
                  value == selected ? AppColors.textPrimary : AppColors.border,
            ),
            labelStyle: AppType.subhead(
              weight: FontWeight.w800,
              color: value == selected
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
            showCheckmark: false,
          ),
      ],
    );
  }

  String _optionLabel(L l, String value) => switch (value) {
        'omnivore' => l.fuelDietOmnivore,
        'vegetarian' => l.fuelDietVegetarian,
        'vegan' => l.fuelDietVegan,
        'pescatarian' => l.fuelDietPescatarian,
        'halal' => l.fuelDietHalal,
        'low' => l.fuelBudgetLow,
        'medium' => l.fuelBudgetMedium,
        'high' => l.fuelBudgetHigh,
        'quick' => l.fuelCookingQuick,
        'moderate' => l.fuelCookingModerate,
        'extended' => l.fuelCookingExtended,
        _ => value,
      };
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String semanticLabel;
  const _StepButton(
      {required this.icon, this.onTap, required this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: PressScale(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(Radii.tile),
          ),
          child: SizedBox.square(
            dimension: AppAccessibility.minTouchTarget,
            child: Icon(
              icon,
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
