import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../theme/app_accessibility.dart';
import '../../../../theme/app_icons.dart';
import '../../../../theme/app_theme.dart';
import '../../../../theme/app_typography.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/glass_sheet.dart';
import '../../../../widgets/primary_button.dart';
import '../../domain/models/food_log_entry.dart';

/// A calorie figure above this is a typo, not a meal.
const int maxManualCalories = 10000;

/// Same for any single macro, in grams.
const int maxManualMacroGrams = 1000;

/// The note a manual entry carries when it has none of its own. The form has
/// no notes field; an edited entry keeps whatever note it already had.
const String manualFoodDefaultNote = 'Custom meal';

/// Opens manual food entry on a glass sheet. Resolves to the entry to save, or
/// null when the athlete dismisses it.
Future<FoodLogEntry?> showManualFoodSheet(
  BuildContext context, {
  FoodLogEntry? existing,
}) {
  return showGlassSheet<FoodLogEntry>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ManualFoodSheet(existing: existing),
  );
}

/// Name and calories up front; protein, carbs and fat sit behind one link, so
/// the form is two fields until the athlete asks for more (five at most). Save
/// is pinned under the fields. Owns its controllers so they are disposed with
/// the sheet, after its exit animation, never while it is still on screen.
class ManualFoodSheet extends StatefulWidget {
  final FoodLogEntry? existing;
  const ManualFoodSheet({super.key, this.existing});

  @override
  State<ManualFoodSheet> createState() => _ManualFoodSheetState();
}

class _ManualFoodSheetState extends State<ManualFoodSheet> {
  late final TextEditingController _name;
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fats;

  late bool _showMacros;

  bool _nameError = false;
  bool _caloriesError = false;
  bool _proteinError = false;
  bool _carbsError = false;
  bool _fatsError = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _calories = TextEditingController(text: e?.calories.toString() ?? '');
    _protein = TextEditingController(text: e?.proteinGrams.toString() ?? '');
    _carbs = TextEditingController(text: e?.carbGrams.toString() ?? '');
    _fats = TextEditingController(text: e?.fatGrams.toString() ?? '');
    // An entry that already has macros shows them; a new one starts short.
    _showMacros = e != null &&
        (e.proteinGrams != 0 || e.carbGrams != 0 || e.fatGrams != 0);
  }

  @override
  void dispose() {
    _name.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fats.dispose();
    super.dispose();
  }

  /// Empty is allowed for macros (counted as 0); anything typed must be a
  /// whole number in range. Digits-only fields already rule out signs.
  bool _macroInvalid(String text) {
    final t = text.trim();
    if (t.isEmpty) return false;
    final v = int.tryParse(t);
    return v == null || v > maxManualMacroGrams;
  }

  void _save() {
    final calories = int.tryParse(_calories.text.trim());
    setState(() {
      _nameError = _name.text.trim().isEmpty;
      _caloriesError = calories == null || calories > maxManualCalories;
      _proteinError = _macroInvalid(_protein.text);
      _carbsError = _macroInvalid(_carbs.text);
      _fatsError = _macroInvalid(_fats.text);
    });
    if (_nameError ||
        _caloriesError ||
        _proteinError ||
        _carbsError ||
        _fatsError) {
      // A bad macro must not hide behind the link.
      if (_proteinError || _carbsError || _fatsError) _showMacros = true;
      return;
    }
    final existing = widget.existing;
    Navigator.pop(
      context,
      FoodLogEntry(
        id: existing?.id ?? 'food-${DateTime.now().microsecondsSinceEpoch}',
        name: _name.text.trim(),
        // There is no notes field; an edit keeps the note it had.
        notes: existing?.notes ?? manualFoodDefaultNote,
        calories: calories!,
        proteinGrams: int.tryParse(_protein.text.trim()) ?? 0,
        carbGrams: int.tryParse(_carbs.text.trim()) ?? 0,
        fatGrams: int.tryParse(_fats.text.trim()) ?? 0,
        consumed: existing?.consumed ?? true,
        saved: existing?.saved ?? false,
        source: existing?.source ?? FoodLogSource.manual,
        loggedAt: existing?.loggedAt ?? DateTime.now(),
      ),
    );
  }

  List<TextInputFormatter> get _digits => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ];

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final macroError = l.manualFoodMacroError(maxManualMacroGrams);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          key: const ValueKey('manual-food-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    Insets.xl, Insets.md, Insets.xl, Insets.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.existing == null
                          ? l.manualFoodAddTitle
                          : l.manualFoodEditTitle,
                      style: AppType.title1(),
                    ),
                    const SizedBox(height: Insets.lg),
                    AppTextField(
                      controller: _name,
                      label: l.manualFoodNameLabel,
                      icon: AppIcons.forkKnife,
                      textCapitalization: TextCapitalization.sentences,
                      errorText: _nameError ? l.manualFoodNameError : null,
                      onChanged: (_) {
                        if (_nameError) setState(() => _nameError = false);
                      },
                    ),
                    const SizedBox(height: Insets.md),
                    AppTextField(
                      controller: _calories,
                      label: l.manualFoodCaloriesLabel,
                      icon: AppIcons.fire,
                      keyboardType: TextInputType.number,
                      textInputAction: _showMacros
                          ? TextInputAction.next
                          : TextInputAction.done,
                      inputFormatters: _digits,
                      errorText: _caloriesError
                          ? l.manualFoodCaloriesError(maxManualCalories)
                          : null,
                      onChanged: (_) {
                        if (_caloriesError) {
                          setState(() => _caloriesError = false);
                        }
                      },
                      onSubmitted: (_) {
                        if (!_showMacros) _save();
                      },
                    ),
                    if (_showMacros) ...[
                      const SizedBox(height: Insets.md),
                      AppTextField(
                        controller: _protein,
                        label: l.nutritionProtein,
                        icon: AppIcons.barbell,
                        keyboardType: TextInputType.number,
                        inputFormatters: _digits,
                        errorText: _proteinError ? macroError : null,
                      ),
                      const SizedBox(height: Insets.md),
                      AppTextField(
                        controller: _carbs,
                        label: l.nutritionCarbs,
                        icon: AppIcons.bread,
                        keyboardType: TextInputType.number,
                        inputFormatters: _digits,
                        errorText: _carbsError ? macroError : null,
                      ),
                      const SizedBox(height: Insets.md),
                      AppTextField(
                        controller: _fats,
                        label: l.nutritionFats,
                        icon: AppIcons.drop,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: _digits,
                        errorText: _fatsError ? macroError : null,
                        onSubmitted: (_) => _save(),
                      ),
                    ] else
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const ValueKey('manual-food-add-macros'),
                          onPressed: () => setState(() => _showMacros = true),
                          style: TextButton.styleFrom(
                            foregroundColor:
                                AppAccessibility.textSecondary(context),
                            minimumSize:
                                const Size(0, AppAccessibility.minTouchTarget),
                          ),
                          icon: const Icon(AppIcons.plus, size: IconSizes.row),
                          label: Text(l.manualFoodAddMacros,
                              style: AppType.callout(
                                  color:
                                      AppAccessibility.textSecondary(context))),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Insets.xl, Insets.sm, Insets.xl, Insets.md),
              child: PrimaryButton(
                l.commonSave,
                key: const ValueKey('manual-food-save'),
                expand: true,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
