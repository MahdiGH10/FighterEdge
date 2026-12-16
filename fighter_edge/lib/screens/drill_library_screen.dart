import 'package:flutter/material.dart';
import '../widgets/glass_sheet.dart';
import 'package:provider/provider.dart';
import '../theme/app_icons.dart';

import '../billing/subscription.dart';
import '../l10n/gen/app_localizations.dart';
import '../controllers/auth_controller.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../training/drills/drill.dart';
import '../training/drills/drill_catalog.dart';
import '../training/drills/drill_progress_store.dart';
import '../training/drills/learning_path.dart';
import '../training/taxonomy/technique_taxonomy.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_text_field.dart';
import '../widgets/empty_state.dart';
import '../widgets/filter_chips.dart';
import '../widgets/primary_button.dart';
import '../widgets/learning_path_card.dart';
import '../widgets/stat_card.dart';
import 'paywall_screen.dart';

/// Coach-mapped technique paths and written drills, embedded in the Train tab.
///
/// Every drill is complete in text — key points, common mistakes, and how to
/// put reps on it — so the library is useful today without video. Progress
/// (studied → drilled → sharp) and bookmarks are the athlete's own log.
class DrillLibraryScreen extends StatefulWidget {
  const DrillLibraryScreen({super.key});

  @override
  State<DrillLibraryScreen> createState() => _DrillLibraryScreenState();
}

class _DrillLibraryScreenState extends State<DrillLibraryScreen> {
  late final DrillProgressStore _store;
  String? _selectedSystemId;
  String? _selectedCategoryId;
  bool _savedOnly = false;
  bool _choosingPath = false;
  bool _browsing = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _store = DrillProgressStore(
      userId: context.read<AuthController>().user?.id,
    )..load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  List<String> _options(L l) => [
        l.drillsFilterAll,
        ...TechniqueTaxonomy.systems.map((system) => system.title),
        l.drillsFilterSaved,
      ];

  int get _selectedOptionIndex {
    if (_savedOnly) return TechniqueTaxonomy.systems.length + 1;
    if (_selectedSystemId == null) return 0;
    final systemIndex =
        TechniqueTaxonomy.systems.indexWhere((s) => s.id == _selectedSystemId);
    return systemIndex < 0 ? 0 : systemIndex + 1;
  }

  TechniqueSystem? get _selectedSystem => _selectedSystemId == null
      ? null
      : TechniqueTaxonomy.systemById(_selectedSystemId!);

  TechniqueCategory? get _selectedCategory => _selectedCategoryId == null
      ? null
      : TechniqueTaxonomy.categoryById(_selectedCategoryId!);

  List<Drill> get _visible {
    final query = _query.trim().toLowerCase();
    final source = _selectedCategoryId != null
        ? DrillCatalog.byTaxonomyCategory(_selectedCategoryId)
        : DrillCatalog.byTaxonomySystem(_selectedSystemId);
    return source.where((drill) {
      if (_savedOnly && !_store.isBookmarked(drill.id)) {
        return false;
      }
      if (query.isEmpty) return true;
      return drill.title.toLowerCase().contains(query) ||
          drill.sport.toLowerCase().contains(query) ||
          drill.summary.toLowerCase().contains(query);
    }).toList();
  }

  void _selectPrimaryFilter(int index) {
    setState(() {
      if (index == 0) {
        _selectedSystemId = null;
        _selectedCategoryId = null;
        _savedOnly = false;
        return;
      }
      if (index == TechniqueTaxonomy.systems.length + 1) {
        _selectedSystemId = null;
        _selectedCategoryId = null;
        _savedOnly = true;
        return;
      }
      _selectedSystemId = TechniqueTaxonomy.systems[index - 1].id;
      _selectedCategoryId = null;
      _savedOnly = false;
    });
  }

  void _selectSystem(String systemId) {
    setState(() {
      _selectedSystemId = systemId;
      _selectedCategoryId = null;
      _savedOnly = false;
    });
  }

  void _selectCategory(TechniqueCategory category) {
    setState(() {
      final isSelected = _selectedCategoryId == category.id;
      _selectedSystemId = category.systemId;
      _selectedCategoryId = isSelected ? null : category.id;
      _savedOnly = false;
    });
  }

  void _openPaywall() => AppNavigation.push(
        context,
        AppRoutes.paywall,
        extra: const PaywallRouteArgs(
          highlight: Feature.fullTechniqueLibrary,
          trigger: PaywallTrigger.techniqueLibrary,
        ),
        fallbackBuilder: (_) => const PaywallScreen(
          highlight: Feature.fullTechniqueLibrary,
          trigger: PaywallTrigger.techniqueLibrary,
        ),
      );

