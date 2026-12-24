import 'dart:async';
import '../../../../widgets/glass_sheet.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../theme/app_icons.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../theme/app_accessibility.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_haptics.dart';
import '../../../../theme/app_theme.dart';
import '../../../../theme/app_typography.dart';
import '../../../../widgets/primary_button.dart';
import '../../../../widgets/skeleton.dart';
import '../../data/combined_food_catalog_repository.dart';
import '../../data/food_catalog_repository.dart';
import '../../data/open_food_facts_client.dart';
import '../../domain/allergen_matching.dart';
import '../../domain/calculators/portion_calculator.dart';
import '../../domain/models/food_item.dart';
import '../../domain/models/food_log_entry.dart';
import '../../domain/open_food_facts_mapper.dart';
import '../barcode_scanner.dart';
import '../controllers/edge_fuel_controller.dart';
import '../controllers/food_search_controller.dart';
import '../controllers/nutrition_mode_controller.dart';
import '../recipe_copy.dart';

/// What the add-food sheet ended with.
sealed class AddFoodOutcome {
  const AddFoodOutcome();
}

/// A food went into the log; the caller offers Undo.
class FoodLogged extends AddFoodOutcome {
  final FoodLogEntry entry;
  const FoodLogged(this.entry);
}

/// The athlete chose to type the macros in themselves.
class ManualEntryRequested extends AddFoodOutcome {
  const ManualEntryRequested();
}

/// The one place food gets logged from: saved and recent foods one tap away,
/// the food catalog a search away, manual entry as the fallback.
///
/// Ordered by how often each path is the right one. Most meals repeat, so
/// the foods already logged come first; search is next; typing macros by
/// hand — the only option before this sheet — is last.
Future<AddFoodOutcome?> showAddFoodSheet(
  BuildContext context, {
  required String dayLabel,
}) {
  return showGlassSheet<AddFoodOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: .92,
      child: AddFoodSheet(dayLabel: dayLabel),
    ),
  );
}

class AddFoodSheet extends StatefulWidget {
  final String dayLabel;
  const AddFoodSheet({super.key, required this.dayLabel});

  @override
  State<AddFoodSheet> createState() => _AddFoodSheetState();
}

/// What the scan button left for the athlete to read.
enum _ScanNotice { notFound, offline, denied, unavailable }

class _AddFoodSheetState extends State<AddFoodSheet> {
  final _search = TextEditingController();
  FoodSearchController? _results;
  OnlineFoodSearch? _online;
  String _query = '';
  FoodItem? _selected;
  _ScanNotice? _notice;
  bool _lookingUp = false;

  /// A scan or its lookup is running: further taps are ignored.
  bool _scanning = false;

  /// Bumped when the athlete moves on, so a late lookup result is dropped.
  int _scanGeneration = 0;

