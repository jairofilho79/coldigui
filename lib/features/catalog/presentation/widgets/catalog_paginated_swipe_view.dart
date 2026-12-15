import 'dart:async';
import 'dart:math' as math;

import 'package:coldigui/features/catalog/domain/entities/catalog_list_entry.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_paginated_results_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_cluster_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card.dart';
import 'package:coldigui/features/library/presentation/providers/library_view_settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// Visualização paginada com swipe horizontal universal (`PageView.builder`)
/// para resultados da Pesquisa e do modo Biblioteca.
///
/// Sincroniza bidirecionalmente a página atual com
/// [libraryViewSettingsProvider]: arrastar horizontalmente atualiza `?pagina=N`,
/// enquanto mudanças externas (`‹ ›`, URL, filtros, ordenação ou
/// `itensPorPagina`) reposicionam o `PageController` sem loops de feedback.
///
/// Lista sempre em **uma coluna**, em qualquer largura. No mobile
/// (<600px) a tela inicial passa os controles de visualização/paginação em
/// [listHeader]: eles entram como primeiro item da lista da página 1 e
/// rolam junto com os cards (só a página 1 os exibe — as demais começam
/// direto nos cards; voltar à página 1 traz os controles de volta).
class CatalogPaginatedSwipeView extends ConsumerStatefulWidget {
  const CatalogPaginatedSwipeView({super.key, this.listHeader});

  /// Cabeçalho rolável (ordenação/paginação) exibido apenas na página 1.
  final Widget? listHeader;

  @override
  ConsumerState<CatalogPaginatedSwipeView> createState() =>
      _CatalogPaginatedSwipeViewState();
}

class _CatalogPaginatedSwipeViewState
    extends ConsumerState<CatalogPaginatedSwipeView> {
  late final PageController _pageController;
  String? _lastDatasetKey;
  int _lastPageIndex = 0;
  int? _programmaticTargetPage;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(homePaginatedResultsProvider);
    final totalPages = math.max(1, initial.paginated.totalPages);
    _lastPageIndex = (initial.paginated.page - 1).clamp(0, totalPages - 1);
    _lastDatasetKey = _datasetKey(initial);
    _pageController = PageController(initialPage: _lastPageIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _datasetKey(HomePaginatedResults data) {
    final firstId = data.allEntries.isEmpty
        ? ''
        : switch (data.allEntries.first) {
            SingleEntry(:final group) => group.groupId,
            ClusterEntry(:final praiseGroupId) => praiseGroupId,
          };
    return '${data.isLibraryMode}|${data.highlightQuery}|'
        '${data.paginated.itemsPerPage}|${data.allEntries.length}|$firstId';
  }

  void _syncControllerToState(HomePaginatedResults next) {
    final nextKey = _datasetKey(next);
    final totalPages = math.max(1, next.paginated.totalPages);
    final targetIndex = (next.paginated.page - 1).clamp(0, totalPages - 1);
    final datasetChanged = nextKey != _lastDatasetKey;
    _lastDatasetKey = nextKey;

    final currentIndex = _pageController.hasClients
        ? (_pageController.page?.round() ?? _lastPageIndex)
        : _lastPageIndex;

    if (!datasetChanged && targetIndex == currentIndex) {
      _lastPageIndex = targetIndex;
      return;
    }

    _lastPageIndex = targetIndex;
    final shouldJump = datasetChanged || (targetIndex - currentIndex).abs() > 1;
    if (shouldJump) {
      _programmaticTargetPage = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        if ((_pageController.page?.round() ?? -1) != targetIndex) {
          _pageController.jumpToPage(targetIndex);
        }
      });
      return;
    }

    _programmaticTargetPage = targetIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      unawaited(
        _pageController
            .animateToPage(
              targetIndex,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() {
              if (mounted && _programmaticTargetPage == targetIndex) {
                _programmaticTargetPage = null;
              }
            }),
      );
    });
  }

  void _handlePageChanged(int pageIndex) {
    if (_programmaticTargetPage != null) {
      if (pageIndex == _programmaticTargetPage) {
        _programmaticTargetPage = null;
      }
      return;
    }
    _lastPageIndex = pageIndex;
    final targetPage = pageIndex + 1;
    if (ref.read(libraryViewSettingsProvider).page != targetPage) {
      ref.read(libraryViewSettingsProvider.notifier).setPage(targetPage);
    }
  }

  Widget _buildEntry(
    CatalogListEntry entry,
    Set<String> newIds,
    String query,
  ) {
    return switch (entry) {
      SingleEntry(:final group) => LouvorGroupCard(
        key: ValueKey('card-${group.groupId}'),
        group: group,
        isNew: newIds.contains(group.groupId),
        highlightQuery: query,
      ),
      final ClusterEntry cluster => LouvorClusterCard(
        key: ValueKey('cluster-${cluster.praiseGroupId}'),
        entry: cluster,
        newGroupIds: newIds,
        highlightQuery: query,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<HomePaginatedResults>(
      homePaginatedResultsProvider,
      (_, next) => _syncControllerToState(next),
    );

    final results = ref.watch(homePaginatedResultsProvider);
    final allEntries = results.allEntries;
    if (allEntries.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalPages = math.max(1, results.paginated.totalPages);
    final itemsPerPage = results.paginated.itemsPerPage;
    final datasetKey = _datasetKey(results);
    return PageView.builder(
      controller: _pageController,
      itemCount: totalPages,
      physics: totalPages > 1
          ? const PageScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      onPageChanged: _handlePageChanged,
      itemBuilder: (context, pageIndex) {
        final start = pageIndex * itemsPerPage;
        final end = math.min(start + itemsPerPage, allEntries.length);
        final pageEntries = start < allEntries.length
            ? allEntries.sublist(start, end)
            : const <CatalogListEntry>[];
        // Mobile: controles roláveis só na página 1 (ver doc da classe).
        final header = pageIndex == 0 ? widget.listHeader : null;

        return ListView.builder(
          key: ValueKey('page-$pageIndex-$datasetKey'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: pageEntries.length + (header != null ? 1 : 0),
          itemBuilder: (context, index) {
            if (header != null && index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: header,
              );
            }
            final entryIndex = header != null ? index - 1 : index;
            final entryWidget = _buildEntry(
              pageEntries[entryIndex],
              results.newGroupIds,
              results.highlightQuery,
            );
            if (results.isLibraryMode && pageIndex == 0 && entryIndex == 0) {
              return SpotlightGuideTarget(
                id: 'library-first-card',
                child: entryWidget,
              );
            }
            return entryWidget;
          },
        );
      },
    );
  }
}
