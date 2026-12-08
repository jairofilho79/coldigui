import 'dart:async';

import 'package:coldigui/core/layout/breakpoints.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/routing/url_sync_navigation.dart';
import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/core/utils/home_url_builder.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/app_shortcuts.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filter_options_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/recently_opened_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/features/catalog/presentation/widgets/home_search_results_sliver.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card_skeleton.dart';
import 'package:coldigui/features/catalog/presentation/widgets/search_bar.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// UC-01, UC-02 — página inicial / Pesquisador.
///
/// Busca com debounce 300ms no índice local do catálogo, filtros do catálogo
/// (tom, ritmo, tags, tipo de material — os mesmos da
/// /biblioteca), resultados como [LouvorGroupCard] (em grid de 2 colunas em
/// `>= 1024 px`) e sync URL (`pesquisa=` + params de filtro).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.initialSearchQuery = '',
    this.initialTonality,
    this.initialRhythm,
    this.initialCategory,
    this.initialTags,
    this.initialMaterialKinds,
  });

  /// Query inicial vinda de `?pesquisa=` na URL.
  final String initialSearchQuery;

  /// CSVs iniciais dos filtros do catálogo (`?tonality=`, `?rhythm=`,
  /// `?tags=` por nome, `?materialKinds=` por id de kind). `?category=` é
  /// legado: vira subtag de `Coletânea` na hidratação.
  final String? initialTonality;
  final String? initialRhythm;
  final String? initialCategory;
  final String? initialTags;
  final String? initialMaterialKinds;

  bool get _hasInitialFilters =>
      initialTonality != null ||
      initialRhythm != null ||
      initialCategory != null ||
      initialTags != null ||
      initialMaterialKinds != null;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  var _initialized = false;
  var _urlSyncEnabled = false;
  var _suppressSearchHydrationFromOwnUrlSync = false;
  var _searchHydrationEpoch = 0;
  late String _searchBarInitialValue;
  final _searchFocusNode = FocusNode(debugLabel: 'homeSearch');

  static const double _maxContentWidth = 896;
  static const double _maxWideContentWidth = 1140;

  late var _inlineFiltersExpanded = false;

  @override
  void initState() {
    super.initState();
    _inlineFiltersExpanded =
        widget._hasInitialFilters ||
        !ref.read(catalogFiltersProvider).isEmpty;
    _searchBarInitialValue = widget.initialSearchQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) => _hydrateFromUrl());
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _focusSearchField() {
    _searchFocusNode.requestFocus();
  }

  void _hydrateFilters() {
    ref
        .read(catalogFiltersProvider.notifier)
        .hydrateFromUrl(
          tonality: widget.initialTonality,
          rhythm: widget.initialRhythm,
          category: widget.initialCategory,
          tags: widget.initialTags,
          materialKinds: widget.initialMaterialKinds,
        );
  }

  void _hydrateFromUrl() {
    if (_initialized) return;
    _initialized = true;
    ref
        .read(homeSearchDebouncedQueryProvider.notifier)
        .setImmediate(widget.initialSearchQuery);
    _hydrateFilters();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _urlSyncEnabled = true;
      }
    });
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final searchChanged =
        oldWidget.initialSearchQuery != widget.initialSearchQuery;
    final filtersChanged =
        oldWidget.initialTonality != widget.initialTonality ||
        oldWidget.initialRhythm != widget.initialRhythm ||
        oldWidget.initialCategory != widget.initialCategory ||
        oldWidget.initialTags != widget.initialTags ||
        oldWidget.initialMaterialKinds != widget.initialMaterialKinds;
    if (!searchChanged && !filtersChanged) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ownUrlSyncEcho = _suppressSearchHydrationFromOwnUrlSync;
      if (ownUrlSyncEcho) {
        _suppressSearchHydrationFromOwnUrlSync = false;
      }
      if (searchChanged && !ownUrlSyncEcho) {
        ref
            .read(homeSearchDebouncedQueryProvider.notifier)
            .setImmediate(widget.initialSearchQuery);
        setState(() {
          _searchBarInitialValue = widget.initialSearchQuery;
          _searchHydrationEpoch++;
        });
      }
      if (filtersChanged) {
        _hydrateFilters();
      }
    });
  }

  void _syncUrlFromState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyUrlSyncFromState();
    });
  }

  void _applyUrlSyncFromState() {
    final goRouter = GoRouter.maybeOf(context);
    if (goRouter == null) return;

    final uri = goRouter.routerDelegate.currentConfiguration.uri;
    if (uri.path != RoutePaths.home) return;
    final pesquisa = ref.read(homeSearchUrlSyncQueryProvider);
    final filters = ref.read(catalogFiltersProvider);

    final target = buildHomeLocation(
      pesquisa: pesquisa,
      tonality: filters.tonalityUrlValue,
      rhythm: filters.rhythmUrlValue,
      tags: filters.tagsUrlValue,
      materialKinds: filters.materialKindsUrlValue,
    );

    final hasLegacyCategory = uri.queryParameters.containsKey(
      UrlSyncParams.category,
    );
    if (!hasLegacyCategory && buildHomeLocationFromUri(uri) == target) return;
    _suppressSearchHydrationFromOwnUrlSync = true;
    goReplacingUrl(context, goRouter, target);
  }

  void _retryCatalog() {
    ref.invalidate(coldigomCatalogHydrationProvider);
    unawaited(ref.read(coldigomCatalogSyncProvider.notifier).sync());
  }

  void _handleFiltersButtonTap(double screenWidth) {
    if (screenWidth < kSidebarCompactBreakpoint) {
      unawaited(
        showCatalogFiltersBottomSheet(context, scope: CatalogFilterScope.home),
      );
      return;
    }
    ref
        .read(filtersPanelExpandedOverrideProvider(CatalogFilterScope.home).notifier)
        .set(null);
    setState(() => _inlineFiltersExpanded = !_inlineFiltersExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(catalogIndexStatusProvider);
    ref.watch(recentlyOpenedProvider);

    ref.listen<String>(homeSearchUrlSyncQueryProvider, (_, _) {
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<CatalogFilterState>(catalogFiltersProvider, (_, _) {
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<int>(searchFocusRequestProvider, (_, _) => _focusSearchField());

    ref.listen<AsyncValue<bool>>(connectivityStreamProvider, (previous, next) {
      if (next.value != true) return;
      if (ref.read(catalogIndexStatusProvider) == CatalogIndexStatus.failed) {
        _retryCatalog();
      }
      if (ref.read(homeSearchStateProvider).remoteFailed) {
        retryRemoteSearch(ref);
      }
    });

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= kSidebarExpandedBreakpoint;
    final horizontalPadding = screenWidth > 600 ? 24.0 : 16.0;
    final maxWidth = isWide ? _maxWideContentWidth : _maxContentWidth;

    final filters = ref.watch(catalogFiltersProvider);
    final activeCount = filters.activeCount;
    final overrideExpanded = ref.watch(
      filtersPanelExpandedOverrideProvider(CatalogFilterScope.home),
    );
    final showInlinePanel =
        overrideExpanded ??
        (screenWidth >= kSidebarCompactBreakpoint && _inlineFiltersExpanded);

    return Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 16,
            ),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SpotlightGuideTarget(
                          id: 'home-search-bar',
                          child: SearchBar(
                            key: ValueKey(_searchHydrationEpoch),
                            hintText: l10n.searchHint,
                            initialValue: _searchBarInitialValue,
                            focusNode: _searchFocusNode,
                            onQueryChanged: (value) {
                              ref
                                  .read(homeSearchQueryProvider.notifier)
                                  .setQuery(value);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SpotlightGuideTarget(
                        id: 'home-filters-panel',
                        child: _FiltersToggleButton(
                          activeCount: activeCount,
                          showLabel: screenWidth >= kSidebarCompactBreakpoint,
                          label: l10n.filtersTitle,
                          tooltip: activeCount > 0
                              ? l10n.filtersActiveCount(activeCount)
                              : l10n.filtersTitle,
                          expanded: showInlinePanel,
                          onPressed: () => _handleFiltersButtonTap(screenWidth),
                        ),
                      ),
                    ],
                  ),
                ),
                if (activeCount > 0) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 10)),
                  SliverToBoxAdapter(
                    child: _ActiveFilterChipsRow(filters: filters),
                  ),
                ],
                if (showInlinePanel) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  const SliverToBoxAdapter(
                    child: FiltersPanel(
                      scope: CatalogFilterScope.home,
                      initiallyExpanded: true,
                    ),
                  ),
                ],
                if (status == CatalogIndexStatus.loading) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  const CatalogLoadingSliver(),
                ],
                if (status == CatalogIndexStatus.failed) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.catalogLoadError,
                          style: AppTypography.body.copyWith(
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _retryCatalog,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                const HomeSearchResultsSliver(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FiltersToggleButton extends StatelessWidget {
  const _FiltersToggleButton({
    required this.activeCount,
    required this.showLabel,
    required this.label,
    required this.tooltip,
    required this.expanded,
    required this.onPressed,
  });

  final int activeCount;
  final bool showLabel;
  final String label;
  final String tooltip;
  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final active = activeCount > 0 || expanded;
    final bg = active ? AppColors.gold : AppColors.btnBackground;
    final fg = active ? AppColors.audioSurface : AppColors.card;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: showLabel ? 14 : 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tune, size: 20, color: fg),
                  if (showLabel) ...[
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: AppTypography.label.copyWith(
                        fontSize: 13,
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (activeCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$activeCount',
                        style: AppTypography.label.copyWith(
                          fontSize: 11,
                          height: 1.0,
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterChipsRow extends ConsumerWidget {
  const _ActiveFilterChipsRow({required this.filters});

  final CatalogFilterState filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(catalogFiltersProvider.notifier);
    final options = ref.watch(catalogFilterOptionsProvider);
    final kindNames = {
      for (final kind in options.materialKinds) kind.id: kind.name,
    };

    final chips = <Widget>[
      for (final t in filters.tonalities)
        _RemovableFilterChip(
          label: '${l10n.coldigomFilterTonality}: $t',
          onDeleted: () => notifier.toggleTonality(t),
        ),
      for (final r in filters.rhythms)
        _RemovableFilterChip(
          label: '${l10n.coldigomFilterRhythm}: $r',
          onDeleted: () => notifier.toggleRhythm(r),
        ),
      for (final tag in filters.tags)
        _RemovableFilterChip(
          label: tag,
          onDeleted: () => notifier.toggleTag(tag),
        ),
      for (final kindId in filters.materialKindIds)
        _RemovableFilterChip(
          label: kindNames[kindId] ?? kindId,
          onDeleted: () => notifier.toggleMaterialKind(kindId),
        ),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...chips,
        TextButton.icon(
          onPressed: notifier.clear,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.placeholder,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: const Size(0, 30),
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.clear_all, size: 16),
          label: Text(
            l10n.filtersClearAll,
            style: AppTypography.label.copyWith(
              fontSize: 12,
              color: AppColors.placeholder,
            ),
          ),
        ),
      ],
    );
  }
}

class _RemovableFilterChip extends StatelessWidget {
  const _RemovableFilterChip({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(
        label,
        style: AppTypography.label.copyWith(
          fontSize: 12,
          color: AppColors.card,
        ),
      ),
      backgroundColor: AppColors.card.withValues(alpha: 0.12),
      side: BorderSide(color: AppColors.gold.withValues(alpha: 0.55)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      deleteIcon: const Icon(Icons.close, size: 15, color: AppColors.card),
      onDeleted: onDeleted,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}