  String get _languageCode => Localizations.localeOf(context).languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_results != null) return;
    final catalog = context.read<FoodCatalogRepository>();
    _online = catalog is OnlineFoodSearch ? catalog as OnlineFoodSearch : null;
    _results = FoodSearchController(
      bundled: catalog,
      online: _online,
      languageCode: _languageCode,
    );
  }

  @override
  void dispose() {
    _results?.dispose();
    _search.dispose();
    super.dispose();
  }

  /// The athlete typed or picked something else: whatever the scan was still
  /// looking up no longer matters.
  void _abandonScan() {
    _scanGeneration++;
    _scanning = false;
    _lookingUp = false;
  }

  void _onQuery(String value) {
    setState(() {
      if (value.trim() != _query) _abandonScan();
      _query = value.trim();
      _notice = null;
    });
    _results?.setQuery(value);
  }

  void _pick(FoodItem food) {
    AppHaptics.tap();
    FocusScope.of(context).unfocus();
    if (food.id.startsWith(OpenFoodFactsMapper.idPrefix)) {
      // Keep it on the phone so it works offline next time.
      unawaited(_online?.remember(food));
    }
    setState(() {
      _abandonScan();
      _selected = food;
    });
  }

  /// Opens the camera (the permission is asked here, on the athlete's tap),
  /// then looks the barcode up like any other food.
  Future<void> _scan() async {
    if (_scanning) return;
    _scanning = true;
    final generation = _scanGeneration;
    AppHaptics.tap();
    FocusScope.of(context).unfocus();
    try {
      final outcome = await context.read<BarcodeScanner>().scan(context);
      if (!mounted || generation != _scanGeneration) return;
      switch (outcome) {
        case ScanFound(:final code):
          await _lookUp(code, generation);
        case ScanCancelled():
          break;
        case ScanPermissionDenied():
          setState(() => _notice = _ScanNotice.denied);
        case ScanUnavailable():
          setState(() => _notice = _ScanNotice.unavailable);
      }
    } finally {
      // An abandoned scan already released the guard, possibly to a newer one.
      if (generation == _scanGeneration) _scanning = false;
    }
  }

  Future<void> _lookUp(String code, int generation) async {
    final online = _online;
    if (online == null) {
      setState(() => _notice = _ScanNotice.offline);
      return;
    }
    setState(() {
      _notice = null;
      _lookingUp = true;
    });
    FoodItem? food;
    _ScanNotice? notice;
    try {
      food = await online.lookupBarcode(code, languageCode: _languageCode);
      if (food == null) notice = _ScanNotice.notFound;
    } catch (_) {
      notice = _ScanNotice.offline;
    }
    if (!mounted || generation != _scanGeneration) return;
    if (food != null) {
      AppHaptics.selection();
      setState(() {
        _lookingUp = false;
        _selected = food;
      });
    } else {
      AppHaptics.warning();
      setState(() {
        _lookingUp = false;
        _notice = notice;
      });
    }
  }

  // The entry shows on the day at once; storage confirms in the background.
  // Waiting for that confirmation froze the sheet while offline (audit A-4).
  void _logAgain(FoodLogEntry template) {
    final edgeFuel = context.read<EdgeFuelController>();
    final entry = edgeFuel.entryForLogAgain(template);
    unawaited(edgeFuel.addEntry(entry));
    Navigator.of(context).pop(FoodLogged(entry));
  }

  void _logPortion(FoodLogEntry entry) {
    unawaited(context.read<EdgeFuelController>().addEntry(entry));
    Navigator.of(context).pop(FoodLogged(entry));
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    if (selected != null) {
      return _PortionStep(
        food: selected,
        dayLabel: widget.dayLabel,
        onBack: () => setState(() => _selected = null),
        onAdd: _logPortion,
      );
    }

    final l = L.of(context);
    final edgeFuel = context.watch<EdgeFuelController>();
    // With numbers hidden the sheet shows names only and offers no way to type
    // nutrient numbers in.
    final numbers = context.watch<NutritionModeController>().numbersVisible;
    final results = _results!;
    // The scan messages scroll with the list, so a big notice at 200% text
    // never squeezes the list or the search box off a small screen.
    final leading = <Widget>[
      if (_lookingUp)
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Insets.xl, Insets.none, Insets.xl, Insets.md),
          child: Skeleton(
            child: Text(
              l.addFoodScanLooking,
              style: AppType.callout(
                  color: AppAccessibility.textSecondary(context)),
            ),
          ),
        ),
      if (_notice != null)
        _ScanNoticeCard(
          notice: _notice!,
          onDismiss: () => setState(() => _notice = null),
        ),
    ];
    // Manual entry sits pinned at the bottom, except at large text where it
    // would take the whole sheet: then it is the last row of the list.
    final manualRow = numbers
        ? _SheetRow(
            icon: AppIcons.notePencil,
            title: l.addFoodManual,
            subtitle: l.addFoodManualSubtitle,
            onTap: () =>
                Navigator.of(context).pop(const ManualEntryRequested()),
          )
        : null;
    final largeText = AppAccessibility.isLargeText(context);
    final pinnedFooter = largeText ? null : manualRow;
    final scrollingFooter = <Widget>[
      if (largeText && manualRow != null) ...[
        const Divider(height: 1),
        manualRow,
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Insets.xl, Insets.none, Insets.xl, Insets.none),
          child: Text(l.addFoodTitle(widget.dayLabel), style: AppType.title1()),
        ),
        const SizedBox(height: Insets.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.xl),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  autofocus: edgeFuel.recentFoods.isEmpty &&
                      edgeFuel.savedFoods.isEmpty,
                  onChanged: _onQuery,
                  textInputAction: TextInputAction.search,
                  style: AppType.body(),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    hintText: l.nutritionSearchFoods,
                    hintStyle: AppType.body(
                        color: AppAccessibility.textMuted(context)),
                    prefixIcon: Icon(AppIcons.magnifyingGlass,
                        color: AppAccessibility.textMuted(context)),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(AppIcons.x),
                            onPressed: () {
                              _search.clear();
                              _onQuery('');
                            },
                          ),
                    filled: true,
                    fillColor: AppColors.backgroundRaised,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.button),
                      borderSide:
                          BorderSide(color: AppAccessibility.border(context)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.button),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Insets.sm),
              _ScanButton(label: l.addFoodScan, onTap: _scan),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        Expanded(
          child: _query.isEmpty
              ? _Remembered(
                  saved: edgeFuel.savedFoods,
                  recent: edgeFuel.recentFoods,
                  onLog: _logAgain,
                  leading: leading,
                  trailing: scrollingFooter,
                )
              : _SearchResults(
                  controller: results,
                  onPick: _pick,
                  leading: leading,
                  trailing: scrollingFooter,
                ),
        ),
        if (numbers && pinnedFooter != null) ...[
          const Divider(height: 1),
          SafeArea(top: false, child: pinnedFooter),
        ],
      ],
    );
  }
}

