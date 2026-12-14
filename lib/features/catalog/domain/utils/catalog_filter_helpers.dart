import '../../../../core/utils/louvor_search_tokens.dart';
import '../entities/catalog_filter_options.dart';
import '../entities/catalog_filter_state.dart';
import '../entities/material_kind_taxonomy.dart';
import 'catalog_tag_hierarchy.dart';

/// Ordem musical das 7 notas-base (T2 — seletor de tons em 1 linha).
const List<String> kMusicalBaseNotes = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];

const Map<String, String> _ptNoteAliases = {
  'do': 'c',
  're': 'd',
  'mi': 'e',
  'fa': 'f',
  'sol': 'g',
  'la': 'a',
  'si': 'b',
};

/// Extrai a nota-base musical (`C..B`) de uma cifra de tonalidade (`Dm` -> `D`,
/// `F#m` -> `F`, `Bb` -> `B`). Retorna `null` para valores fora desse padrão.
String? musicalBaseNoteOf(String tonality) {
  final trimmed = tonality.trim();
  if (trimmed.isEmpty) return null;
  final first = trimmed[0].toUpperCase();
  return kMusicalBaseNotes.contains(first) ? first : null;
}

/// Agrupa as tonalidades (disponíveis + selecionadas) pelas 7 notas-base em
/// ordem musical, ordenando as variantes de cada nota de forma natural:
/// natural maior, natural menor, bemol maior, bemol menor, sustenido maior,
/// sustenido menor.
({Map<String, List<String>> byNote, List<String> others})
groupTonalitiesByBaseNote(
  Iterable<String> available, {
  Set<String> selected = const {},
}) {
  final all = <String>{...available, ...selected};
  final byNote = <String, List<String>>{
    for (final note in kMusicalBaseNotes) note: <String>[],
  };
  final others = <String>[];

  for (final tone in all) {
    final trimmed = tone.trim();
    if (trimmed.isEmpty) continue;
    final base = musicalBaseNoteOf(trimmed);
    if (base == null) {
      others.add(trimmed);
    } else {
      byNote[base]!.add(trimmed);
    }
  }

  final Map<String, String> normCache = {};
  String normOf(String s) =>
      normCache[s] ??= LouvorSearchTokens.normalize(s);
  int compareLabels(String a, String b) {
    final byNormalized = normOf(a).compareTo(normOf(b));
    return byNormalized != 0 ? byNormalized : a.compareTo(b);
  }

  for (final variants in byNote.values) {
    variants.sort((a, b) {
      final byRank = _tonalityVariantRank(a).compareTo(_tonalityVariantRank(b));
      return byRank != 0 ? byRank : compareLabels(a, b);
    });
  }
  others.sort(compareLabels);

  return (byNote: byNote, others: others);
}

int _tonalityVariantRank(String tone) {
  final rest = tone.trim().substring(1);
  return switch (rest) {
    '' => 0,
    'm' => 1,
    'b' => 2,
    'bm' => 3,
    '#' => 4,
    '#m' => 5,
    _ => 6,
  };
}

/// Separa os ritmos entre principais (mais frequentes + já selecionados) e
/// secundários (recolhidos atrás de "Ver mais").
({List<String> primary, List<String> extra}) splitPrimaryRhythms({
  required List<String> available,
  required Map<String, int> counts,
  required Set<String> selected,
  int primaryLimit = 8,
}) {
  final normCache = <String, String>{};
  String normOf(String s) =>
      normCache[s] ??= LouvorSearchTokens.normalize(s);
  final all = <String>{...available, ...selected}.toList()
    ..sort((a, b) {
      final byCount = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      if (byCount != 0) return byCount;
      final byNorm = normOf(a).compareTo(normOf(b));
      return byNorm != 0 ? byNorm : a.compareTo(b);
    });

  if (all.length <= primaryLimit) {
    return (primary: all, extra: const []);
  }

  final primary = <String>[];
  final extra = <String>[];
  for (final rhythm in all) {
    if (selected.contains(rhythm) || primary.length < primaryLimit) {
      primary.add(rhythm);
    } else {
      extra.add(rhythm);
    }
  }
  return (primary: primary, extra: extra);
}

