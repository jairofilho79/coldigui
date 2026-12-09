import 'package:coldigui/core/layout/breakpoints.dart';
import 'package:coldigui/features/catalog/domain/entities/catalog_list_entry.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/home_empty_state.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_cluster_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/search_freshness_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lista de resultados da Home — isolada da [SearchBar] para evitar rebuilds
/// do campo de busca quando a validação remota conclui.
///
/// Em larguras `>= kSidebarExpandedBreakpoint` (`1024 px`), renderiza os cards
/// em grid de **2 colunas** pareando entradas consecutivas sem altura fixa.
class HomeSearchResultsSliver extends ConsumerWidget {
  const HomeSearchResultsSliver({super.key});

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
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeSearchStateProvider);
    final newIds = state.newGroupIds;

    if (state.isEmptyQuery) {
      return SliverToBoxAdapter(child: HomeEmptyState(state: state));
    }

    final line = SearchFreshnessLine(
      freshness: state.freshness,
      newCount: state.newCount,
      onRetry: () => retryRemoteSearch(ref),
    );

    if (!state.hasResults) {
      return SliverToBoxAdapter(
        child: Column(
          children: [
            line,
            if (!state.remoteLoading) HomeEmptyState(state: state),
          ],
        ),
      );
    }

    final entries = state.entries;
    final useTwoColumns =
        MediaQuery.sizeOf(context).width >= kSidebarExpandedBreakpoint;

    if (!useTwoColumns) {
      return SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (index == 0) return line;
          return _buildEntry(entries[index - 1], newIds, state.query);
        }, childCount: entries.length + 1),
      );
    }

    final rowCount = (entries.length + 1) ~/ 2;
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index == 0) return line;
        final pairIndex = index - 1;
        final leftIndex = pairIndex * 2;
        final rightIndex = leftIndex + 1;
        final leftWidget = _buildEntry(
          entries[leftIndex],
          newIds,
          state.query,
        );
        final rightWidget = rightIndex < entries.length
            ? _buildEntry(entries[rightIndex], newIds, state.query)
            : const SizedBox.shrink();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: leftWidget),
            const SizedBox(width: 12),
            Expanded(child: rightWidget),
          ],
        );
      }, childCount: rowCount + 1),
    );
  }
}