class _ScanButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _ScanButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          key: const ValueKey('food-scan'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.button),
          child: Container(
            width: AppAccessibility.minTouchTarget,
            height: AppAccessibility.minTouchTarget,
            decoration: BoxDecoration(
              color: AppColors.backgroundRaised,
              borderRadius: BorderRadius.circular(Radii.button),
              border: Border.all(color: AppAccessibility.border(context)),
            ),
            child: const Icon(AppIcons.camera, color: AppColors.accentText),
          ),
        ),
      ),
    );
  }
}

class _ScanNoticeCard extends StatelessWidget {
  final _ScanNotice notice;
  final VoidCallback onDismiss;
  const _ScanNoticeCard({required this.notice, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // With numbers hidden there is no manual entry to point at.
    final numbers = context.watch<NutritionModeController>().numbersVisible;
    final (String? title, String body) = switch (notice) {
      _ScanNotice.notFound => (
          l.addFoodScanNotFoundTitle,
          numbers
              ? l.addFoodScanNotFoundHint
              : l.addFoodScanNotFoundHintNoNumbers
        ),
      _ScanNotice.offline => (null, l.addFoodScanOffline),
      _ScanNotice.denied => (l.addFoodScanDeniedTitle, l.addFoodScanDeniedHint),
      _ScanNotice.unavailable => (null, l.addFoodScanUnavailable),
    };
    // Only iOS can open the app's own settings page from a link.
    final canOpenSettings = notice == _ScanNotice.denied &&
        defaultTargetPlatform == TargetPlatform.iOS;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Insets.xl, Insets.none, Insets.xl, Insets.md),
      child: Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Insets.lg),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: AppAccessibility.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(title, style: AppType.headline()),
                const SizedBox(height: Insets.xs),
              ],
              Text(
                body,
                style: AppType.callout(
                    color: AppAccessibility.textSecondary(context)),
              ),
              const SizedBox(height: Insets.sm),
              Wrap(
                spacing: Insets.sm,
                children: [
                  if (canOpenSettings)
                    _TextAction(
                      label: l.addFoodScanOpenSettings,
                      onTap: () async {
                        try {
                          await launchUrl(Uri.parse('app-settings:'));
                        } catch (_) {
                          // The settings app could not be opened; the text
                          // above already says where to go.
                        }
                      },
                    ),
                  _TextAction(label: l.addFoodScanDismiss, onTap: onDismiss),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TextAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(
            AppAccessibility.minTouchTarget, AppAccessibility.minTouchTarget),
        foregroundColor: AppColors.accentText,
      ),
      child: Text(label, style: AppType.callout(weight: FontWeight.w600)),
    );
  }
}

class _Remembered extends StatelessWidget {
  final List<FoodLogEntry> saved;
  final List<FoodLogEntry> recent;
  final ValueChanged<FoodLogEntry> onLog;
  final List<Widget> leading;
  final List<Widget> trailing;