/// Coleção raiz de tags com suas subtags imediatas (S1 — drill-down).
class TagCollectionGroup {
  const TagCollectionGroup({
    required this.rootTag,
    required this.count,
    required this.subtags,
    required this.selectedSubtagCount,
    this.excludedSubtagCount = 0,
  });

  final String rootTag;
  final int count;
  final List<TagSubitem> subtags;
  final int selectedSubtagCount;
  final int excludedSubtagCount;

  bool get hasSubtags => subtags.isNotEmpty;
}

class TagSubitem {
  const TagSubitem({
    required this.fullTag,
    required this.label,
    required this.count,
  });

  final String fullTag;
  final String label;
  final int count;
}

/// Constrói a lista de coleções raiz de tags e suas subtags aninhadas.
///
/// Mantém visível qualquer tag/subtag selecionada mesmo que não esteja no
/// índice local (ex.: preferência ou URL antiga).
List<TagCollectionGroup> buildTagCollections({
  required CatalogFilterOptions options,
  required Set<String> selectedTags,
  Set<String> excludedTags = const {},
}) {
  final allTags = <String>{...options.tags};
  for (final selected in selectedTags) {
    allTags.addAll(catalogTagWithAncestors(selected));
  }
  for (final excluded in excludedTags) {
    allTags.addAll(catalogTagWithAncestors(excluded));
  }

  final roots = <String>[];
  final childrenByRoot = <String, List<String>>{};

  for (final tag in allTags) {
    final parent = catalogTagParent(tag);
    if (parent == null) {
      roots.add(tag);
    } else {
      final root = catalogTagWithAncestors(tag).first;
      childrenByRoot.putIfAbsent(root, () => <String>[]).add(tag);
    }
  }

  final normCache = <String, String>{};
  String normOf(String s) =>
      normCache[s] ??= LouvorSearchTokens.normalize(s);
  int compareLabels(String a, String b) {
    final byNorm = normOf(a).compareTo(normOf(b));
    return byNorm != 0 ? byNorm : a.compareTo(b);
  }

  roots.sort((a, b) {
    final byCount = (options.tagCounts[b] ?? 0).compareTo(
      options.tagCounts[a] ?? 0,
    );
    return byCount != 0 ? byCount : compareLabels(a, b);
  });

  return [
    for (final root in roots)
      () {
        final rawKids = childrenByRoot[root] ?? const <String>[];
        final kids = [
          for (final fullTag in rawKids)
            TagSubitem(
              fullTag: fullTag,
              label: _subtagDisplayLabel(root, fullTag),
              count: options.tagCounts[fullTag] ?? 0,
            ),
        ]..sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          return byCount != 0 ? byCount : compareLabels(a.label, b.label);
        });
        final selectedSubtagCount = kids
            .where((k) => selectedTags.contains(k.fullTag))
            .length;
        final excludedSubtagCount = kids
            .where((k) => excludedTags.contains(k.fullTag))
            .length;
        return TagCollectionGroup(
          rootTag: root,
          count: options.tagCounts[root] ?? 0,
          subtags: kids,
          selectedSubtagCount: selectedSubtagCount,
          excludedSubtagCount: excludedSubtagCount,
        );
      }(),
  ];
}

String _subtagDisplayLabel(String root, String fullTag) {
  final prefix = '$root$catalogTagHierarchySeparator';
  if (fullTag.startsWith(prefix)) {
    return fullTag.substring(prefix.length);
  }
  return catalogTagLeaf(fullTag);
}

