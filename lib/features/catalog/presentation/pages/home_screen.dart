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
import 'package:coldigui/features/catalog/domain/entities/catalog_list_entry.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_library_mode_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/recently_opened_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/features/catalog/presentation/widgets/home_search_results_sliver.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_cluster_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card_skeleton.dart';
import 'package:coldigui/features/catalog/presentation/widgets/search_bar.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/features/library/presentation/providers/library_group_results_provider.dart';
import 'package:coldigui/features/library/presentation/providers/library_view_settings_provider.dart';
import 'package:coldigui/features/library/presentation/widgets/library_view_controls.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// UC-01, UC-02 — página inicial / Pesquisador.
///
/// Busca com debounce 300ms no índice local do catálogo, filtros do catálogo
/// (tom, ritmo, tags, tipo de material — os mesmos da
/// /biblioteca), resultados como [LouvorGroupCard] e sync URL (`pesquisa=` +
/// params de filtro, spec fim-fonte §2.5). Enquanto o índice está vazio
/// mostra carregamento; vazio com o sync falhado mostra `catalogLoadError` +
/// «Tentar novamente».
///
/// **Ciclo de vida Riverpod:** hidratação de URL e `goRouter.go` são adiados com
/// `addPostFrameCallback` em [didUpdateWidget] e [_syncUrlFromState]
/// — evita `Tried to modify a provider while the widget tree was building`
/// quando o índice (~2063 grupos) conclui e a árvore reconstrói.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.initialSearchQuery = '',
    this.initialBiblioteca = false,
    this.initialTonality,
    this.initialRhythm,
    this.initialCategory,
    this.initialTags,
    this.initialMaterialKinds,
    this.initialExTonality,
    this.initialExRhythm,
    this.initialExTags,
    this.initialExMaterialKinds,
    this.initialOrdenar,
    this.initialItensPorPagina,
    this.initialPagina,
  });

  /// Query inicial vinda de `?pesquisa=` na URL.
  final String initialSearchQuery;

  /// `true` quando aberto via `/?biblioteca=1` ou redirect de `/biblioteca`.
  final bool initialBiblioteca;

  /// CSVs iniciais dos filtros do catálogo (`?tonality=`, `?rhythm=`,
  /// `?tags=` por nome, `?materialKinds=` por id de kind, e os respectivos
  /// `ex*` para exclusão). `?category=` é legado: vira subtag de `Coletânea`.
  final String? initialTonality;
  final String? initialRhythm;
  final String? initialCategory;
  final String? initialTags;
  final String? initialMaterialKinds;
  final String? initialExTonality;
  final String? initialExRhythm;
  final String? initialExTags;
  final String? initialExMaterialKinds;

  /// Parâmetros iniciais de ordenação e paginação.
  final String? initialOrdenar;
  final String? initialItensPorPagina;
  final String? initialPagina;

  bool get _hasInitialFilters =>
      initialTonality != null ||
      initialRhythm != null ||
      initialCategory != null ||
      initialTags != null ||
      initialMaterialKinds != null ||
      initialExTonality != null ||
      initialExRhythm != null ||
      initialExTags != null ||
      initialExMaterialKinds != null;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  var _initialized = false;
  var _urlSyncEnabled = false;

  /// Evita hidratar estado quando [goRouter.go] foi disparado por este widget
  /// (eco de URL) — o usuário pode ter digitado além do valor já sincronizado.
  var _suppressSearchHydrationFromOwnUrlSync = false;

  /// Recria [SearchBar] só em hidratação externa (deep link, voltar no histórico,
  /// ou limpeza explícita ao ligar o modo Biblioteca).
  var _searchHydrationEpoch = 0;

  /// Valor inicial da [SearchBar] — não segue `?pesquisa=` a cada sync de URL.
  late String _searchBarInitialValue;

  /// Vive na tela, não na [SearchBar]: o `Ctrl+K` precisa de um nó estável
  /// mesmo quando a barra é recriada pela hidratação de URL.
  final _searchFocusNode = FocusNode(debugLabel: 'homeSearch');

  final _scrollController = ScrollController();

  static const double _maxContentWidth = 896;

  /// Filtros gravados (C13) ao montar: restringem os resultados mesmo sem
  /// nada na URL, então o painel abre para mostrá-los.
  late final bool _hadSavedFiltersAtMount;

  @override
  void initState() {
    super.initState();
    _hadSavedFiltersAtMount = !ref.read(catalogFiltersProvider).isEmpty;
    _searchBarInitialValue = widget.initialSearchQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) => _hydrateFromUrl());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _focusSearchField() {
    _searchFocusNode.requestFocus();
  }

  void _scrollResultsToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(0);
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
          exTonality: widget.initialExTonality,
          exRhythm: widget.initialExRhythm,
          exTags: widget.initialExTags,
          exMaterialKinds: widget.initialExMaterialKinds,
        );
  }

  void _hydrateView() {
    ref
        .read(libraryViewSettingsProvider.notifier)
        .hydrateFromUrl(
          ordenar: widget.initialOrdenar,
          itensPorPagina: widget.initialItensPorPagina,
          pagina: widget.initialPagina,
        );
  }

  void _hydrateFromUrl() {
    if (!mounted || _initialized) return;
    _initialized = true;
    ref
        .read(homeSearchDebouncedQueryProvider.notifier)
        .setImmediate(widget.initialSearchQuery);
    final wantLibrary =
        widget.initialBiblioteca && widget.initialSearchQuery.trim().isEmpty;
    ref.read(homeLibraryModeProvider.notifier).set(wantLibrary);
    _hydrateFilters();
    _hydrateView();
    ref
        .read(libraryViewSettingsProvider.notifier)
        .setDefaultForWidth(MediaQuery.sizeOf(context).width);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _urlSyncEnabled = true;
      }
    });
  }

  void _toggleLibraryMode() {
    final active = ref.read(homeLibraryModeProvider);
    if (!active) {
      final hasQuery =
          ref.read(homeSearchQueryProvider).trim().isNotEmpty ||
          ref.read(homeSearchDebouncedQueryProvider).trim().isNotEmpty;
      if (hasQuery) {
        ref.read(homeSearchDebouncedQueryProvider.notifier).setImmediate('');
        setState(() {
          _searchBarInitialValue = '';
          _searchHydrationEpoch++;
        });
      }
      _searchFocusNode.unfocus();
      ref.read(libraryViewSettingsProvider.notifier).setPage(1);
      ref.read(homeLibraryModeProvider.notifier).set(true);
    } else {
      ref.read(libraryViewSettingsProvider.notifier).setPage(1);
      ref.read(homeLibraryModeProvider.notifier).set(false);
    }
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final searchChanged =
        oldWidget.initialSearchQuery != widget.initialSearchQuery;
    final libraryChanged =
        oldWidget.initialBiblioteca != widget.initialBiblioteca;
    final filtersChanged =
        oldWidget.initialTonality != widget.initialTonality ||
        oldWidget.initialRhythm != widget.initialRhythm ||
        oldWidget.initialCategory != widget.initialCategory ||
        oldWidget.initialTags != widget.initialTags ||
        oldWidget.initialMaterialKinds != widget.initialMaterialKinds ||
        oldWidget.initialExTonality != widget.initialExTonality ||
        oldWidget.initialExRhythm != widget.initialExRhythm ||
        oldWidget.initialExTags != widget.initialExTags ||
        oldWidget.initialExMaterialKinds != widget.initialExMaterialKinds;
    final viewChanged =
        oldWidget.initialOrdenar != widget.initialOrdenar ||
        oldWidget.initialItensPorPagina != widget.initialItensPorPagina ||
        oldWidget.initialPagina != widget.initialPagina;
    if (!searchChanged && !libraryChanged && !filtersChanged && !viewChanged) {
      return;
    }

    // Riverpod proíbe modificar providers durante o ciclo de build/update.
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
      if ((libraryChanged || searchChanged) && !ownUrlSyncEcho) {
        ref
            .read(homeLibraryModeProvider.notifier)
            .set(
              widget.initialBiblioteca &&
                  widget.initialSearchQuery.trim().isEmpty,
            );
      }
      if (filtersChanged && !ownUrlSyncEcho) {
        _hydrateFilters();
      }
      if (viewChanged && !ownUrlSyncEcho) {
        _hydrateView();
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
    final libraryMode = ref.read(homeLibraryModeProvider);
    final filters = ref.read(catalogFiltersProvider);
    final view = ref.read(libraryViewSettingsProvider);

    final target = buildHomeLocation(
      pesquisa: pesquisa,
      biblioteca: libraryMode,
      tonality: filters.tonalityUrlValue,
      rhythm: filters.rhythmUrlValue,
      tags: filters.tagsUrlValue,
      materialKinds: filters.materialKindsUrlValue,
      exTonality: filters.exTonalityUrlValue,
      exRhythm: filters.exRhythmUrlValue,
      exTags: filters.exTagsUrlValue,
      exMaterialKinds: filters.exMaterialKindsUrlValue,
      ordenar: view.ordenarUrlValue ?? UrlSyncParams.defaultOrdenar,
      itensPorPagina:
          view.itensPorPaginaUrlValue ?? UrlSyncParams.defaultItensPorPagina,
      pagina: view.paginaUrlValue ?? UrlSyncParams.defaultPagina,
    );

    // `?category=` (link antigo) já virou tags na hidratação e o normalizador
    // o ignora; params mortos também devem ser limpos da URL.
    final hasLegacyOrDeadParams = uri.queryParameters.keys.any(
      const {
        UrlSyncParams.category,
        'fonte',
        'materiais',
        'arranjo',
        'arranjoEspecial',
      }.contains,
    );
    if (!hasLegacyOrDeadParams && buildHomeLocationFromUri(uri) == target) {
      return;
    }
    _suppressSearchHydrationFromOwnUrlSync = true;
    // replaceState, não pushState: digitar não pode poluir o voltar (P4).
    goReplacingUrl(context, goRouter, target);
  }

  /// Re-hidrata (a leitura local pode ter sido o que falhou) e sincroniza.
  void _retryCatalog() {
    ref.invalidate(coldigomCatalogHydrationProvider);
    unawaited(ref.read(coldigomCatalogSyncProvider.notifier).sync());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(catalogIndexStatusProvider);
    final libraryMode = ref.watch(homeLibraryModeProvider);
    // Mantém o `recentlyOpenedProvider` com um observador vivo enquanto a
    // Home existe — sem reconstruir a Home inteira a cada material aberto.
    ref.listen(recentlyOpenedProvider, (_, _) {});

    ref.listen<String>(homeSearchUrlSyncQueryProvider, (_, _) {
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<CatalogFilterState>(catalogFiltersProvider, (_, _) {
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<bool>(homeLibraryModeProvider, (_, _) {
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<LibraryViewSettings>(libraryViewSettingsProvider, (
      previous,
      next,
    ) {
      if (libraryMode &&
          (previous?.page != next.page ||
              previous?.sortBy != next.sortBy ||
              previous?.itemsPerPage != next.itemsPerPage)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollResultsToTop();
        });
      }
      if (!_urlSyncEnabled) return;
      _syncUrlFromState();
    });

    ref.listen<int>(searchFocusRequestProvider, (_, _) => _focusSearchField());

    // Reconexão (C.8): volta a rede com o catálogo em erro ou a página
    // remota em erro → tenta de novo sozinho, sem esperar o usuário tocar em
    // «Tentar novamente» (spec §2.1). Qualquer `true` conta — na web o
    // connectivity_plus não emite valor inicial, e depois de um arranque
    // offline o primeiro `true` chega direto de loading. O gatilho é o
    // estado `failed`: no boot ele ainda é `loading`, então o primeiro
    // `true` nativo não sincroniza em dobro (e `sync()` deduplica).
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
    final horizontalPadding = screenWidth > 600 ? 24.0 : 16.0;
    final maxContentWidth = screenWidth >= kSidebarExpandedBreakpoint
        ? 1140.0
        : _maxContentWidth;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 16,
            ),
            child: CustomScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: SpotlightGuideTarget(
                    id: 'home-search-bar',
                    child: SearchBar(
                      key: ValueKey(_searchHydrationEpoch),
                      hintText: l10n.searchHint,
                      initialValue: _searchBarInitialValue,
                      focusNode: _searchFocusNode,
                      onQueryChanged: (value) {
                        if (value.trim().isNotEmpty &&
                            ref.read(homeLibraryModeProvider)) {
                          ref.read(homeLibraryModeProvider.notifier).set(false);
                        }
                        ref
                            .read(homeSearchQueryProvider.notifier)
                            .setQuery(value);
                      },
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 10)),
                SliverToBoxAdapter(
                  child: SpotlightGuideTarget(
                    id: 'home-filters-panel',
                    child: FiltersPanel(
                      initiallyExpanded:
                          widget._hasInitialFilters || _hadSavedFiltersAtMount,
                      libraryModeActive: libraryMode,
                      onToggleLibraryMode: _toggleLibraryMode,
                    ),
                  ),
                ),
                if (libraryMode) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  const SliverToBoxAdapter(child: LibraryViewControls()),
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
                if (libraryMode)
                  if (status != CatalogIndexStatus.loading)
                    const _LibraryModeResultsSliver()
                  else
                    const SliverToBoxAdapter(child: SizedBox.shrink())
                else
                  const HomeSearchResultsSliver(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryModeResultsSliver extends ConsumerWidget {
  const _LibraryModeResultsSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(libraryGroupResultsProvider);
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final card = switch (results.items[index]) {
            SingleEntry(:final group) => LouvorGroupCard(
              key: ValueKey('card-${group.groupId}'),
              group: group,
              highlightQuery: '',
            ),
            final ClusterEntry cluster => LouvorClusterCard(
              key: ValueKey('cluster-${cluster.praiseGroupId}'),
              entry: cluster,
              highlightQuery: '',
            ),
          };
          final paddedCard = Padding(
            padding: EdgeInsets.only(
              bottom: index < results.items.length - 1 ? 8 : 0,
            ),
            child: card,
          );
          if (index == 0) {
            return SpotlightGuideTarget(
              id: 'library-first-card',
              child: paddedCard,
            );
          }
          return paddedCard;
        },
        childCount: results.items.length,
      ),
    );
  }
}
