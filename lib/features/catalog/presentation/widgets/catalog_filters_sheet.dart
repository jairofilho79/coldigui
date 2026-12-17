import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/tutorial/presentation/providers/tutorial_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../../material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import '../../domain/entities/material_kind_taxonomy.dart';
import '../../domain/utils/catalog_filter_helpers.dart';
import '../../domain/utils/praise_tag_tone.dart';
import '../providers/catalog_filter_match_count_provider.dart';
import '../providers/catalog_filter_options_provider.dart';
import '../providers/catalog_filters_provider.dart';
import 'filter_chip_gestures.dart';
import 'filter_materials_section.dart';
import 'filter_tags_section.dart';
import 'filter_tonality_section.dart';
import 'material_kind_chips.dart';
import 'praise_tag_pill.dart';

/// Largura mínima para apresentar os filtros em Dialog flutuante centralizado
/// (Tablet / iPad / Desktop) em vez de Bottom Sheet (Smartphone / iPhone).
const double kFiltersDialogBreakpoint = 600;

/// Dimensão opcional para rolar/focar ao abrir o modal de filtros.
enum CatalogFilterFocusSection { tonality, tags, materials, rhythm }

/// Abre o seletor de filtros de forma adaptativa:
/// - `< 600px` (Smartphone / iPhone): Bottom Sheet alto (~88% da tela);
/// - `>= 600px` (Tablet / iPad / Desktop): Dialog flutuante centralizado.
Future<void> showCatalogFiltersSheet(
  BuildContext context, {
  CatalogFilterFocusSection? initialSection,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= kFiltersDialogBreakpoint) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: CatalogFiltersSheet(
          initialSection: initialSection,
          isDialog: true,
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => CatalogFiltersSheet(
      initialSection: initialSection,
      isDialog: false,
    ),
  );
}

sealed class _SheetSubView {
  const _SheetSubView();
}

final class _OverviewSubView extends _SheetSubView {
  const _OverviewSubView();
}

final class _TagCollectionSubView extends _SheetSubView {
  const _TagCollectionSubView(this.rootTag);
  final String rootTag;
}

final class _AllMaterialsSubView extends _SheetSubView {
  const _AllMaterialsSubView();
}

/// Conteúdo do modal de filtros do catálogo (Smartphone Bottom Sheet e Tablet
/// Dialog), com busca universal fixa no topo, seções progressivas e rodapé
/// fixo com contagem ao vivo de louvores.
class CatalogFiltersSheet extends ConsumerStatefulWidget {
  const CatalogFiltersSheet({
    super.key,
    this.initialSection,
    this.isDialog = false,
  });

  final CatalogFilterFocusSection? initialSection;
  final bool isDialog;

  @override
  ConsumerState<CatalogFiltersSheet> createState() =>
      _CatalogFiltersSheetState();
}

