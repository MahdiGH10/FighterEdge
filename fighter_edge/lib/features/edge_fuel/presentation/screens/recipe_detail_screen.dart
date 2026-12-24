import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../theme/app_icons.dart';

import '../../../../billing/subscription.dart';
import '../../../../routing/app_navigation.dart';
import '../../../../routing/app_router.dart';
import '../../../../screens/paywall_screen.dart';
import '../../../../theme/app_accessibility.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_haptics.dart';
import '../../../../theme/app_theme.dart';
import '../../../../theme/app_typography.dart';
import '../../../../widgets/app_scaffold.dart';
import '../../../../widgets/primary_button.dart';
import '../../domain/calculators/recipe_nutrient_calculator.dart';
import '../../domain/models/food_enums.dart';
import '../../domain/models/food_item.dart';
import '../../domain/models/food_log_entry.dart';
import '../../domain/models/recipe.dart';
import '../../data/recipe_photos.dart';
import '../controllers/edge_fuel_controller.dart';
import '../controllers/recipe_library_controller.dart';
import '../controllers/nutrition_mode_controller.dart';
import '../widgets/nutrition_paused_view.dart';
import '../recipe_copy.dart';
import '../widgets/allergen_notice.dart';
import '../widgets/recipe_photo_image.dart';
import '../widgets/serving_stepper.dart';

/// Full recipe view with serving scaling and add-to-day (master prompt §5.3).
class RecipeDetailScreen extends StatefulWidget {
  final RecipeListing listing;
  final Map<String, FoodItem> foodsById;
  final Set<Allergen> conflictingAllergens;
  final bool locked;
  final double? initialServings;

  const RecipeDetailScreen({
    super.key,
    required this.listing,
    required this.foodsById,
    this.conflictingAllergens = const {},
    this.locked = false,
    this.initialServings,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late double _servings =
      widget.initialServings ?? widget.listing.recipe.servings.toDouble();
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final recipe = widget.listing.recipe;
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return NutritionPausedScreen(title: recipe.title);
    }

    // Master prompt §10: opening a premium recipe is an allowed upgrade
    // moment. It is also the ONLY one EF-3 introduces — never while the user
    // is actively logging food.
    if (widget.locked) {
      return ScreenScaffold(
        title: recipe.title,
        showBack: true,
        body: _LockedRecipe(title: recipe.title),
      );
    }

    final nutrients = RecipeNutrientCalculator.forServings(
      recipe,
      widget.foodsById,
      _servings,
    );
    final scale = _servings / (recipe.servings < 1 ? 1 : recipe.servings);
    final dayLoaded = context.watch<EdgeFuelController>().dayLoaded;

    return ScreenScaffold(
      title: recipe.title,
      showBack: true,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            Insets.lg, Insets.none, Insets.lg, Insets.xxl),
        children: [
          if (recipePhotoFor(recipe.id) case final photo?) ...[
            _RecipeHero(photo: photo),
            const SizedBox(height: Insets.lg),
          ],
          Text(
            recipe.description,
            style: AppType.callout(color: AppColors.textSecondary),
          ),
          const SizedBox(height: Insets.md),
          _MetaRow(listing: widget.listing),
          const SizedBox(height: Insets.xl),
          _ServingsCard(
            servings: _servings,
            onChanged: (v) => setState(() => _servings = v),
            nutrients: nutrients,
          ),
          const SizedBox(height: Insets.xl),
          const _SectionTitle('Ingredients'),
          const SizedBox(height: Insets.sm),
          for (final ingredient in recipe.ingredients)
            _IngredientRow(
              ingredient: ingredient,
              food: widget.foodsById[ingredient.foodId],
              scale: scale,
            ),
          const SizedBox(height: Insets.xl),
          const _SectionTitle('Method'),
          const SizedBox(height: Insets.sm),
          for (var i = 0; i < recipe.steps.length; i++)
            _StepRow(number: i + 1, text: recipe.steps[i]),
          if (recipe.substitutions.isNotEmpty) ...[
            const SizedBox(height: Insets.xl),
            const _SectionTitle('Swaps'),
            const SizedBox(height: Insets.sm),
            for (final sub in recipe.substitutions)
              _SubstitutionRow(
                from: widget.foodsById[sub.forFoodId]?.name ?? sub.forFoodId,
                to: widget.foodsById[sub.useFoodId]?.name ?? sub.useFoodId,
                reason: sub.reason,
              ),
          ],
          const SizedBox(height: Insets.xl),
          AllergenStatement(
            allergens: widget.listing.allergens,
            conflicting: widget.conflictingAllergens,
          ),
          const SizedBox(height: Insets.lg),
          const _Provenance(),
          const SizedBox(height: Insets.xl),
          PrimaryButton(
            _adding ? 'Adding…' : 'Add to today',
            icon: AppIcons.plusCircle,
            onPressed:
                _adding || !dayLoaded ? null : () => _addToDay(nutrients),
          ),
        ],
      ),
    );
  }

  Future<void> _addToDay(RecipeNutrients nutrients) async {
    final edgeFuel = context.read<EdgeFuelController>();
    if (!edgeFuel.dayLoaded) return;
    final recipe = widget.listing.recipe;
    setState(() => _adding = true);

    final entry = FoodLogEntry(
      // Deterministic-ish but unique: a user may legitimately add the same
      // recipe twice in a day, so the timestamp is part of the id.
      id: 'recipe-${recipe.id}-${DateTime.now().microsecondsSinceEpoch}',
      name: recipe.title,
      notes: RecipeCopy.servingsLabel(_servings),
      calories: nutrients.kcalRounded,
      proteinGrams: nutrients.proteinRounded,
      carbGrams: nutrients.carbsRounded,
      fatGrams: nutrients.fatRounded,
      source: FoodLogSource.recipe,
      loggedAt: DateTime.now(),
    );

    // Shown at once; storage confirms in the background (audit A-4).
    unawaited(edgeFuel.addEntry(entry));
    AppHaptics.commit();
    if (!mounted) return;
    setState(() => _adding = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${recipe.title} added — ${nutrients.kcalRounded} kcal',
          style: AppType.subhead(),
        ),
        backgroundColor: AppColors.surfaceElevated,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }
}