/// Atalhos de materiais no topo do sheet: usa os Materiais Favoritos da conta
/// quando disponíveis no catálogo; caso contrário, cai nos mais usados.
({bool isFromFavorites, List<CatalogKindOption> items})
buildMaterialShortcutOptions({
  required List<CatalogKindOption> options,
  required Map<String, int> counts,
  required Map<String, int> favoriteRank,
  int maxItems = 6,
}) {
  if (options.isEmpty) {
    return (isFromFavorites: false, items: const []);
  }

  final byId = {for (final option in options) option.id: option};
  if (favoriteRank.isNotEmpty) {
    final favEntries = [
      for (final entry in favoriteRank.entries)
        if (byId.containsKey(entry.key)) entry,
    ]..sort((a, b) => a.value.compareTo(b.value));

    if (favEntries.isNotEmpty) {
      return (
        isFromFavorites: true,
        items: [for (final entry in favEntries.take(maxItems)) byId[entry.key]!],
      );
    }
  }

  final normCache = <String, String>{};
  String normOf(String s) =>
      normCache[s] ??= LouvorSearchTokens.normalize(s);
  final popular = List<CatalogKindOption>.from(options)
    ..sort((a, b) {
      final byCount = (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0);
      if (byCount != 0) return byCount;
      final byNorm = normOf(a.name).compareTo(normOf(b.name));
      return byNorm != 0 ? byNorm : a.name.compareTo(b.name);
    });

  return (isFromFavorites: false, items: popular.take(maxItems).toList());
}

/// Resultado estruturado da busca universal dentro do sheet de filtros.
class FilterUniversalSearchResults {
  const FilterUniversalSearchResults({
    this.tonalities = const [],
    this.tags = const [],
    this.materials = const [],
    this.rhythms = const [],
  });

  static const empty = FilterUniversalSearchResults();

  final List<String> tonalities;
  final List<TagSearchHit> tags;
  final List<MaterialSearchHit> materials;
  final List<String> rhythms;

  bool get isEmpty =>
      tonalities.isEmpty &&
      tags.isEmpty &&
      materials.isEmpty &&
      rhythms.isEmpty;
}

class TagSearchHit {
  const TagSearchHit({
    required this.fullTag,
    required this.label,
    required this.parent,
    required this.count,
  });

  final String fullTag;
  final String label;
  final String? parent;
  final int count;
}

class MaterialSearchHit {
  const MaterialSearchHit({
    required this.option,
    required this.classLabel,
    required this.count,
  });

  final CatalogKindOption option;
  final String? classLabel;
  final int count;
}