  const _Remembered({
    required this.saved,
    required this.recent,
    required this.onLog,
    this.leading = const [],
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (saved.isEmpty && recent.isEmpty) {
      return ListView(
        children: [
          ...leading,
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Insets.xl, Insets.sm, Insets.xl, Insets.lg),
            child: Text(
              L.of(context).addFoodEmptyHint,
              style: AppType.callout(
                  color: AppAccessibility.textSecondary(context)),
            ),
          ),
          ...trailing,
        ],
      );
    }
    // Saved foods are the athlete's own shortlist; anything saved is left
    // out of Recent so nothing appears twice.
    final savedKeys = {for (final s in saved) s.name.trim().toLowerCase()};
    final recentOnly = recent
        .where((r) => !savedKeys.contains(r.name.trim().toLowerCase()))
        .toList();
    return ListView(
      children: [
        ...leading,
        if (saved.isNotEmpty) ...[
          _SectionLabel(L.of(context).addFoodSaved),
          for (final food in saved) _RememberedRow(food: food, onLog: onLog),
        ],
        if (recentOnly.isNotEmpty) ...[
          _SectionLabel(L.of(context).addFoodRecent),
          for (final food in recentOnly)
            _RememberedRow(food: food, onLog: onLog),
        ],
        ...trailing,
      ],
    );
  }
}

class _RememberedRow extends StatelessWidget {
  final FoodLogEntry food;
  final ValueChanged<FoodLogEntry> onLog;
  const _RememberedRow({required this.food, required this.onLog});

  @override
  Widget build(BuildContext context) {
    final numbers = context.watch<NutritionModeController>().numbersVisible;
    return _SheetRow(
      icon: AppIcons.plusCircle,
      title: food.name,
      subtitle: numbers
          ? '${food.calories} kcal · ${food.proteinGrams}g protein'
              '${food.notes.isEmpty ? '' : ' · ${food.notes}'}'
          : '',
      semanticHint: 'Logs it again',
      onTap: () => onLog(food),
    );
  }
}

class _SearchResults extends StatelessWidget {
  final FoodSearchController controller;
  final ValueChanged<FoodItem> onPick;
  final List<Widget> leading;
  final List<Widget> trailing;
  const _SearchResults({
    required this.controller,
    required this.onPick,
    this.leading = const [],
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.bundledDone &&
            controller.status == OnlineSearchStatus.idle) {
          return const SizedBox.shrink();
        }
        final l = L.of(context);
        final numbers = context.watch<NutritionModeController>().numbersVisible;
        final bundled = controller.bundledResults;
        final online = controller.onlineResults;
        final status = controller.status;
        final searching = status == OnlineSearchStatus.waiting ||
            status == OnlineSearchStatus.loading;
        final failed = status == OnlineSearchStatus.failed;
        final nothing = controller.bundledDone &&
            bundled.isEmpty &&
            online.isEmpty &&
            !searching;

        Widget row(FoodItem food) => _SheetRow(
              key: ValueKey('food-result-${food.id}'),
              icon: AppIcons.caretRight,
              title: food.name,
              detail: food.brand,
              subtitle: numbers
                  ? l.addFoodPerHundred(
                      food.kcalPer100g.round(),
                      food.proteinPer100g.toStringAsFixed(0),
                    )
                  : '',
              onTap: () => onPick(food),
            );

        return ListView(
          children: [
            ...leading,
            if (nothing)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Insets.xl, Insets.lg, Insets.xl, Insets.none),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.addFoodNotFound, style: AppType.headline()),
                    const SizedBox(height: Insets.xs),
                    Text(
                      numbers
                          ? l.addFoodNotFoundHint
                          : l.addFoodNotFoundHintNoNumbers,
                      style: AppType.callout(
                          color: AppAccessibility.textSecondary(context)),
                    ),
                  ],
                ),
              ),
            for (final food in bundled) row(food),
            if (online.isNotEmpty) ...[
              _SectionLabel(l.addFoodPackaged),
              for (final food in online) row(food),
              const _OffAttribution(),
            ],
            if (searching) ...[
              if (online.isEmpty) _SectionLabel(l.addFoodPackaged),
              _OnlineSkeleton(label: l.addFoodOnlineLoading),
            ],
            if (failed)
              _OnlineError(
                message: l.addFoodOnlineError,
                retryLabel: l.addFoodOnlineRetry,
                onRetry: controller.retry,
              ),
            ...trailing,
          ],
        );
      },
    );
  }
}

