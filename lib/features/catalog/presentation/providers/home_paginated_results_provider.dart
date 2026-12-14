import 'package:coldigui/features/catalog/domain/entities/catalog_list_entry.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_library_mode_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/library/data/providers/library_providers.dart';
import 'package:coldigui/features/library/domain/entities/paginated_catalog_entries.dart';
import 'package:coldigui/features/library/presentation/providers/library_group_results_provider.dart';
import 'package:coldigui/features/library/presentation/providers/library_view_settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Resultados unificados e paginados exibidos na [HomeScreen], tanto para o
/// modo Biblioteca quanto para a busca textual.
class HomePaginatedResults {
  const HomePaginatedResults({
    required this.allEntries,
    required this.paginated,
    required this.newGroupIds,
    required this.highlightQuery,
    required this.isLibraryMode,
  });

  final List<CatalogListEntry> allEntries;
  final PaginatedCatalogEntries paginated;
  final Set<String> newGroupIds;
  final String highlightQuery;
  final bool isLibraryMode;
}

/// Fornece a lista completa filtrada/ordenada, a fatia da página atual e os
/// metadados de destaque conforme o modo ativo (`Biblioteca` ou busca textual).
final homePaginatedResultsProvider = Provider<HomePaginatedResults>((ref) {
  final isLibraryMode = ref.watch(homeLibraryModeProvider);
  final view = ref.watch(libraryViewSettingsProvider);
  final paginate = ref.watch(paginateCatalogEntriesProvider);

  if (isLibraryMode) {
    final allEntries = ref.watch(libraryEntriesProvider);
    final paginated = paginate(
      allEntries,
      page: view.page,
      itemsPerPage: view.itemsPerPage,
    );
    return HomePaginatedResults(
      allEntries: allEntries,
      paginated: paginated,
      newGroupIds: const {},
      highlightQuery: '',
      isLibraryMode: true,
    );
  }

  final searchState = ref.watch(homeSearchStateProvider);
  final allEntries = searchState.isEmptyQuery
      ? const <CatalogListEntry>[]
      : searchState.entries;
  final paginated = paginate(
    allEntries,
    page: view.page,
    itemsPerPage: view.itemsPerPage,
  );
  return HomePaginatedResults(
    allEntries: allEntries,
    paginated: paginated,
    newGroupIds: searchState.newGroupIds,
    highlightQuery: searchState.query,
    isLibraryMode: false,
  );
});