class _CatalogFiltersSheetState extends ConsumerState<CatalogFiltersSheet> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _tonalityKey = GlobalKey();
  final _tagsKey = GlobalKey();
  final _materialsKey = GlobalKey();
  final _rhythmKey = GlobalKey();

  late final TutorialController _tutorialController;
  final SpotlightGuidePortalController _portalController =
      SpotlightGuidePortalController();
  var _portalRegistered = false;

  String _searchQuery = '';
  bool _excludeMode = false;
  _SheetSubView _subView = const _OverviewSubView();
  bool _rhythmsExpanded = false;

  Object? _tagCollectionsCacheKey;
  List<TagCollectionGroup>? _cachedTagCollections;
  Object? _searchCacheKey;
  FilterUniversalSearchResults? _cachedSearchResults;

  @override
  void initState() {
    super.initState();
    _tutorialController = ref.read(tutorialControllerProvider);
    if (widget.initialSection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSection(widget.initialSection!);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_portalRegistered) {
      _portalRegistered = true;
      _tutorialController.pushPortalController(_portalController);
    }
  }

  @override
  void dispose() {
    if (_portalRegistered) {
      _tutorialController.popPortalController(_portalController);
      _portalRegistered = false;
    }
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(CatalogFilterFocusSection section) {
    final key = switch (section) {
      CatalogFilterFocusSection.tonality => _tonalityKey,
      CatalogFilterFocusSection.tags => _tagsKey,
      CatalogFilterFocusSection.materials => _materialsKey,
      CatalogFilterFocusSection.rhythm => _rhythmKey,
    };
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: 0.05,
    );
  }

  void _goBackToOverview() {
    setState(() => _subView = const _OverviewSubView());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screenSize = MediaQuery.sizeOf(context);
    final options = ref.watch(catalogFilterOptionsProvider);
    final selected = ref.watch(catalogFiltersProvider);
    final notifier = ref.read(catalogFiltersProvider.notifier);
    final taxonomy = ref.watch(coldigomKindTaxonomyProvider);
    final favoriteRank = ref.watch(favoriteMaterialKindRankProvider);

    final maxHeight = widget.isDialog
        ? math.min(screenSize.height * 0.86, 760.0)
        : screenSize.height * 0.88;

    final containerDecoration = widget.isDialog
        ? BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold, width: 2),
            boxShadow: AppColors.shadowLg,
          )
        : const BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(
              top: BorderSide(color: AppColors.gold, width: 2.5),
              left: BorderSide(color: AppColors.gold, width: 1.5),
              right: BorderSide(color: AppColors.gold, width: 1.5),
            ),
          );

    final sheetContent = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.isDialog ? 640 : double.infinity,
        maxHeight: maxHeight,
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: containerDecoration,
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.isDialog)
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10, bottom: 2),
                    decoration: BoxDecoration(
                      color: AppColors.title.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              _buildHeader(context, l10n, selected.activeCount),
              if (_subView is _OverviewSubView)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _buildUniversalSearchField(l10n),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _buildModeSelector(l10n),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.title.withValues(alpha: 0.14),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _buildBody(
                    context,
                    l10n: l10n,
                    options: options,
                    selected: selected,
                    notifier: notifier,
                    taxonomy: taxonomy,
                    favoriteRank: favoriteRank,
                  ),
                ),
              ),
              _FiltersFooter(
                activeCount: selected.activeCount,
                onClear: notifier.clear,
              ),
            ],
          ),
        ),
      ),
    );

    return SpotlightGuidePortal(
      controller: _portalController,
      autoStart: false,
      onFinish: () => _tutorialController.resetTutorialState(),
      child: widget.isDialog
          ? sheetContent
          : _SheetKeyboardInsetPadding(child: sheetContent),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppLocalizations l10n,
    int activeCount,
  ) {
    final isOverview = _subView is _OverviewSubView;
    final title = switch (_subView) {
      _OverviewSubView() =>
        activeCount > 0
            ? l10n.filtersActiveCount(activeCount)
            : l10n.filtersTitle,
      _TagCollectionSubView(:final rootTag) => rootTag,
      _AllMaterialsSubView() => l10n.filtersMaterialsAllTitle,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
      child: Row(
        children: [
          if (!isOverview)
            IconButton(
              tooltip: l10n.filtersTagsBackToFilters,
              onPressed: _goBackToOverview,
              icon: const Icon(Icons.arrow_back, color: AppColors.title),
              visualDensity: VisualDensity.compact,
            )
          else
            const SizedBox(width: 4),
          Expanded(
            child: Text(
              title,
              style: AppTypography.headline.copyWith(fontSize: 18),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isOverview)
            SpotlightGuideTarget(
              id: 'filters-info',
              child: IconButton(
                tooltip: l10n.tutorialTooltipHowToUseFilters,
                onPressed: () {
                  ref
                      .read(tutorialControllerProvider)
                      .startFiltersTutorial(context);
                },
                icon: const Icon(
                  Icons.info_outline,
                  color: AppColors.title,
                  size: 21,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          IconButton(
            tooltip: l10n.filtersCloseSheetTooltip,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: AppColors.title, size: 22),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SpotlightGuideTarget(
          id: 'filters-mode-selector',
          child: Container(
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.title.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.title.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeOptionButton(
                    icon: Icons.check_circle_outline,
                    label: l10n.filtersModeInclude,
                    active: !_excludeMode,
                    activeBg: AppColors.title,
                    activeBorder: AppColors.gold,
                    activeFg: AppColors.card,
                    onTap: () {
                      if (_excludeMode) setState(() => _excludeMode = false);
                    },
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _ModeOptionButton(
                    icon: Icons.visibility_off_outlined,
                    label: l10n.filtersModeExclude,
                    active: _excludeMode,
                    activeBg: AppColors.filterExcludeBg,
                    activeBorder: AppColors.filterExcludeBorder,
                    activeFg: AppColors.filterExcludeFg,
                    onTap: () {
                      if (!_excludeMode) setState(() => _excludeMode = true);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_excludeMode) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.visibility_off_outlined,
                size: 14,
                color: AppColors.filterExcludeBg,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.filtersModeExcludeHint,
                  style: AppTypography.hint().copyWith(
                    fontSize: 11.5,
                    color: AppColors.filterExcludeBg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildUniversalSearchField(AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _searchQuery.isNotEmpty
              ? AppColors.gold
              : AppColors.title.withValues(alpha: 0.28),
          width: _searchQuery.isNotEmpty ? 1.8 : 1.2,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          const Icon(Icons.search, size: 19, color: AppColors.title),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              style: AppTypography.input,
              maxLines: 1,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.filtersSearchHint,
                hintStyle: AppTypography.inputHint(),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            IconButton(
              tooltip: l10n.searchClear,
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              icon: const Icon(Icons.close, size: 18, color: AppColors.title),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required AppLocalizations l10n,
    required CatalogFilterOptions options,
    required CatalogFilterState selected,
    required CatalogFiltersNotifier notifier,
    required MaterialKindTaxonomy taxonomy,
    required Map<String, int> favoriteRank,
  }) {
    switch (_subView) {
      case _TagCollectionSubView(:final rootTag):
        final tagCacheKey = (options, selected.tags, selected.excludedTags);
        final List<TagCollectionGroup> collections;
        if (_tagCollectionsCacheKey == tagCacheKey &&
            _cachedTagCollections != null) {
          collections = _cachedTagCollections!;
        } else {
          collections = buildTagCollections(
            options: options,
            selectedTags: selected.tags,
            excludedTags: selected.excludedTags,
          );
          _tagCollectionsCacheKey = tagCacheKey;
          _cachedTagCollections = collections;
        }
        final group = collections.firstWhere(
          (c) => c.rootTag == rootTag,
          orElse: () => TagCollectionGroup(
            rootTag: rootTag,
            count: options.tagCounts[rootTag] ?? 0,
            subtags: const [],
            selectedSubtagCount: 0,
          ),
        );
        return SingleChildScrollView(
          key: ValueKey('tags-$rootTag'),
          padding: const EdgeInsets.all(16),
          child: FilterTagDrillDownView(
            group: group,
            selectedTags: selected.tags,
            excludedTags: selected.excludedTags,
            onToggleCollectionRoot: () => notifier.toggleTagCollectionRoot(
              rootTag,
              exclude: _excludeMode,
            ),
            onToggleCollectionRootExclude: () =>
                notifier.toggleTagCollectionRoot(rootTag, exclude: true),
            onToggleTag: (tag) =>
                notifier.toggleTag(tag, exclude: _excludeMode),
            onToggleTagExclude: (tag) =>
                notifier.toggleTag(tag, exclude: true),
          ),
        );

      case _AllMaterialsSubView():
        return SingleChildScrollView(
          key: const ValueKey('all-materials'),
          padding: const EdgeInsets.all(16),
          child: FilterAllMaterialsView(
            options: options.materialKinds,
            taxonomy: taxonomy,
            selectedIds: selected.materialKindIds,
            excludedIds: selected.excludedMaterialKindIds,
            onToggle: (id) =>
                notifier.toggleMaterialKind(id, exclude: _excludeMode),
            onToggleExclude: (id) =>
                notifier.toggleMaterialKind(id, exclude: true),
          ),
        );

      case _OverviewSubView():
        if (_searchQuery.trim().isNotEmpty) {
          final searchKey = (_searchQuery, options, taxonomy, selected);
          final FilterUniversalSearchResults results;
          if (_searchCacheKey == searchKey && _cachedSearchResults != null) {
            results = _cachedSearchResults!;
          } else {
            results = searchCatalogFilters(
              query: _searchQuery,
              options: options,
              taxonomy: taxonomy,
              selected: selected,
            );
            _searchCacheKey = searchKey;
            _cachedSearchResults = results;
          }
          return SingleChildScrollView(
            key: const ValueKey('search-results'),
            padding: const EdgeInsets.all(16),
            child: _buildUniversalSearchResults(
              l10n: l10n,
              results: results,
              selected: selected,
              notifier: notifier,
            ),
          );
        }

        final hasTones =
            options.tonalities.isNotEmpty ||
            selected.tonalities.isNotEmpty ||
            selected.excludedTonalities.isNotEmpty;
        final hasTags =
            options.tags.isNotEmpty ||
            selected.tags.isNotEmpty ||
            selected.excludedTags.isNotEmpty;
        final hasMaterials =
            options.materialKinds.isNotEmpty ||
            selected.materialKindIds.isNotEmpty ||
            selected.excludedMaterialKindIds.isNotEmpty;
        final hasRhythms =
            options.rhythms.isNotEmpty ||
            selected.rhythms.isNotEmpty ||
            selected.excludedRhythms.isNotEmpty;

        return SingleChildScrollView(
          key: const ValueKey('overview'),
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasTones) ...[
                KeyedSubtree(
                  key: _tonalityKey,
                  child: SpotlightGuideTarget(
                    id: 'filters-tonality-section',
                    child: FilterTonalitySection(
                      available: options.tonalities,
                      counts: options.tonalityCounts,
                      selected: selected.tonalities,
                      excluded: selected.excludedTonalities,
                      onToggle: (t) =>
                          notifier.toggleTonality(t, exclude: _excludeMode),
                      onToggleExclude: (t) =>
                          notifier.toggleTonality(t, exclude: true),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (hasTags) ...[
                KeyedSubtree(
                  key: _tagsKey,
                  child: SpotlightGuideTarget(
                    id: 'filters-category-section',
                    child: FilterTagsOverviewSection(
                      options: options,
                      selectedTags: selected.tags,
                      excludedTags: selected.excludedTags,
                      onToggleCollectionRoot: (root) =>
                          notifier.toggleTagCollectionRoot(
                            root,
                            exclude: _excludeMode,
                          ),
                      onToggleCollectionRootExclude: (root) =>
                          notifier.toggleTagCollectionRoot(
                            root,
                            exclude: true,
                          ),
                      onOpenCollection: (rootTag) => setState(
                        () => _subView = _TagCollectionSubView(rootTag),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (hasMaterials) ...[
                KeyedSubtree(
                  key: _materialsKey,
                  child: SpotlightGuideTarget(
                    id: 'filters-material-kind',
                    child: FilterMaterialsOverviewSection(
                      options: options.materialKinds,
                      counts: options.materialKindCounts,
                      taxonomy: taxonomy,
                      favoriteRank: favoriteRank,
                      selectedIds: selected.materialKindIds,
                      excludedIds: selected.excludedMaterialKindIds,
                      onToggle: (id) =>
                          notifier.toggleMaterialKind(id, exclude: _excludeMode),
                      onToggleExclude: (id) =>
                          notifier.toggleMaterialKind(id, exclude: true),
                      onOpenAllMaterials: () => setState(
                        () => _subView = const _AllMaterialsSubView(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (hasRhythms)
                KeyedSubtree(
                  key: _rhythmKey,
                  child: SpotlightGuideTarget(
                    id: 'filters-rhythm-section',
                    child: _buildRhythmSection(
                      l10n: l10n,
                      options: options,
                      selected: selected.rhythms,
                      excluded: selected.excludedRhythms,
                      onToggle: (r) =>
                          notifier.toggleRhythm(r, exclude: _excludeMode),
                      onToggleExclude: (r) =>
                          notifier.toggleRhythm(r, exclude: true),
                    ),
                  ),
                ),
            ],
          ),
        );
    }
  }

  Widget _buildRhythmSection({
    required AppLocalizations l10n,
    required CatalogFilterOptions options,
    required Set<String> selected,
    required Set<String> excluded,
    required ValueChanged<String> onToggle,
    required ValueChanged<String> onToggleExclude,
  }) {
    final split = splitPrimaryRhythms(
      available: options.rhythms,
      counts: options.rhythmCounts,
      selected: {...selected, ...excluded},
    );
    final visible = _rhythmsExpanded
        ? [...split.primary, ...split.extra]
        : split.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.coldigomFilterRhythm, style: AppTypography.headline),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final rhythm in visible)
              _CountFilterChip(
                label: rhythm,
                count: options.rhythmCounts[rhythm],
                selected: selected.contains(rhythm),
                excluded: excluded.contains(rhythm),
                onPressed: () => onToggle(rhythm),
                onExcludeShortcut: () => onToggleExclude(rhythm),
              ),
            if (split.extra.isNotEmpty)
              ActionChip(
                label: Text(
                  _rhythmsExpanded
                      ? l10n.filtersRhythmsShowLess
                      : l10n.filtersRhythmsShowMore(split.extra.length),
                ),
                avatar: Icon(
                  _rhythmsExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 16,
                  color: AppColors.title,
                ),
                backgroundColor: AppColors.title.withValues(alpha: 0.08),
                side: BorderSide(
                  color: AppColors.title.withValues(alpha: 0.25),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                labelStyle: AppTypography.label.copyWith(fontSize: 12.5),
                onPressed: () =>
                    setState(() => _rhythmsExpanded = !_rhythmsExpanded),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildUniversalSearchResults({
    required AppLocalizations l10n,
    required FilterUniversalSearchResults results,
    required CatalogFilterState selected,
    required CatalogFiltersNotifier notifier,
  }) {
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          l10n.filtersSearchNoResults(_searchQuery.trim()),
          style: AppTypography.hint(),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (results.tonalities.isNotEmpty) ...[
          Text(l10n.coldigomFilterTonality, style: AppTypography.headline),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final tone in results.tonalities)
                _CountFilterChip(
                  label: tone,
                  selected: selected.tonalities.contains(tone),
                  excluded: selected.excludedTonalities.contains(tone),
                  onPressed: () =>
                      notifier.toggleTonality(tone, exclude: _excludeMode),
                  onExcludeShortcut: () =>
                      notifier.toggleTonality(tone, exclude: true),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (results.tags.isNotEmpty) ...[
          Text(l10n.filtersTagsCollectionsTitle, style: AppTypography.headline),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 12,
            children: [
              for (final hit in results.tags)
                _CountFilterChip(
                  label: hit.parent == null
                      ? hit.label
                      : '${hit.label} (${hit.parent})',
                  toneSource: hit.fullTag,
                  count: hit.count,
                  selected: selected.tags.contains(hit.fullTag),
                  excluded: selected.excludedTags.contains(hit.fullTag),
                  onPressed: () =>
                      notifier.toggleTag(hit.fullTag, exclude: _excludeMode),
                  onExcludeShortcut: () =>
                      notifier.toggleTag(hit.fullTag, exclude: true),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (results.materials.isNotEmpty) ...[
          Text(l10n.coldigomFilterMaterials, style: AppTypography.headline),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final hit in results.materials)
                MaterialKindChip(
                  label: hit.classLabel == null
                      ? hit.option.name
                      : '${hit.option.name} · ${hit.classLabel}',
                  look: selected.excludedMaterialKindIds.contains(hit.option.id)
                      ? MaterialKindChipLook.excluded
                      : selected.materialKindIds.contains(hit.option.id)
                      ? MaterialKindChipLook.selected
                      : MaterialKindChipLook.normal,
                  onPressed: () => notifier.toggleMaterialKind(
                    hit.option.id,
                    exclude: _excludeMode,
                  ),
                  onExcludeShortcut: () => notifier.toggleMaterialKind(
                    hit.option.id,
                    exclude: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (results.rhythms.isNotEmpty) ...[
          Text(l10n.coldigomFilterRhythm, style: AppTypography.headline),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final rhythm in results.rhythms)
                _CountFilterChip(
                  label: rhythm,
                  selected: selected.rhythms.contains(rhythm),
                  excluded: selected.excludedRhythms.contains(rhythm),
                  onPressed: () =>
                      notifier.toggleRhythm(rhythm, exclude: _excludeMode),
                  onExcludeShortcut: () =>
                      notifier.toggleRhythm(rhythm, exclude: true),
                ),
            ],
          ),
        ],
      ],
    );
  }

}

class _SheetKeyboardInsetPadding extends StatelessWidget {
  const _SheetKeyboardInsetPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: child,
    );
  }
}

class _FiltersFooter extends ConsumerWidget {
  const _FiltersFooter({
    required this.activeCount,
    required this.onClear,
  });

  final int activeCount;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final matchCount = ref.watch(catalogFilterMatchCountProvider);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(
          top: BorderSide(color: AppColors.gold.withValues(alpha: 0.7), width: 1.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (activeCount > 0) ...[
              SpotlightGuideTarget(
                id: 'filters-clear-action',
                child: OutlinedButton(
                  onPressed: onClear,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.title,
                    side: const BorderSide(color: AppColors.gold, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    textStyle: AppTypography.label.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(l10n.filtersClear),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.title,
                  foregroundColor: AppColors.card,
                  side: const BorderSide(color: AppColors.gold, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  textStyle: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                child: Text(l10n.filtersShowResults(matchCount)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeOptionButton extends StatelessWidget {
  const _ModeOptionButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeBg,
    required this.activeBorder,
    required this.activeFg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeBg;
  final Color activeBorder;
  final Color activeFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? activeFg : AppColors.title.withValues(alpha: 0.78);
    return Semantics(
      container: true,
      button: true,
      selected: active,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: active ? activeBg : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: active
              ? BorderSide(color: activeBorder, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountFilterChip extends StatelessWidget {
  const _CountFilterChip({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.excluded = false,
    this.onExcludeShortcut,
    this.count,
    this.toneSource,
  });

  final String label;
  final int? count;
  final bool selected;
  final bool excluded;
  final VoidCallback onPressed;
  final VoidCallback? onExcludeShortcut;

  /// Tag de louvor de origem do tom (feixe canônico [PraiseTagPill]);
  /// `null` fora das tags (tons/ritmos) — sem feixe.
  final String? toneSource;

  @override
  Widget build(BuildContext context) {
    final textColor = excluded
        ? AppColors.filterExcludeFg
        : selected
        ? AppColors.card
        : AppColors.title;
    final countColor = excluded
        ? AppColors.filterExcludeFg.withValues(alpha: 0.85)
        : selected
        ? AppColors.card.withValues(alpha: 0.85)
        : AppColors.title.withValues(alpha: 0.65);
    final tone = excluded
        ? PraiseTagTone.neutral
        : resolvePraiseTagTone(toneSource ?? label);
    final colored = tone != PraiseTagTone.neutral;
    final coloredBorder = colored
        ? praiseTagBorderColor(
            tone,
            onCreamBackground: true,
          )!.withValues(alpha: selected ? 0.95 : praiseTagBorderAlpha)
        : null;

    return FilterExcludeShortcutWrapper(
      onExcludeShortcut: onExcludeShortcut,
      child: PraiseTagPill(
        label: label,
        toneSource: toneSource,
        compact: true,
        excluded: excluded,
        borderRadius: 20,
        child: FilterChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (excluded) ...[
                const Icon(
                  Icons.visibility_off_outlined,
                  size: 14,
                  color: AppColors.filterExcludeFg,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(label, style: TextStyle(color: textColor)),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: AppTypography.label.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: countColor,
                  ),
                ),
              ],
            ],
          ),
          selected: selected,
          showCheckmark: false,
          selectedColor: AppColors.title,
          backgroundColor: excluded
              ? AppColors.filterExcludeBg
              : AppColors.card,
          side: BorderSide(
            color: excluded
                ? AppColors.filterExcludeBorder
                : coloredBorder ??
                      (selected
                          ? AppColors.gold
                          : AppColors.title.withValues(alpha: 0.6)),
            width: selected || excluded
                ? 2
                : colored
                ? 1.0
                : 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onSelected: (_) => onPressed(),
        ),
      ),
    );
  }
}
