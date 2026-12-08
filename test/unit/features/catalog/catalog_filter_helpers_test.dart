import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/catalog/domain/entities/catalog_filter_options.dart';
import 'package:coldigui/features/catalog/domain/entities/material_kind_taxonomy.dart';
import 'package:coldigui/features/catalog/domain/utils/catalog_filter_helpers.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filter_match_count_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

void main() {
  group('CatalogFilterOptions counts', () {
    test('calcula contagens por tom, ritmo, tags (com ancestrais) e materiais', () {
      final options = CatalogFilterOptions.fromGroups([
        catalogGroup(
          praiseId: 'p1',
          name: 'Hino 1',
          tonality: 'G',
          rhythm: 'Básico',
          tags: const ['Coletânea 2027 · Corinhos', 'Coletânea 2027 · Clamor'],
          pdfKinds: const {'k-cifra': 'Cifra', 'k-part': 'Partitura'},
          audioKinds: const {'k-cifra': 'Cifra'},
        ),
        catalogGroup(
          praiseId: 'p2',
          name: 'Hino 2',
          tonality: 'G',
          rhythm: 'Balada',
          tags: const ['Coletânea 2027 · Corinhos'],
          pdfKinds: const {'k-cifra': 'Cifra'},
        ),
      ]);

      expect(options.tonalityCounts, {'G': 2});
      expect(options.rhythmCounts, {'Básico': 1, 'Balada': 1});
      // Pai conta cada louvor uma única vez, mesmo com duas subtags dele.
      expect(options.tagCounts['Coletânea 2027'], 2);
      expect(options.tagCounts['Coletânea 2027 · Corinhos'], 2);
      expect(options.tagCounts['Coletânea 2027 · Clamor'], 1);
      // Kind repetido em PDF e áudio no mesmo grupo conta uma vez por louvor.
      expect(options.materialKindCounts['k-cifra'], 2);
      expect(options.materialKindCounts['k-part'], 1);
    });
  });

  group('groupTonalitiesByBaseNote (T2)', () {
    test('agrupa pelas 7 notas musicais na ordem natural de variantes', () {
      final grouped = groupTonalitiesByBaseNote(
        const ['D#m', 'Dm', 'Db', 'D#', 'D', 'G', 'Gm', 'F#m', 'Bb'],
        selected: const {'Cm', 'Outro'},
      );

      expect(grouped.byNote.keys.toList(), kMusicalBaseNotes);
      expect(grouped.byNote['D'], ['D', 'Dm', 'Db', 'D#', 'D#m']);
      expect(grouped.byNote['C'], ['Cm']);
      expect(grouped.byNote['G'], ['G', 'Gm']);
      expect(grouped.byNote['F'], ['F#m']);
      expect(grouped.byNote['B'], ['Bb']);
      expect(grouped.others, ['Outro']);
    });
  });

  group('buildTagCollections (S1)', () {
    test('aninha subtags por raiz, ordena por volume e conta selecionadas', () {
      final options = CatalogFilterOptions(
        tags: const [
          'CIAs',
          'Coletânea 2027',
          'Coletânea 2027 · Clamor',
          'Coletânea 2027 · Corinhos',
        ],
        tagCounts: const {
          'CIAs': 257,
          'Coletânea 2027': 754,
          'Coletânea 2027 · Corinhos': 83,
          'Coletânea 2027 · Clamor': 56,
        },
      );

      final collections = buildTagCollections(
        options: options,
        selectedTags: const {'Coletânea 2027 · Corinhos'},
      );

      expect(collections.map((c) => c.rootTag).toList(), [
        'Coletânea 2027',
        'CIAs',
      ]);
      expect(collections.first.subtags.map((s) => s.label).toList(), [
        'Corinhos',
        'Clamor',
      ]);
      expect(collections.first.selectedSubtagCount, 1);
      expect(collections.last.hasSubtags, isFalse);
    });
  });

  group('buildMaterialShortcutOptions', () {
    const options = [
      CatalogKindOption(id: 'k-cifra', name: 'Cifra'),
      CatalogKindOption(id: 'k-part', name: 'Partitura'),
      CatalogKindOption(id: 'k-audio', name: 'Áudio'),
      CatalogKindOption(id: 'k-sax', name: 'Saxofone'),
    ];
    const counts = {
      'k-cifra': 2000,
      'k-part': 1000,
      'k-audio': 1500,
      'k-sax': 300,
    };

    test('prioriza Materiais Favoritos do usuário quando disponíveis', () {
      final res = buildMaterialShortcutOptions(
        options: options,
        counts: counts,
        favoriteRank: const {'k-sax': 0, 'k-part': 1, 'k-ausente': 2},
      );

      expect(res.isFromFavorites, isTrue);
      expect(res.items.map((o) => o.id).toList(), ['k-sax', 'k-part']);
    });

    test('usa Mais usados como fallback quando não há favoritos', () {
      final res = buildMaterialShortcutOptions(
        options: options,
        counts: counts,
        favoriteRank: const {},
        maxItems: 3,
      );

      expect(res.isFromFavorites, isFalse);
      expect(res.items.map((o) => o.id).toList(), [
        'k-cifra',
        'k-audio',
        'k-part',
      ]);
    });
  });

  group('splitPrimaryRhythms', () {
    test('mantém principais por frequência e promove selecionados raros', () {
      final available = [for (var i = 1; i <= 10; i++) 'Ritmo $i'];
      final counts = {for (var i = 1; i <= 10; i++) 'Ritmo $i': 100 - i * 5};

      final split = splitPrimaryRhythms(
        available: available,
        counts: counts,
        selected: const {'Ritmo 10'},
        primaryLimit: 4,
      );

      expect(split.primary, [
        'Ritmo 1',
        'Ritmo 2',
        'Ritmo 3',
        'Ritmo 4',
        'Ritmo 10',
      ]);
      expect(split.extra, [
        'Ritmo 5',
        'Ritmo 6',
        'Ritmo 7',
        'Ritmo 8',
        'Ritmo 9',
      ]);
    });
  });

  group('searchCatalogFilters', () {
    const options = CatalogFilterOptions(
      tonalities: ['D', 'Dm', 'G', 'F#m'],
      rhythms: ['Básico', 'Guarânia'],
      tags: ['Coletânea 2027', 'Coletânea 2027 · Corinhos', 'PES'],
      materialKinds: [
        CatalogKindOption(id: 'sax-alto', name: 'Saxofone alto'),
        CatalogKindOption(id: 'cifra', name: 'Cifra'),
      ],
    );
    final taxonomy = MaterialKindTaxonomy(
      classes: const [MaterialKindClass(id: 'metais', label: 'Metais')],
      kinds: const {
        'sax-alto': MaterialKindTaxon(
          name: 'Saxofone alto',
          classId: 'metais',
        ),
      },
    );

    test('encontra tons em português, tags sem acento, classes e ritmos', () {
      final toneSearch = searchCatalogFilters(
        query: 'ré menor',
        options: options,
        taxonomy: taxonomy,
        selected: CatalogFilterState.empty,
      );
      expect(toneSearch.tonalities, ['Dm']);

      final tagSearch = searchCatalogFilters(
        query: 'corinhos',
        options: options,
        taxonomy: taxonomy,
        selected: CatalogFilterState.empty,
      );
      expect(tagSearch.tags.map((t) => t.fullTag).toList(), [
        'Coletânea 2027 · Corinhos',
      ]);

      final classSearch = searchCatalogFilters(
        query: 'metais',
        options: options,
        taxonomy: taxonomy,
        selected: CatalogFilterState.empty,
      );
      expect(classSearch.materials.map((m) => m.option.id).toList(), [
        'sax-alto',
      ]);

      final rhythmSearch = searchCatalogFilters(
        query: 'guarania',
        options: options,
        taxonomy: taxonomy,
        selected: CatalogFilterState.empty,
      );
      expect(rhythmSearch.rhythms, ['Guarânia']);
    });
  });

  group('CatalogFiltersNotifier.toggleTagCollectionRoot & match count', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('substitui subtags selecionadas pela coleção raiz inteira e vice-versa', () async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(homeCatalogFiltersProvider.notifier);
      notifier.toggleTag('Coletânea 2027 · Corinhos');
      expect(container.read(homeCatalogFiltersProvider).tags, {
        'Coletânea 2027 · Corinhos',
      });

      notifier.toggleTagCollectionRoot('Coletânea 2027');
      expect(container.read(homeCatalogFiltersProvider).tags, {
        'Coletânea 2027',
      });

      notifier.toggleTagCollectionRoot('Coletânea 2027');
      expect(container.read(homeCatalogFiltersProvider).tags, isEmpty);
    });

    test('catalogFilterMatchCountProvider reflete contagem ao vivo na Home e Biblioteca', () async {
      final prefs = await SharedPreferences.getInstance();
      final index = catalogIndexOf([
        catalogGroup(
          praiseId: 'p1',
          name: 'Aleluia',
          tonality: 'G',
          tags: const ['PES'],
        ),
        catalogGroup(
          praiseId: 'p2',
          name: 'Glória',
          tonality: 'D',
          tags: const ['PES'],
        ),
        catalogGroup(
          praiseId: 'p3',
          name: 'Aleluia de Paz',
          tonality: 'G',
          tags: const ['CIAs'],
        ),
      ]);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          coldigomSearchIndexProvider.overrideWithValue(index),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(catalogFilterMatchCountProvider(CatalogFilterScope.home)),
        3,
      );

      container.read(homeCatalogFiltersProvider.notifier).toggleTonality('G');
      expect(
        container.read(catalogFilterMatchCountProvider(CatalogFilterScope.home)),
        2,
      );

      // Quando há texto digitado na Home, conta os resultados já filtrados pela busca.
      container
          .read(homeSearchDebouncedQueryProvider.notifier)
          .setImmediate('Paz');
      expect(
        container.read(catalogFilterMatchCountProvider(CatalogFilterScope.home)),
        1,
      );

      // Escopo da Biblioteca é independente.
      expect(
        container.read(
          catalogFilterMatchCountProvider(CatalogFilterScope.library),
        ),
        3,
      );
    });
  });
}