/// Busca universal em todas as dimensões de filtro (tom, tags/subtags,
/// materiais/classes e ritmos), normalizando acentos e caixa.
FilterUniversalSearchResults searchCatalogFilters({
  required String query,
  required CatalogFilterOptions options,
  required MaterialKindTaxonomy taxonomy,
  required CatalogFilterState selected,
}) {
  final rawTrimmed = query.trim();
  if (rawTrimmed.isEmpty) return FilterUniversalSearchResults.empty;
  final normalized = LouvorSearchTokens.normalize(rawTrimmed);
  final rawLower = rawTrimmed.toLowerCase();

  final normCache = <String, String>{};
  String normOf(String s) =>
      normCache[s] ??= LouvorSearchTokens.normalize(s);
  int compareLabels(String a, String b) {
    final byNorm = normOf(a).compareTo(normOf(b));
    return byNorm != 0 ? byNorm : a.compareTo(b);
  }

  final queryTokens = normalized
      .split(_whitespaceRegex)
      .where((t) => t.isNotEmpty)
      .toList(growable: false);

  // 1. Tons (suporta cifra exata/parcial como "f#m", "bb" e nome em PT como "sol")
  final allTones = <String>{
    ...options.tonalities,
    ...selected.tonalities,
    ...selected.excludedTonalities,
  };
  final matchedTones = [
    for (final tone in allTones)
      if (_matchesTonalityQuery(tone, rawLower, queryTokens)) tone,
  ]..sort(compareLabels);

  // 2. Tags e Subtags (busca tanto na raiz quanto nas folhas)
  final allTags = <String>{
    ...options.tags,
    ...selected.tags,
    ...selected.excludedTags,
  };
  final leafMatches = <String, bool>{};
  final matchedTags = <TagSearchHit>[];
  for (final tag in allTags) {
    if (normOf(tag).contains(normalized)) {
      final leaf = catalogTagLeaf(tag);
      leafMatches[tag] = normOf(leaf).contains(normalized);
      matchedTags.add(
        TagSearchHit(
          fullTag: tag,
          label: leaf,
          parent: catalogTagParent(tag),
          count: options.tagCounts[tag] ?? 0,
        ),
      );
    }
  }
  matchedTags.sort((a, b) {
    final aLeaf = leafMatches[a.fullTag] ?? false;
    final bLeaf = leafMatches[b.fullTag] ?? false;
    if (aLeaf != bLeaf) return aLeaf ? -1 : 1;
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : compareLabels(a.fullTag, b.fullTag);
  });

  // 3. Materiais (busca por nome, classe e pai)
  final classLabels = {for (final c in taxonomy.classes) c.id: c.label};
  final byId = <String, CatalogKindOption>{
    for (final o in options.materialKinds) o.id: o,
  };
  for (final id in {
    ...selected.materialKindIds,
    ...selected.excludedMaterialKindIds,
  }) {
    byId.putIfAbsent(
      id,
      () => CatalogKindOption(id: id, name: taxonomy.kinds[id]?.name ?? id),
    );
  }
  final nameMatches = <String, bool>{};
  final matchedMaterials = <MaterialSearchHit>[];
  for (final option in byId.values) {
    final taxon = taxonomy.kinds[option.id];
    final classLabel = taxon?.classId != null
        ? classLabels[taxon!.classId]
        : null;
    final parentName = taxon?.parentId != null
        ? (byId[taxon!.parentId]?.name ?? taxonomy.kinds[taxon.parentId]?.name)
        : null;
    final normName = normOf(option.name);
    final haystack = [
      normName,
      if (classLabel != null) normOf(classLabel),
      if (parentName != null) normOf(parentName),
    ].join(' ');

    if (haystack.contains(normalized)) {
      nameMatches[option.id] = normName.contains(normalized);
      matchedMaterials.add(
        MaterialSearchHit(
          option: option,
          classLabel: classLabel,
          count: options.materialKindCounts[option.id] ?? 0,
        ),
      );
    }
  }
  matchedMaterials.sort((a, b) {
    final aName = nameMatches[a.option.id] ?? false;
    final bName = nameMatches[b.option.id] ?? false;
    if (aName != bName) return aName ? -1 : 1;
    final byCount = b.count.compareTo(a.count);
    return byCount != 0
        ? byCount
        : compareLabels(a.option.name, b.option.name);
  });

  // 4. Ritmos
  final allRhythms = <String>{
    ...options.rhythms,
    ...selected.rhythms,
    ...selected.excludedRhythms,
  };
  final matchedRhythms = [
    for (final rhythm in allRhythms)
      if (normOf(rhythm).contains(normalized)) rhythm,
  ]..sort((a, b) {
    final byCount = (options.rhythmCounts[b] ?? 0).compareTo(
      options.rhythmCounts[a] ?? 0,
    );
    return byCount != 0 ? byCount : compareLabels(a, b);
  });

  return FilterUniversalSearchResults(
    tonalities: matchedTones,
    tags: matchedTags,
    materials: matchedMaterials,
    rhythms: matchedRhythms,
  );
}

final RegExp _whitespaceRegex = RegExp(r'\s+');

bool _matchesTonalityQuery(
  String tonality,
  String rawLower,
  List<String> tokens,
) {
  final toneLower = tonality.trim().toLowerCase();
  if (toneLower.contains(rawLower)) return true;

  // Suporta busca em português ("sol", "re menor", "si bemol", "fa sustenido")
  if (tokens.isEmpty) return false;
  final mappedNote = _ptNoteAliases[tokens.first];
  if (mappedNote == null) return false;
  if (!toneLower.startsWith(mappedNote)) return false;

  final wantsMinor = tokens.any((t) => t == 'menor' || t == 'm');
  final wantsSharp = tokens.any((t) => t == 'sustenido' || t == '#');
  final wantsFlat = tokens.any((t) => t == 'bemol' || t == 'b');
  if (wantsMinor && !toneLower.endsWith('m')) return false;
  if (wantsSharp && !toneLower.contains('#')) return false;
  if (wantsFlat && !toneLower.contains('b')) return false;
  return true;
}
