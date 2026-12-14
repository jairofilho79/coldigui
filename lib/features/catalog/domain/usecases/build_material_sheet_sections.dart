import '../../../../core/utils/louvor_search_tokens.dart';
import '../entities/material_kind_taxonomy.dart';

/// Identificador reservado da seção destacada «★ Favoritos» no sheet.
const kFavoritesSheetClassId = '__favorites__';

/// Seção de materiais agrupados por classe no sheet de materiais.
class MaterialSheetClassSection<T> {
  const MaterialSheetClassSection({
    required this.classId,
    required this.label,
    required this.items,
    this.isFavorites = false,
  });

  /// `null` = «Outros» (kind sem classe ou fora das classes conhecidas);
  /// [kFavoritesSheetClassId] = seção de favoritos no topo.
  final String? classId;

  /// Rótulo da seção (ex.: "Favoritos", "Metais", "Regência e geral", "Outros").
  final String? label;

  /// Materiais pertencentes a esta seção.
  final List<T> items;

  /// `true` quando representa a seção destacada de favoritos no topo do sheet.
  final bool isFavorites;
}

/// Agrupa [items] com seção destacada de favoritos no topo (quando [rank]
/// casa algum item) seguida pelas classes da taxonomia ([MaterialKindTaxonomy]).
///
/// - Devolve vazio (`[]`) quando `items.isEmpty`, ou quando nenhum item está em
///   [rank] e `taxonomy.classes.isEmpty` / nenhum item tem classe conhecida (o
///   chamador mantém o fallback para seções legadas ou lista corrida).
/// - Favoritos sobem para uma seção única no índice `0` (`isFavorites: true`),
///   ordenados por [rank] crescente, ordem taxonômica, rótulo e entrada, sem
///   duplicação nas classes abaixo.
/// - Classes que ficaram vazias após a extração dos favoritos são omitidas.
/// - Classes restantes seguem a ordem de `taxonomy.classes`, com «Outros» por
///   último; se `taxonomy.classes.isEmpty` mas houver favoritos, os itens
///   restantes vão em «Outros» sem serem perdidos.
List<MaterialSheetClassSection<T>> buildMaterialSheetSections<T>({
  required List<T> items,
  required String? Function(T item) kindIdOf,
  required MaterialKindTaxonomy taxonomy,
  Map<String, int> rank = const {},
  String? favoritesLabel,
  String? otherLabel,
  String Function(T item)? labelOf,
}) {
  if (items.isEmpty) return const [];

  int compareItems(T a, T b) {
    final kindA = kindIdOf(a);
    final kindB = kindIdOf(b);
    final taxonA = kindA != null ? taxonomy.kinds[kindA] : null;
    final taxonB = kindB != null ? taxonomy.kinds[kindB] : null;
    final parentA = kindA != null ? taxonomy.parentOf(kindA) : null;
    final parentB = kindB != null ? taxonomy.parentOf(kindB) : null;

    final orderA = taxonA?.order ??
        (parentA != null ? taxonomy.kinds[parentA]?.order : null) ??
        (1 << 30);
    final orderB = taxonB?.order ??
        (parentB != null ? taxonomy.kinds[parentB]?.order : null) ??
        (1 << 30);

    final byOrder = orderA.compareTo(orderB);
    if (byOrder != 0) return byOrder;

    if (labelOf != null) {
      final nameA = labelOf(a);
      final nameB = labelOf(b);
      final byNormalized = LouvorSearchTokens.normalize(nameA)
          .compareTo(LouvorSearchTokens.normalize(nameB));
      if (byNormalized != 0) return byNormalized;
      return nameA.compareTo(nameB);
    }
    return 0;
  }

  final favoriteEntries = <(int, int, T)>[];
  final remainingEntries = <(int, T)>[];

  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    final kindId = kindIdOf(item);
    final rankPos = kindId != null ? rank[kindId] : null;
    if (rankPos != null) {
      favoriteEntries.add((rankPos, i, item));
    } else {
      remainingEntries.add((i, item));
    }
  }

  if (favoriteEntries.isEmpty && taxonomy.classes.isEmpty) {
    return const [];
  }

  favoriteEntries.sort((a, b) {
    final byRank = a.$1.compareTo(b.$1);
    if (byRank != 0) return byRank;
    final byItem = compareItems(a.$3, b.$3);
    if (byItem != 0) return byItem;
    return a.$2.compareTo(b.$2);
  });

  final knownClasses = {for (final c in taxonomy.classes) c.id: c.label};
  final byClass = <String?, List<(int, T)>>{};
  var hasAnyKnownClass = false;

  if (taxonomy.classes.isNotEmpty) {
    for (final entry in remainingEntries) {
      final kindId = kindIdOf(entry.$2);
      String? classId;
      if (kindId != null) {
        final taxon = taxonomy.kinds[kindId];
        final parentId = taxonomy.parentOf(kindId);
        classId = taxon?.classId ??
            (parentId != null ? taxonomy.kinds[parentId]?.classId : null);
      }
      if (classId != null && knownClasses.containsKey(classId)) {
        hasAnyKnownClass = true;
        byClass.putIfAbsent(classId, () => []).add(entry);
      } else {
        byClass.putIfAbsent(null, () => []).add(entry);
      }
    }

    if (favoriteEntries.isEmpty && !hasAnyKnownClass) {
      return const [];
    }
  }

  List<T> sortSectionEntries(List<(int, T)> entries) {
    entries.sort((a, b) {
      final byItem = compareItems(a.$2, b.$2);
      if (byItem != 0) return byItem;
      return a.$1.compareTo(b.$1);
    });
    return [for (final entry in entries) entry.$2];
  }

  final sections = <MaterialSheetClassSection<T>>[];

  if (favoriteEntries.isNotEmpty) {
    sections.add(
      MaterialSheetClassSection(
        classId: kFavoritesSheetClassId,
        label: favoritesLabel ?? 'Favoritos',
        items: [for (final entry in favoriteEntries) entry.$3],
        isFavorites: true,
      ),
    );
  }

  if (taxonomy.classes.isNotEmpty) {
    for (final c in taxonomy.classes) {
      final classItems = byClass[c.id];
      if (classItems != null && classItems.isNotEmpty) {
        sections.add(
          MaterialSheetClassSection(
            classId: c.id,
            label: c.label,
            items: sortSectionEntries(classItems),
          ),
        );
      }
    }

    final otherItems = byClass[null];
    if (otherItems != null && otherItems.isNotEmpty) {
      sections.add(
        MaterialSheetClassSection(
          classId: null,
          label: otherLabel ?? 'Outros',
          items: sortSectionEntries(otherItems),
        ),
      );
    }
  } else if (remainingEntries.isNotEmpty) {
    sections.add(
      MaterialSheetClassSection(
        classId: null,
        label: otherLabel ?? 'Outros',
        items: [for (final entry in remainingEntries) entry.$2],
      ),
    );
  }

  return sections;
}