/// Three row-shaped blocks while the food database answers. The bundled
/// results above stay usable the whole time.
class _OnlineSkeleton extends StatelessWidget {
  final String label;
  const _OnlineSkeleton({required this.label});

  @override
  Widget build(BuildContext context) {
    Widget block(double widthFactor) => FractionallySizedBox(
          widthFactor: widthFactor,
          alignment: Alignment.centerLeft,
          child: Container(
            height: Insets.lg,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(Radii.tile),
            ),
          ),
        );
    return Semantics(
      label: label,
      liveRegion: true,
      excludeSemantics: true,
      child: Skeleton(
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Insets.xl, vertical: Insets.md),
          child: Column(
            children: [
              for (final w in const [.7, .55, .62]) ...[
                block(w),
                const SizedBox(height: Insets.lg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OnlineError extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  const _OnlineError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Insets.xl, vertical: Insets.sm),
      child: Semantics(
        liveRegion: true,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Insets.sm,
          children: [
            Text(
              message,
              style: AppType.subhead(
                  color: AppAccessibility.textSecondary(context)),
            ),
            _TextAction(label: retryLabel, onTap: onRetry),
          ],
        ),
      ),
    );
  }
}

/// ODbL: where the data comes from, with a link, under every Open Food Facts
/// result and on every Open Food Facts item. Product photos are not shown
/// (they carry a different licence).
class _OffAttribution extends StatelessWidget {
  /// Side padding: the list gutter under results, none inside the amount step
  /// (its column is already inset).
  final double inset;
  const _OffAttribution({this.inset = Insets.xl});

