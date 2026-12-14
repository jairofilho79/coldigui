import '../entities/catalog_filter_state.dart';
import '../entities/louvor_group.dart';
import '../entities/material_kind_taxonomy.dart';
import '../utils/catalog_tag_hierarchy.dart';
import '../utils/material_kind_selection.dart';

/// Predicado único dos filtros do catálogo (spec fim-fonte §2.2) — usado
/// pela /biblioteca, pela busca local e pelos «novos» da busca remota.
///
/// - Tom, ritmo: o valor do praise (`coldigomMeta`, aparado) está no
///   conjunto `Incluir` (OU) e não está no conjunto `Ocultar` (NOT ANY).
///   A seção da Coletânea é tag (`Coletânea · <seção>`), não categoria
///   (spec seções-coletânea §4.1).
/// - Tags: alguma tag do praise é uma selecionada em `Incluir` ou filha dela
///   ([catalogTagMatches]: `PES` apanha `PES · 9.2026`) e nenhuma tag casa
///   com `Ocultar`. Subtag selecionada junto com o pai refina o pai
///   ([catalogTagsRefined]).
/// - Tipo de material: algum material do grupo tem um `materialKindId` da
///   seleção efetiva `Incluir` e nenhum tem da seleção efetiva `Ocultar` —
///   pai expande nos filhos, pai + filho vale pelo filho
///   ([effectiveMaterialKindIds]).
/// - Entre filtros, E; filtro vazio não restringe. Um grupo sem
///   `coldigomMeta` não passa se houver filtros `Incluir` de tom/ritmo/tags,
///   mas passa quando houver apenas filtros `Ocultar` de tom/ritmo/tags.
///
/// [effectiveKindIds] / [effectiveExcludedKindIds] e [precomputedRefinedTags] /
/// [precomputedExcludedTags] são pré-computações opcionais para evitar trabalho
/// repetido em laços sobre todos os ~2.063 grupos do índice.
bool matchesCatalogFilters(
  LouvorGroup group,
  CatalogFilterState filters, {
  MaterialKindTaxonomy? kindTaxonomy,
  Set<String>? effectiveKindIds,
  Set<String>? precomputedRefinedTags,
  Set<String>? effectiveExcludedKindIds,
  Set<String>? precomputedExcludedTags,
}) {
  if (filters.isEmpty) return true;
  final meta = group.coldigomMeta;
  if (filters.tonalities.isNotEmpty &&
      (meta == null || !filters.tonalities.contains(meta.tonality.trim()))) {
    return false;
  }
  if (filters.excludedTonalities.isNotEmpty &&
      meta != null &&
      filters.excludedTonalities.contains(meta.tonality.trim())) {
    return false;
  }
  if (filters.rhythms.isNotEmpty &&
      (meta == null || !filters.rhythms.contains(meta.rhythm.trim()))) {
    return false;
  }
  if (filters.excludedRhythms.isNotEmpty &&
      meta != null &&
      filters.excludedRhythms.contains(meta.rhythm.trim())) {
    return false;
  }
  if (filters.tags.isNotEmpty &&
      (meta == null ||
          !_hasSelectedTag(
            meta.tagNames,
            precomputedRefinedTags ?? catalogTagsRefined(filters.tags),
          ))) {
    return false;
  }
  if (filters.excludedTags.isNotEmpty &&
      meta != null &&
      _hasSelectedTag(
        meta.tagNames,
        precomputedExcludedTags ?? catalogTagsRefined(filters.excludedTags),
      )) {
    return false;
  }
  if (filters.materialKindIds.isNotEmpty &&
      !_hasSelectedKind(
        group,
        effectiveKindIds ??
            effectiveMaterialKindIds(
              filters.materialKindIds,
              kindTaxonomy ?? MaterialKindTaxonomy.empty,
            ),
      )) {
    return false;
  }
  if (filters.excludedMaterialKindIds.isNotEmpty &&
      _hasSelectedKind(
        group,
        effectiveExcludedKindIds ??
            effectiveMaterialKindIds(
              filters.excludedMaterialKindIds,
              kindTaxonomy ?? MaterialKindTaxonomy.empty,
            ),
      )) {
    return false;
  }
  return true;
}

bool _hasSelectedTag(List<String> tagNames, Set<String> selected) {
  for (final raw in tagNames) {
    final tag = raw.trim();
    for (final wanted in selected) {
      if (catalogTagMatches(tag, wanted)) return true;
    }
  }
  return false;
}

/// Sem montar `group.materials` (lista nova a cada chamada): 2063 grupos por
/// tecla/filtro.
bool _hasSelectedKind(LouvorGroup group, Set<String> kinds) {
  for (final section in group.sections) {
    for (final entry in section.materials) {
      final kind = entry.louvor.materialKindId;
      if (kind != null && kinds.contains(kind)) return true;
    }
  }
  for (final material in group.extras) {
    final kind = material.materialKindId;
    if (kind != null && kinds.contains(kind)) return true;
  }
  return false;
}