  /// What the collapsed "Browse by path" row says is active, so a hidden
  /// filter never looks like a missing drill.
  String? _activeFilterLabel(L l) {
    if (_savedOnly) return l.drillsFilterSaved;
    if (_selectedSystem case final system?) return system.title;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final isPro =
        context.watch<AuthController>().allows(Feature.fullTechniqueLibrary);
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        // A free account sees what it can open first, rather than hunting
        // for the starters between locks.
        final visible = isPro
            ? _visible
            : [
                ..._visible.where((d) => d.starter),
                ..._visible.where((d) => !d.starter),
              ];
        return ListView(
          padding:
              EdgeInsets.only(bottom: ScreenScaffold.tabBottomPadding(context)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Insets.lg, Insets.none, Insets.lg, Insets.lg),
              child: LearningPathCard(
                discipline: _choosingPath ? null : _store.discipline,
                progress: _store.progress,
                isPro: isPro,
                onChoose: (discipline) {
                  setState(() => _choosingPath = false);
                  _store.selectDiscipline(discipline);
                },
                onChange: () => setState(() => _choosingPath = true),
                onOpen: (next) =>
                    next.locked ? _openPaywall() : _showDrill(next.drill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
              child: _SearchField(onChanged: (v) => setState(() => _query = v)),
            ),
            _BrowseToggle(
              open: _browsing,
              activeFilter: _activeFilterLabel(l),
              onToggle: () => setState(() => _browsing = !_browsing),
            ),
            if (_browsing) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                child: _SectionLabel(l.drillsFilters),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                child: FilterChips(
                    options: _options(l),
                    selectedIndex: _selectedOptionIndex,
                    onSelected: _selectPrimaryFilter),
              ),
              const SizedBox(height: Insets.md),
              if (!_savedOnly) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                  child: _SectionLabel(l.drillsExplorePaths),
                ),
                _TechniquePathRail(
                  selectedSystem: _selectedSystem,
                  selectedCategoryId: _selectedCategoryId,
                  onSelectSystem: _selectSystem,
                  onSelectCategory: _selectCategory,
                ),
              ],
            ],
            const SizedBox(height: Insets.md),
            if (_selectedCategory case final category?) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                child: _SelectedPathSummary(
                    category: category,
                    onClear: () => setState(() => _selectedCategoryId = null)),
              ),
              const SizedBox(height: Insets.md),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
              child: Text(
                  l.learningCount(_store.sharpCount, DrillCatalog.all.length),
                  style: AppType.subhead(
                      weight: FontWeight.w600,
                      color: AppAccessibility.textSecondary(context))),
            ),
            const SizedBox(height: Insets.md),
            if (visible.isEmpty)
              Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: _savedOnly && _query.trim().isEmpty
                      ? EmptyState(
                          icon: AppIcons.bookmarkSimple,
                          title: l.drillsNoSavedTitle,
                          message: l.drillsNoSavedBody)
                      : _selectedCategory != null && _query.trim().isEmpty
                          ? _CurriculumOnlyState(category: _selectedCategory!)
                          : EmptyState(
                              icon: AppIcons.magnifyingGlass,
                              title: l.drillsNoMatchTitle,
                              message: l.drillsNoMatchBody)),
            for (final drill in visible)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
                  child: _DrillCard(
                    drill: drill,
                    locked: !isPro && !drill.starter,
                    progress: _store.progressOf(drill.id),
                    bookmarked: _store.isBookmarked(drill.id),
                    onBookmark: () {
                      AppHaptics.selection();
                      _store.toggleBookmark(drill.id);
                    },
                    onOpen: () => !isPro && !drill.starter
                        ? _showLocked(drill)
                        : _showDrill(drill),
                  )),
          ],
        );
      },
    );
  }

  Future<void> _showDrill(Drill drill) => _presentDrill(context, _store, drill);

  Future<void> _showLocked(Drill drill) {
    final l = L.of(context);
    return showGlassSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              Insets.xl, Insets.none, Insets.xl, Insets.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DrillMeta(drill: drill),
              const SizedBox(height: Insets.xs),
              Text(drill.title, style: AppType.largeTitle()),
              const SizedBox(height: Insets.sm),
              Text(
                drill.summary,
                style: AppType.body(
                    color: AppAccessibility.textSecondary(sheetContext)),
              ),
              const SizedBox(height: Insets.lg),
              Text(
                l.drillsLockedBody(DrillCatalog.all.length),
                style: AppType.callout(
                    color: AppAccessibility.textSecondary(sheetContext)),
              ),
              const SizedBox(height: Insets.lg),
              PrimaryButton(
                l.drillsUnlock,
                icon: AppIcons.lockSimpleOpen,
                expand: true,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openPaywall();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact two-step navigator for the coach-owned taxonomy. Systems are the
/// first level; selecting one replaces them with its paths. This keeps the
/// Train screen one-handed and avoids a 22-item filter row.
class _TechniquePathRail extends StatelessWidget {
  final TechniqueSystem? selectedSystem;
  final String? selectedCategoryId;
  final ValueChanged<String> onSelectSystem;
  final ValueChanged<TechniqueCategory> onSelectCategory;

  const _TechniquePathRail({
    required this.selectedSystem,
    required this.selectedCategoryId,
    required this.onSelectSystem,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    final categories = selectedSystem == null
        ? null
        : TechniqueTaxonomy.categoriesForSystem(selectedSystem!.id);
    // At large accessibility text sizes the cards grow vertically instead of
    // clipping their labels or shrinking the athlete's type back down.
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final railHeight = 126 + ((textScale - 1).clamp(0.0, 1.4).toDouble() * 112);

    return SizedBox(
      height: railHeight,
      child: ListView.separated(
        key: ValueKey('technique-paths-${selectedSystem?.id ?? 'systems'}'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
        itemCount: categories?.length ?? TechniqueTaxonomy.systems.length,
        separatorBuilder: (context, index) => const SizedBox(width: Insets.sm),
        itemBuilder: (context, index) {
          // Keep the list builder allocation-free apart from the visible
          // cards. The taxonomy itself is static, bundled data.
          return selectedSystem == null
              ? _TechniqueSystemCard(
                  system: TechniqueTaxonomy.systems[index],
                  onTap: () => onSelectSystem(
                    TechniqueTaxonomy.systems[index].id,
                  ),
                )
              : _TechniqueCategoryCard(
                  category: categories![index],
                  selected: categories[index].id == selectedCategoryId,
                  onTap: () => onSelectCategory(categories[index]),
                );
        },
      ),
    );
  }
}

class _TechniqueSystemCard extends StatelessWidget {
  final TechniqueSystem system;
  final VoidCallback onTap;

  const _TechniqueSystemCard({required this.system, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final categoryCount =
        TechniqueTaxonomy.categoriesForSystem(system.id).length;
    final secondary = AppAccessibility.textSecondary(context);
    final icon = system.id == TechniqueTaxonomy.strikingSystemId
        ? AppIcons.boxingGlove
        : AppIcons.handGrabbing;
    return SizedBox(
      width: LayoutTokens.featuredDrillCard,
      child: Semantics(
        button: true,
        label: '${system.title}, ${l.drillsPathCount(categoryCount)}',
        child: ExcludeSemantics(
          child: AppCard(
            key: ValueKey('training-system-${system.id}'),
            onTap: onTap,
            padding: const EdgeInsets.all(Insets.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: secondary, size: IconSizes.row),
                const SizedBox(height: Insets.sm),
                Text(system.title, style: AppType.headline()),
                const SizedBox(height: Insets.xxs),
                Expanded(
                  child: Text(
                    system.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.micro(color: secondary),
                  ),
                ),
                Text(
                  l.drillsPathCount(categoryCount),
                  style: AppType.micro(
                    weight: FontWeight.w700,
                    color: AppAccessibility.textMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TechniqueCategoryCard extends StatelessWidget {
  final TechniqueCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _TechniqueCategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final writtenDrillCount =
        DrillCatalog.byTaxonomyCategory(category.id).length;
    final availability = writtenDrillCount == 0
        ? l.drillsCurriculumMapped
        : l.drillsWrittenCount(writtenDrillCount);
    final secondary = AppAccessibility.textSecondary(context);
    return SizedBox(
      width: LayoutTokens.recentDrillCard,
      child: Semantics(
        button: true,
        selected: selected,
        label:
            '${category.title}, ${l.drillsTechniqueCount(category.techniques.length)}, $availability',
        child: ExcludeSemantics(
          child: AppCard(
            key: ValueKey('training-category-${category.id}'),
            onTap: onTap,
            accent: selected ? AppColors.textPrimary : null,
            color: selected ? AppColors.surfaceElevated : null,
            padding: const EdgeInsets.all(Insets.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.headline(),
                ),
                const SizedBox(height: Insets.xxs),
                Expanded(
                  child: Text(
                    category.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.micro(color: secondary),
                  ),
                ),
                Text(
                  availability,
                  style: AppType.micro(
                    weight: FontWeight.w700,
                    color: selected
                        ? AppAccessibility.textSecondary(context)
                        : AppAccessibility.textMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedPathSummary extends StatelessWidget {
  final TechniqueCategory category;
  final VoidCallback onClear;

  const _SelectedPathSummary({
    required this.category,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final system = TechniqueTaxonomy.systemById(category.systemId)!;
    final writtenDrillCount =
        DrillCatalog.byTaxonomyCategory(category.id).length;
    final secondary = AppAccessibility.textSecondary(context);
    return AppCard(
      key: const ValueKey('selected-technique-path'),
      padding: const EdgeInsets.all(Insets.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${system.title} / ${category.title}',
                  style: AppType.headline(),
                ),
              ),
              Semantics(
                button: true,
                label: l.drillsClearSemantics,
                child: TextButton(
                  onPressed: onClear,
                  style: TextButton.styleFrom(
                      minimumSize: const Size(AppAccessibility.minTouchTarget,
                          AppAccessibility.minTouchTarget),
                      foregroundColor: AppColors.textPrimary),
                  child: Text(l.drillsClear),
                ),
              ),
            ],
          ),
          Text(
            category.techniques.join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.subhead(color: secondary),
          ),
          const SizedBox(height: Insets.xs),
          Text(
            writtenDrillCount == 0
                ? l.drillsCurriculumNote
                : l.drillsWrittenInPath(writtenDrillCount),
            style: AppType.micro(
              weight: FontWeight.w700,
              color: AppAccessibility.textMuted(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurriculumOnlyState extends StatelessWidget {
  final TechniqueCategory category;

  const _CurriculumOnlyState({required this.category});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return KeyedSubtree(
      key: ValueKey('curriculum-only-${category.id}'),
      child: EmptyState(
        icon: AppIcons.bookOpen,
        title: l.drillsMappedTitle(category.title),
        message: l.drillsMappedBody,
      ),
    );
  }
}

IconData _disciplineIcon(DrillDiscipline d) => switch (d) {
      DrillDiscipline.striking => AppIcons.boxingGlove,
      DrillDiscipline.wrestling => AppIcons.handGrabbing,
      DrillDiscipline.bjj => AppIcons.handFist,
      DrillDiscipline.clinch => AppIcons.hand,
    };

class _SearchField extends StatefulWidget {
  final ValueChanged<String> onChanged;
  const _SearchField({required this.onChanged});

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: _controller,
      label: L.of(context).drillsSearch,
      icon: AppIcons.magnifyingGlass,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
    );
  }
}

/// One quiet row under the search field. It opens the filter chips and the
/// technique-path rail in place, so the screen leads with "Learn next".
class _BrowseToggle extends StatelessWidget {
  final bool open;
  final String? activeFilter;
  final VoidCallback onToggle;

  const _BrowseToggle({
    required this.open,
    required this.activeFilter,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    final filter = activeFilter;
    return Semantics(
      button: true,
      expanded: open,
      label: filter == null ? l.drillsBrowse : '${l.drillsBrowse}, $filter',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('drills-browse-toggle'),
        onTap: () {
          AppHaptics.selection();
          onToggle();
        },
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    filter == null
                        ? l.drillsBrowse
                        : '${l.drillsBrowse} · $filter',
                    style: AppType.subhead(
                        weight: FontWeight.w600, color: secondary),
                  ),
                ),
                Icon(open ? AppIcons.caretUp : AppIcons.caretDown,
                    color: secondary, size: IconSizes.row),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrillMeta extends StatelessWidget {
  final Drill drill;
  const _DrillMeta({required this.drill});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Text(
      '${drill.sport} · ${drill.level.label.toUpperCase()} · '
      '${(drill.needsPartner ? l.drillsPartner : l.drillsSolo).toUpperCase()}',
      style: AppType.micro(
        weight: FontWeight.w700,
        color: AppAccessibility.textSecondary(context),
        spacing: .8,
      ),
    );
  }
}

class _DrillCard extends StatelessWidget {
  final Drill drill;
  final bool locked;
  final DrillProgress progress;
  final bool bookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onOpen;

  const _DrillCard({
    required this.drill,
    required this.locked,
    required this.progress,
    required this.bookmarked,
    required this.onBookmark,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: Semantics(
        button: true,
        label: [
          drill.title,
          drill.summary,
          if (locked) l.drillsPro else progress.label,
        ].join(', '),
        child: AppCard(
          onTap: onOpen,
          padding: const EdgeInsets.fromLTRB(
              Insets.md, Insets.md, Insets.xs, Insets.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: IconSizes.badge,
                  height: IconSizes.badge,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(Radii.button),
                  ),
                  child: Icon(_disciplineIcon(drill.discipline),
                      color: secondary, size: IconSizes.inline),
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DrillMeta(drill: drill),
                      const SizedBox(height: Insets.xxs),
                      Row(
                        children: [
                          Flexible(
                            child: Text(drill.title, style: AppType.headline()),
                          ),
                          if (locked) ...[
                            const SizedBox(width: Insets.xs),
                            const Icon(AppIcons.lockSimple,
                                size: IconSizes.inline,
                                color: AppColors.premium),
                          ],
                        ],
                      ),
                      const SizedBox(height: Insets.xxs),
                      Text(
                        drill.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.subhead(color: secondary),
                      ),
                      if (!locked) ...[
                        const SizedBox(height: Insets.sm),
                        _ProgressPips(progress: progress),
                      ],
                    ],
                  ),
                ),
              ),
              _BookmarkButton(bookmarked: bookmarked, onTap: onBookmark),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  final bool bookmarked;
  final VoidCallback onTap;
  const _BookmarkButton({required this.bookmarked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: bookmarked,
      label: L.of(context).drillsSave,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: AppAccessibility.minTouchTarget / 2,
        child: SizedBox.square(
          dimension: AppAccessibility.minTouchTarget,
          child: Icon(
            bookmarked ? AppIconsFill.bookmarkSimple : AppIcons.bookmarkSimple,
            color: bookmarked
                ? AppColors.textPrimary
                : AppAccessibility.textMuted(context),
            size: IconSizes.row,
          ),
        ),
      ),
    );
  }
}

/// Three segments — studied, drilled, sharp — so progress reads at a glance
/// without a percentage that would claim more precision than a self-report
/// has.
class _ProgressPips extends StatelessWidget {
  final DrillProgress progress;
  const _ProgressPips({required this.progress});

  @override
  Widget build(BuildContext context) {
    final filled = progress.index;
    final label = Text(
      progress.label,
      style: AppType.micro(
        weight: FontWeight.w700,
        color: filled == 0
            ? AppAccessibility.textMuted(context)
            : AppColors.positive,
      ),
    );
    final pips = Row(
      children: [
        for (var i = 1; i <= 3; i++) ...[
          Expanded(
            child: Container(
              height: Insets.xs,
              decoration: BoxDecoration(
                color: i <= filled ? AppColors.positive : AppColors.track,
                borderRadius: BorderRadius.circular(Radii.chip),
              ),
            ),
          ),
          if (i < 3) const SizedBox(width: Insets.xs),
        ],
      ],
    );
    final largeText = MediaQuery.textScalerOf(context).scale(14) / 14 >= 1.4;
    return largeText
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [pips, const SizedBox(height: Insets.xs), label],
          )
        : Row(
            children: [
              Expanded(child: pips),
              const SizedBox(width: Insets.sm),
              label,
            ],
          );
  }
}

/// Opens the detail sheet of [drill] with its own progress store, for screens
/// outside the library (the session player). Progress marks work as they do
/// in the library.
Future<void> showDrillDetailSheet(BuildContext context, Drill drill) async {
  final store = DrillProgressStore(
    userId: context.read<AuthController>().user?.id,
  );
  await store.load();
  if (!context.mounted) {
    store.dispose();
    return;
  }
  try {
    await _presentDrill(context, store, drill);
  } finally {
    store.dispose();
  }
}

Future<void> _presentDrill(
  BuildContext context,
  DrillProgressStore store,
  Drill drill,
) {
  return showGlassSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => ConstrainedBox(
      // Tall, but never the whole screen: the glass stays a sheet.
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * .85),
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => _DrillDetail(
          drill: drill,
          progress: store.progressOf(drill.id),
          nextInPath: _nextInPath(store, drill),
          onProgress: (p) {
            if (p == DrillProgress.sharp) {
              AppHaptics.success();
            } else {
              AppHaptics.commit();
            }
            store.setProgress(drill.id, p);
          },
        ),
      ),
    ),
  );
}

Drill? _nextInPath(DrillProgressStore store, Drill drill) {
  final discipline = store.discipline;
  if (discipline == null) return null;
  final path = LearningPath.forDiscipline(discipline);
  final index = path.drillIds.indexOf(drill.id);
  if (index < 0 || index + 1 >= path.drillIds.length) return null;
  return DrillCatalog.byId(path.drillIds[index + 1]);
}

class _DrillDetail extends StatelessWidget {
  final Drill drill;
  final DrillProgress progress;
  final ValueChanged<DrillProgress> onProgress;
  final Drill? nextInPath;

  const _DrillDetail({
    required this.drill,
    required this.progress,
    required this.onProgress,
    required this.nextInPath,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final secondary = AppAccessibility.textSecondary(context);
    Widget choice(DrillProgress p) => _ProgressChoice(
          progress: p,
          selected: progress == p,
          reached: progress.index >= p.index,
          onTap: () => onProgress(
            progress == p ? DrillProgress.values[p.index - 1] : p,
          ),
        );
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
          Insets.xl, Insets.none, Insets.xl, Insets.xxl),
      children: [
        _DrillMeta(drill: drill),
        const SizedBox(height: Insets.xs),
        Text(drill.title, style: AppType.largeTitle()),
        const SizedBox(height: Insets.sm),
        Text(drill.summary, style: AppType.body(color: secondary)),
        const SizedBox(height: Insets.xl),
        _SectionLabel(l.drillsKeyPoints),
        for (var i = 0; i < drill.keyPoints.length; i++)
          _NumberedPoint(number: i + 1, text: drill.keyPoints[i]),
        const SizedBox(height: Insets.lg),
        _SectionLabel(l.drillsMistakes),
        for (final mistake in drill.commonMistakes)
          _MistakePoint(text: mistake),
        const SizedBox(height: Insets.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionLabel(l.drillsHowTo),
              Text(drill.prescription, style: AppType.callout()),
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        _SectionLabel(l.drillsWhereAreYou),
        if (AppAccessibility.isLargeText(context))
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final p in const [
              DrillProgress.studied,
              DrillProgress.drilled,
              DrillProgress.sharp,
            ]) ...[choice(p), const SizedBox(height: Insets.xs)],
          ])
        else
          Row(children: [
            for (final p in const [
              DrillProgress.studied,
              DrillProgress.drilled,
              DrillProgress.sharp,
            ]) ...[
              Expanded(child: choice(p)),
              if (p != DrillProgress.sharp) const SizedBox(width: Insets.sm),
            ],
          ]),
        if (progress.index >= DrillProgress.drilled.index) ...[
          const SizedBox(height: Insets.lg),
          _SectionLabel(L.of(context).learningNext),
          Text(
              nextInPath == null
                  ? L.of(context).learningPractiseLast
                  : L.of(context).learningAfter(nextInPath!.title),
              style: AppType.callout(color: secondary)),
          if (progress == DrillProgress.drilled)
            Padding(
                padding: const EdgeInsets.only(top: Insets.sm),
                child: Text(L.of(context).learningKeepPractising,
                    style: AppType.subhead(color: secondary))),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.sm),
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

class _NumberedPoint extends StatelessWidget {
  final int number;
  final String text;
  const _NumberedPoint({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: Insets.xl,
            child: Text('$number',
                style: AppType.title2(
                    color: AppAccessibility.textSecondary(context))),
          ),
          const SizedBox(width: Insets.sm),
          Expanded(child: Text(text, style: AppType.callout())),
        ],
      ),
    );
  }
}

class _MistakePoint extends StatelessWidget {
  final String text;
  const _MistakePoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.x,
              size: IconSizes.inline,
              color: AppAccessibility.textSecondary(context)),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Text(
              text,
              style: AppType.callout(
                  color: AppAccessibility.textSecondary(context)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressChoice extends StatelessWidget {
  final DrillProgress progress;
  final bool selected;
  final bool reached;
  final VoidCallback onTap;

  const _ProgressChoice({
    required this.progress,
    required this.selected,
    required this.reached,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        reached ? AppColors.positive : AppAccessibility.textSecondary(context);
    return Semantics(
      button: true,
      selected: selected,
      label: progress.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.button),
        child: Container(
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: reached ? AppColors.positiveSoft : null,
            borderRadius: BorderRadius.circular(Radii.button),
            border: Border.all(
              color: reached
                  ? AppColors.positive
                  : AppAccessibility.border(context),
            ),
          ),
          child: Text(
            progress.label,
            style: AppType.callout(weight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}