class _LockedRecipe extends StatelessWidget {
  final String title;
  const _LockedRecipe({required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Insets.xxl),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.premium.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(Radii.card),
                ),
                child: const Icon(
                  AppIcons.lockSimple,
                  size: 28,
                  color: AppColors.premium,
                ),
              ),
              const SizedBox(height: Insets.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppType.title1(),
              ),
              const SizedBox(height: Insets.sm),
              Text(
                'This one is part of the Pro recipe library. Everything you have '
                'already unlocked stays free.',
                textAlign: TextAlign.center,
                style: AppType.subhead(color: AppColors.textMuted),
              ),
              const SizedBox(height: Insets.xl),
              PrimaryButton(
                'See Pro',
                icon: AppIcons.lightning,
                onPressed: () => AppNavigation.push(
                  context,
                  AppRoutes.paywall,
                  extra: const PaywallRouteArgs(
                    highlight: Feature.edgeFuelPremiumRecipes,
                    trigger: PaywallTrigger.premiumRecipe,
                  ),
                  fallbackBuilder: (_) => const PaywallScreen(
                    highlight: Feature.edgeFuelPremiumRecipes,
                    trigger: PaywallTrigger.premiumRecipe,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final RecipeListing listing;
  const _MetaRow({required this.listing});

  @override
  Widget build(BuildContext context) {
    final recipe = listing.recipe;
    return Wrap(
      spacing: Insets.md,
      runSpacing: Insets.sm,
      children: [
        _Meta(AppIcons.clock, RecipeCopy.timeLabel(recipe.totalMinutes)),
        _Meta(AppIcons.forkKnife, RecipeCopy.mealTypeLabel(recipe.mealType)),
        if (recipe.trainingTiming != TrainingTiming.any)
          _Meta(
            AppIcons.barbell,
            RecipeCopy.timingLabel(recipe.trainingTiming),
          ),
        _Meta(AppIcons.creditCard, RecipeCopy.costLabel(recipe.costBand)),
        for (final tag in listing.dietTags)
          if (tag == DietTag.vegan || tag == DietTag.vegetarian)
            _Meta(AppIcons.leaf, RecipeCopy.dietLabel(tag)),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: Insets.xs),
          Text(text, style: AppType.subhead(color: AppColors.textSecondary)),
        ],
      );
}

class _ServingsCard extends StatelessWidget {
  final double servings;
  final ValueChanged<double> onChanged;
  final RecipeNutrients nutrients;

  const _ServingsCard({
    required this.servings,
    required this.onChanged,
    required this.nutrients,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Insets.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ServingStepper(servings: servings, onChanged: onChanged),
          const SizedBox(height: Insets.lg),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    AnimatedMacroValue(
                      value: nutrients.kcalRounded,
                      style: AppType.largeTitle(spacing: -0.5),
                    ),
                    Text(
                      'kcal',
                      style: AppType.micro(
                        color: AppColors.textMuted,
                        weight: FontWeight.w700,
                        spacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              _Macro('Protein', nutrients.proteinRounded, AppColors.protein),
              _Macro('Carbs', nutrients.carbsRounded, AppColors.carbs),
              _Macro('Fat', nutrients.fatRounded, AppColors.fats),
            ],
          ),
        ],
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  final String label;
  final int grams;
  final Color color;
  const _Macro(this.label, this.grams, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            AnimatedMacroValue(
              value: grams,
              suffix: 'g',
              style: AppType.title2(color: color),
            ),
            Text(
              label,
              style: AppType.micro(
                color: AppColors.textMuted,
                weight: FontWeight.w700,
                spacing: 0.8,
              ),
            ),
          ],
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppType.micro(
          color: AppColors.textMuted,
          weight: FontWeight.w700,
          spacing: 0.8,
        ),
      );
}

class _IngredientRow extends StatelessWidget {
  final RecipeIngredient ingredient;
  final FoodItem? food;
  final double scale;

  const _IngredientRow({
    required this.ingredient,
    required this.food,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final grams = ingredient.grams * scale;
    final label = ingredient.householdUnitLabel;
    final note = ingredient.note;
    final optional = ingredient.optional;

    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: LayoutTokens.quantityColumn,
            child: Text(
              '${grams.round()} g',
              style: AppType.subhead(
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food?.name ?? ingredient.foodId,
                  style: AppType.subhead(color: AppColors.textSecondary),
                ),
                if (label != null || note.isNotEmpty || optional)
                  Text(
                    [
                      // Household units are shown only at the original serving
                      // count — "2 tbsp" stops being true once you scale to
                      // 1.5x, and a wrong household measure is worse than none.
                      if (label != null && (scale - 1).abs() < 1e-9) label,
                      if (note.isNotEmpty) note,
                      if (optional) 'optional',
                    ].join(' · '),
                    style: AppType.subhead(color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final int number;
  final String text;
  const _StepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Insets.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: LayoutTokens.servingLabel,
              child: Text(
                '$number',
                style: AppType.title2(),
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: AppType.callout(
                  color: AppColors.textSecondary,
                  weight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      );
}

class _SubstitutionRow extends StatelessWidget {
  final String from;
  final String to;
  final String reason;

  const _SubstitutionRow({
    required this.from,
    required this.to,
    required this.reason,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Insets.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.arrowsLeftRight,
                size: 15, color: AppColors.textMuted),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Text(
                reason.isEmpty ? '$from → $to' : '$from → $to  ·  $reason',
                style: AppType.subhead(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      );
}

class _Provenance extends StatelessWidget {
  const _Provenance();

  @override
  Widget build(BuildContext context) => Text(
        RecipeCopy.draftNotice,
        style: AppType.subhead(color: AppColors.textMuted),
      );
}

/// The recipe photo with its credit. CC BY requires crediting the author and
/// licence; tapping the credit opens the photo's own page, which shows both.
class _RecipeHero extends StatelessWidget {
  final RecipePhoto photo;
  const _RecipeHero({required this.photo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: AspectRatio(
            aspectRatio: LayoutTokens.recipeHeroAspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  RecipePhotoImage(photo, displayWidth: constraints.maxWidth),
            ),
          ),
        ),
        Semantics(
          link: true,
          label: 'Photo by ${photo.author}, ${photo.license}. '
              'Opens the photo page.',
          excludeSemantics: true,
          child: InkWell(
            onTap: () => _openSource(),
            borderRadius: BorderRadius.circular(Radii.tile),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppAccessibility.minTouchTarget,
              ),
              child: Row(
                children: [
                  Icon(
                    AppIcons.camera,
                    size: IconSizes.small,
                    color: AppAccessibility.textMuted(context),
                  ),
                  const SizedBox(width: Insets.xs),
                  Expanded(
                    child: Text(
                      photo.credit,
                      style: AppType.subhead(
                        color: AppAccessibility.textMuted(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSource() async {
    AppHaptics.tap();
    try {
      await launchUrl(
        Uri.parse(photo.sourceUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // No browser available: the credit stays visible on screen.
    }
  }
}
