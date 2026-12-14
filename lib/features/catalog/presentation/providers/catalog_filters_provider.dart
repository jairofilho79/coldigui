import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/providers/shared_prefs_provider.dart';
import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../../library/presentation/providers/library_view_settings_provider.dart';
import '../../domain/entities/catalog_filter_state.dart';
import '../../domain/utils/catalog_tag_hierarchy.dart';
import '../../domain/utils/material_kind_selection.dart';

// O objeto de valor mora no domínio; quem importava daqui continua a vê-lo.
export '../../domain/entities/catalog_filter_state.dart';

/// Filtros do catálogo — estado único para pesquisa e modo Biblioteca.
final catalogFiltersProvider =
    NotifierProvider<CatalogFiltersNotifier, CatalogFilterState>(
      CatalogFiltersNotifier.new,
    );

/// Seleção, persistência e hidratação da URL para os filtros do catálogo.
///
/// Mexer num filtro (toggle ou [clear]) volta a paginação à página 1 — o
/// conjunto de resultados mudou. Hidratar da URL não: a URL traz a página.
class CatalogFiltersNotifier extends Notifier<CatalogFilterState> {
  static const String _storageKey = StorageKeys.catalogFilters;

  @override
  CatalogFilterState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return CatalogFilterState.empty;

    CatalogFilterState? stored;
    try {
      stored = CatalogFilterState.fromPersistedJson(jsonDecode(raw));
    } on FormatException {
      stored = null;
    }
    if (stored == null) {
      // Formato antigo `{materials, arranjos}` (filtros que já não existem)
      // ou pref ilegível: descarta e apaga (spec §2.2).
      AppLogger.of('catalog').warn(
        'Filtros gravados em formato antigo ou inválido; descartados',
      );
      unawaited(prefs.remove(_storageKey));
      return CatalogFilterState.empty;
    }
    return stored;
  }

  /// Hidrata os filtros dos params da rota.
  ///
  /// Chamado no primeiro build mesmo sem params: sem nenhum param de filtro,
  /// mantém o estado atual (gravado) em vez de limpar. `category` é legado e
  /// soma-se a `tags` em vez de valer sozinho ([CatalogFilterState.fromUrl]);
  /// um link cujos params só convertem em nada (ex.: `category=Avulsos`, uma
  /// coleção sem seção) também mantém o estado gravado — só substitui os
  /// filtros quando o resultado da conversão não é vazio. Não grava.
  void hydrateFromUrl({
    String? tonality,
    String? rhythm,
    String? category,
    String? tags,
    String? materialKinds,
    String? exTonality,
    String? exRhythm,
    String? exTags,
    String? exMaterialKinds,
  }) {
    final fromUrl = CatalogFilterState.fromUrl(
      tonality: tonality,
      rhythm: rhythm,
      category: category,
      tags: tags,
      materialKinds: materialKinds,
      exTonality: exTonality,
      exRhythm: exRhythm,
      exTags: exTags,
      exMaterialKinds: exMaterialKinds,
    );
    if (fromUrl.isEmpty) return;
    state = fromUrl;
  }

  void toggleTonality(String value, {bool exclude = false}) {
    if (exclude) {
      final nextExcluded = _toggle(state.excludedTonalities, value);
      final nextIncluded = nextExcluded.contains(value)
          ? (Set<String>.from(state.tonalities)..remove(value))
          : state.tonalities;
      _apply(
        state.copyWith(
          tonalities: nextIncluded,
          excludedTonalities: nextExcluded,
        ),
      );
      return;
    }
    final nextIncluded = _toggle(state.tonalities, value);
    final nextExcluded = nextIncluded.contains(value)
        ? (Set<String>.from(state.excludedTonalities)..remove(value))
        : state.excludedTonalities;
    _apply(
      state.copyWith(
        tonalities: nextIncluded,
        excludedTonalities: nextExcluded,
      ),
    );
  }

  void toggleRhythm(String value, {bool exclude = false}) {
    if (exclude) {
      final nextExcluded = _toggle(state.excludedRhythms, value);
      final nextIncluded = nextExcluded.contains(value)
          ? (Set<String>.from(state.rhythms)..remove(value))
          : state.rhythms;
      _apply(
        state.copyWith(
          rhythms: nextIncluded,
          excludedRhythms: nextExcluded,
        ),
      );
      return;
    }
    final nextIncluded = _toggle(state.rhythms, value);
    final nextExcluded = nextIncluded.contains(value)
        ? (Set<String>.from(state.excludedRhythms)..remove(value))
        : state.excludedRhythms;
    _apply(
      state.copyWith(
        rhythms: nextIncluded,
        excludedRhythms: nextExcluded,
      ),
    );
  }

  /// Desmarcar uma tag desmarca também as subtags dela — senão ficariam
  /// ativas sem chip visível (as subtags só aparecem com o pai marcado).
  ///
  /// Exclusividade: incluir `name` remove apenas `name` exato de
  /// [CatalogFilterState.excludedTags] (preserva filhos ocultados); ocultar
  /// `name` remove `name` e descendentes de [CatalogFilterState.tags]
  /// (preserva ancestrais incluídos, ex.: `Incluir: Coletânea` + `Ocultar:
  /// Coletânea · Crianças`).
  void toggleTag(String name, {bool exclude = false}) {
    if (exclude) {
      final removing = state.excludedTags.contains(name);
      final nextExcluded = removing
          ? {
              for (final tag in state.excludedTags)
                if (!catalogTagMatches(tag, name)) tag,
            }
          : {...state.excludedTags, name};
      final nextIncluded = removing
          ? state.tags
          : {
              for (final tag in state.tags)
                if (!catalogTagMatches(tag, name)) tag,
            };
      _apply(state.copyWith(tags: nextIncluded, excludedTags: nextExcluded));
      return;
    }

    final removing = state.tags.contains(name);
    final nextIncluded = removing
        ? {
            for (final tag in state.tags)
              if (!catalogTagMatches(tag, name)) tag,
          }
        : {...state.tags, name};
    final nextExcluded = removing
        ? state.excludedTags
        : (Set<String>.from(state.excludedTags)..remove(name));
    _apply(state.copyWith(tags: nextIncluded, excludedTags: nextExcluded));
  }

  /// Seleciona ou desmarca uma coleção raiz inteira no drill-down (S1):
  /// - se a raiz já está marcada sem subtags refinando, desmarca a raiz;
  /// - se há subtags marcadas (ou nada marcado), substitui pelas
  ///   seleções fora dessa coleção + a raiz inteira.
  void toggleTagCollectionRoot(String rootTag, {bool exclude = false}) {
    if (exclude) {
      final hasRoot = state.excludedTags.contains(rootTag);
      final hasDescendants = state.excludedTags.any(
        (tag) => tag != rootTag && catalogTagMatches(tag, rootTag),
      );
      final withoutCollection = {
        for (final tag in state.excludedTags)
          if (!catalogTagMatches(tag, rootTag)) tag,
      };
      final addingRoot = !(hasRoot && !hasDescendants);
      final nextExcluded = addingRoot
          ? {...withoutCollection, rootTag}
          : withoutCollection;
      final nextIncluded = addingRoot
          ? {
              for (final tag in state.tags)
                if (!catalogTagMatches(tag, rootTag)) tag,
            }
          : state.tags;
      _apply(state.copyWith(tags: nextIncluded, excludedTags: nextExcluded));
      return;
    }

    final hasRoot = state.tags.contains(rootTag);
    final hasDescendants = state.tags.any(
      (tag) => tag != rootTag && catalogTagMatches(tag, rootTag),
    );
    final withoutCollection = {
      for (final tag in state.tags)
        if (!catalogTagMatches(tag, rootTag)) tag,
    };
    final addingRoot = !(hasRoot && !hasDescendants);
    final nextIncluded = addingRoot
        ? {...withoutCollection, rootTag}
        : withoutCollection;
    final nextExcluded = addingRoot
        ? (Set<String>.from(state.excludedTags)..remove(rootTag))
        : state.excludedTags;
    _apply(state.copyWith(tags: nextIncluded, excludedTags: nextExcluded));
  }

  /// Com a regra de família dos kinds (spec filtro-materiais §5.2).
  void toggleMaterialKind(String kindId, {bool exclude = false}) {
    final taxonomy = ref.read(coldigomKindTaxonomyProvider);
    if (exclude) {
      final nextExcluded = toggleMaterialKindSelection(
        state.excludedMaterialKindIds,
        kindId,
        taxonomy,
      );
      final added = nextExcluded.contains(kindId);
      final children = taxonomy.childrenOf(kindId);
      final nextIncluded = added
          ? {
              for (final id in state.materialKindIds)
                if (id != kindId && !children.contains(id)) id,
            }
          : state.materialKindIds;
      _apply(
        state.copyWith(
          materialKindIds: nextIncluded,
          excludedMaterialKindIds: nextExcluded,
        ),
      );
      return;
    }

    final nextIncluded = toggleMaterialKindSelection(
      state.materialKindIds,
      kindId,
      taxonomy,
    );
    final added = nextIncluded.contains(kindId);
    final nextExcluded = added
        ? (Set<String>.from(state.excludedMaterialKindIds)..remove(kindId))
        : state.excludedMaterialKindIds;
    _apply(
      state.copyWith(
        materialKindIds: nextIncluded,
        excludedMaterialKindIds: nextExcluded,
      ),
    );
  }

  /// Tira todos os filtros e apaga a pref.
  void clear() {
    state = CatalogFilterState.empty;
    unawaited(ref.read(sharedPreferencesProvider).remove(_storageKey));
    ref.read(libraryViewSettingsProvider.notifier).setPage(1);
  }

  void _apply(CatalogFilterState next) {
    state = next;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(_storageKey, jsonEncode(next.toPersistedJson())),
    );
    ref.read(libraryViewSettingsProvider.notifier).setPage(1);
  }

  CatalogFilterState? _backupBeforeTutorial;

  /// Aplica filtros de demonstração durante o tutorial sem persistir no disco.
  void setTutorialFilters(CatalogFilterState demoFilters) {
    _backupBeforeTutorial ??= state;
    state = demoFilters;
  }

  /// Restaura os filtros originais que estavam ativos antes do tutorial.
  void restoreTutorialFilters() {
    if (_backupBeforeTutorial != null) {
      state = _backupBeforeTutorial!;
      _backupBeforeTutorial = null;
    }
  }

  static Set<String> _toggle(Set<String> current, String value) {
    final next = Set<String>.from(current);
    if (!next.remove(value)) next.add(value);
    return next;
  }
}