  Future<void> _open() async {
    AppHaptics.tap();
    try {
      await launchUrl(openFoodFactsHomepage,
          mode: LaunchMode.externalApplication);
    } catch (_) {
      // No browser: the credit stays visible.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Semantics(
      button: true,
      link: true,
      onTap: _open,
      label: l.addFoodOffAttribution,
      hint: l.addFoodOffAttributionHint,
      excludeSemantics: true,
      child: InkWell(
        onTap: _open,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Padding(
            padding:
                EdgeInsets.symmetric(horizontal: inset, vertical: Insets.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.addFoodOffAttribution,
                    style: AppType.subhead(color: AppColors.accentText),
                  ),
                ),
                const SizedBox(width: Insets.sm),
                const Icon(AppIcons.arrowSquareOut,
                    size: IconSizes.inline, color: AppColors.accentText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Choosing how much. Household units first when the food has them ("1
/// slice" beats "35 g" for bread), then common gram amounts, then any number.
class _PortionStep extends StatefulWidget {
  final FoodItem food;
  final String dayLabel;
  final VoidCallback onBack;
  final ValueChanged<FoodLogEntry> onAdd;

  const _PortionStep({
    required this.food,
    required this.dayLabel,
    required this.onBack,
    required this.onAdd,
  });

  @override
  State<_PortionStep> createState() => _PortionStepState();
}

class _PortionStepState extends State<_PortionStep> {
  static const _gramPresets = [50.0, 100.0, 150.0, 200.0];

  late final TextEditingController _grams = TextEditingController();
  List<HouseholdUnit> _units = const [];

  /// The pack's own serving (Open Food Facts items), among [_units].
  HouseholdUnit? _serving;
  HouseholdUnit? _unit;
  double _unitCount = 1;
  bool _ready = false;

  bool get _fromOpenFoodFacts =>
      widget.food.id.startsWith(OpenFoodFactsMapper.idPrefix);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    // The serving label is words in the app's language, so it is built here
    // rather than stored on the food.
    final servingGrams = widget.food.servingGrams;
    if (servingGrams != null && servingGrams > 0) {
      _serving = HouseholdUnit(
        label: L.of(context).addFoodServingAmount(1, servingGrams.round()),
        grams: servingGrams,
      );
    }
    _units = [
      if (_serving != null) _serving!,
      ...widget.food.householdUnits.where((u) => u.isValid),
    ];
    _unit = _units.isEmpty ? null : _units.first;
    _grams.text = (_unit?.grams ?? 100).round().toString();
  }

  /// "1 serving (30 g)" for the pack's serving, the unit label otherwise.
  String _unitLabel(L l, HouseholdUnit unit, double count) {
    if (unit == _serving) {
      return l.addFoodServingAmount(
          count.toInt(), (unit.grams * count).round());
    }
    return count == 1 ? unit.label : '${unit.label} ×${count.toInt()}';
  }

  String _portionNote(L l, double grams) {
    final unit = _unit;
    final portion = unit == _serving && unit != null
        ? _unitLabel(l, unit, _unitCount)
        : PortionCalculator.label(
            grams,
            unitLabel: unit?.label,
            units: unit == null ? null : _unitCount,
          );
    final brand = widget.food.brand;
    return brand == null ? portion : '$brand · $portion';
  }

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  double get _typedGrams => double.tryParse(_grams.text.trim()) ?? 0;

  /// The amount actually calculated and logged. Anything typed above the
  /// limit is flagged in the field and blocks Add, so the number on screen is
  /// always the number that lands in the log.
  double get _currentGrams => _typedGrams.clamp(0, PortionCalculator.maxGrams);

  bool get _overMax => _typedGrams > PortionCalculator.maxGrams;

  void _setGrams(double grams, {HouseholdUnit? unit, double count = 1}) {
    AppHaptics.selection();
    setState(() {
      _unit = unit;
      _unitCount = count;
      _grams.text = grams.round().toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final food = widget.food;
    final grams = _currentGrams;
    final nutrients = PortionCalculator.forGrams(food, grams);
    final secondary = AppAccessibility.textSecondary(context);
    final userAllergens = AllergenMatcher.match(
      context.read<EdgeFuelController>().draft?.allergens ?? const [],
    ).matched;
    final conflicts = food.allergens.intersection(userAllergens);
    final units = _units;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                Insets.lg, Insets.none, Insets.xl, Insets.lg),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to search',
                    icon: const Icon(AppIcons.arrowLeft),
                    onPressed: widget.onBack,
                  ),
                  const SizedBox(width: Insets.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(food.name, style: AppType.title2()),
                        if (food.brand != null)
                          Text(
                            food.brand!,
                            style: AppType.subhead(color: secondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: Insets.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (conflicts.isNotEmpty) ...[
                      const SizedBox(height: Insets.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(AppIcons.warning,
                              size: IconSizes.inline, color: AppColors.warning),
                          const SizedBox(width: Insets.sm),
                          Expanded(
                            child: Text(
                              l.addFoodAllergenWarning(
                                  RecipeCopy.allergenList(conflicts)),
                              style: AppType.subhead(
                                weight: FontWeight.w700,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: Insets.lg),
                    Text(
                      l.addFoodHowMuch,
                      style: AppType.micro(
                        weight: FontWeight.w800,
                        color: AppAccessibility.textMuted(context),
                        spacing: .8,
                      ),
                    ),
                    const SizedBox(height: Insets.sm),
                    Wrap(
                      spacing: Insets.sm,
                      runSpacing: Insets.sm,
                      children: [
                        for (final unit in units)
                          for (final count in const [1.0, 2.0])
                            _AmountChip(
                              label: _unitLabel(l, unit, count),
                              selected: _unit == unit && _unitCount == count,
                              onTap: () => _setGrams(unit.grams * count,
                                  unit: unit, count: count),
                            ),
                        for (final g in _gramPresets)
                          _AmountChip(
                            label: '${g.toInt()} g',
                            selected: _unit == null && grams == g,
                            onTap: () => _setGrams(g),
                          ),
                      ],
                    ),
                    const SizedBox(height: Insets.md),
                    TextField(
                      controller: _grams,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      onChanged: (_) => setState(() => _unit = null),
                      style: AppType.body(),
                      cursorColor: AppColors.primary,
                      decoration: InputDecoration(
                        labelText: l.addFoodGrams,
                        suffixText: 'g',
                        errorText: _overMax
                            ? 'Up to ${PortionCalculator.maxGrams.toInt()} g per entry.'
                            : null,
                        labelStyle: AppType.callout(color: secondary),
                        focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                    if (context
                        .watch<NutritionModeController>()
                        .numbersVisible) ...[
                      const SizedBox(height: Insets.xl),
                      _NutrientSummary(nutrients: nutrients),
                    ],
                    if (_fromOpenFoodFacts) ...[
                      const SizedBox(height: Insets.md),
                      Text(
                        l.addFoodOffCaution,
                        style: AppType.subhead(color: secondary),
                      ),
                      const _OffAttribution(inset: Insets.none),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Insets.xl, Insets.sm, Insets.xl, Insets.lg),
            child: PrimaryButton(
              l.addFoodAddTo(widget.dayLabel == l.commonToday
                  ? widget.dayLabel.toLowerCase()
                  : widget.dayLabel),
              icon: AppIcons.plus,
              expand: true,
              onPressed: grams <= 0 || _overMax
                  ? null
                  : () => widget.onAdd(
                        FoodLogEntry(
                          id: 'food-${DateTime.now().microsecondsSinceEpoch}',
                          name: food.name,
                          notes: _portionNote(l, grams),
                          calories: nutrients.calories,
                          proteinGrams: nutrients.proteinGrams,
                          carbGrams: nutrients.carbGrams,
                          fatGrams: nutrients.fatGrams,
                          source: _fromOpenFoodFacts
                              ? FoodLogSource.openFoodFacts
                              : FoodLogSource.catalog,
                          loggedAt: DateTime.now(),
                        ),
                      ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NutrientSummary extends StatelessWidget {
  final PortionNutrients nutrients;
  const _NutrientSummary({required this.nutrients});

  @override
  Widget build(BuildContext context) {
    Widget macro(String label, int grams, Color color) => Expanded(
          child: Column(
            children: [
              Text('${grams}g', style: AppType.title2(color: color)),
              Text(
                label,
                style: AppType.micro(
                  weight: FontWeight.w700,
                  color: AppAccessibility.textMuted(context),
                ),
              ),
            ],
          ),
        );

    return Semantics(
      liveRegion: true,
      label: '${nutrients.calories} calories, '
          '${nutrients.proteinGrams} grams protein, '
          '${nutrients.carbGrams} grams carbs, '
          '${nutrients.fatGrams} grams fat',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(Insets.lg),
        decoration: BoxDecoration(
          color: AppColors.backgroundRaised,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: AppAccessibility.border(context)),
        ),
        child: Column(
          children: [
            Text('${nutrients.calories} kcal', style: AppType.largeTitle()),
            const SizedBox(height: Insets.md),
            Row(
              children: [
                macro('Protein', nutrients.proteinGrams, AppColors.protein),
                macro('Carbs', nutrients.carbGrams, AppColors.carbs),
                macro('Fat', nutrients.fatGrams, AppColors.fats),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AmountChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: AppType.callout(
        weight: FontWeight.w600,
        color: selected ? AppColors.textPrimary : AppColors.textSecondary,
      ),
      selectedColor: AppColors.primarySoft,
      backgroundColor: AppColors.backgroundRaised,
      side: BorderSide(
        color: selected ? AppColors.primary : AppAccessibility.border(context),
      ),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(Insets.xl, Insets.md, Insets.xl, Insets.xs),
      child: Text(
        text,
        style: AppType.micro(
          weight: FontWeight.w800,
          color: AppAccessibility.textMuted(context),
          spacing: .8,
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  final IconData icon;
  final String title;

  /// A line between the title and the subtitle: the brand of a packaged food.
  final String? detail;
  final String subtitle;
  final String? semanticHint;
  final VoidCallback onTap;

  const _SheetRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.detail,
    this.semanticHint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [
        title,
        if (detail != null) detail!,
        if (subtitle.isNotEmpty) subtitle
      ].join(', '),
      hint: semanticHint,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Insets.xl, vertical: Insets.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppType.headline()),
                      if (detail != null) ...[
                        const SizedBox(height: Insets.xxs),
                        Text(
                          detail!,
                          style: AppType.subhead(
                              color: AppAccessibility.textSecondary(context)),
                        ),
                      ],
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: Insets.xxs),
                        Text(
                          subtitle,
                          style: AppType.subhead(
                              color: AppAccessibility.textSecondary(context)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Insets.md),
                Icon(icon, color: AppColors.accentText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
