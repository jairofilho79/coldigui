import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../domain/usecases/matches_catalog_filters.dart';
import '../../domain/utils/catalog_tag_hierarchy.dart';
import '../../domain/utils/material_kind_selection.dart';
import 'catalog_filters_provider.dart';
import 'home_search_provider.dart';

/// Contagem ao vivo de louvores que correspondem aos filtros atuais.
///
/// Quando há texto digitado na Home, conta os resultados já filtrados da busca
/// local; sem texto digitado, conta sobre todo o índice local para feedback
/// imediato no botão "Ver N louvores" do sheet e no atalho da Home vazia.
final catalogFilterMatchCountProvider = Provider<int>((ref) {
  final query = ref.watch(homeSearchDebouncedQueryProvider);
  if (query.trim().isNotEmpty) {
    return ref.watch(homeLocalSearchProvider).length;
  }

  final index = ref.watch(coldigomSearchIndexProvider);
  if (index.isEmpty) return 0;
  final filters = ref.watch(catalogFiltersProvider);
  if (filters.isEmpty) return index.groups.length;

  final taxonomy = ref.watch(coldigomKindTaxonomyProvider);
  final effectiveKindIds = filters.materialKindIds.isEmpty
      ? const <String>{}
      : effectiveMaterialKindIds(filters.materialKindIds, taxonomy);
  final refinedTags = filters.tags.isEmpty
      ? const <String>{}
      : catalogTagsRefined(filters.tags);
  final effectiveExcludedKindIds = filters.excludedMaterialKindIds.isEmpty
      ? const <String>{}
      : effectiveMaterialKindIds(filters.excludedMaterialKindIds, taxonomy);
  final excludedTags = filters.excludedTags.isEmpty
      ? const <String>{}
      : catalogTagsRefined(filters.excludedTags);
  var count = 0;
  for (final group in index.groups) {
    if (matchesCatalogFilters(
      group,
      filters,
      effectiveKindIds: effectiveKindIds,
      precomputedRefinedTags: refinedTags,
      effectiveExcludedKindIds: effectiveExcludedKindIds,
      precomputedExcludedTags: excludedTags,
    )) {
      count++;
    }
  }
  return count;
});
