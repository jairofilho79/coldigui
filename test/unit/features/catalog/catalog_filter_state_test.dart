import 'dart:convert';

import 'package:coldigui/features/catalog/domain/entities/catalog_filter_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty não filtra; qualquer conjunto não vazio (incluir ou ocultar) filtra', () {
    expect(CatalogFilterState.empty.isEmpty, isTrue);
    expect(const CatalogFilterState(tags: {'PES'}).isEmpty, isFalse);
    expect(const CatalogFilterState(materialKindIds: {'k1'}).isEmpty, isFalse);
    expect(const CatalogFilterState(excludedTonalities: {'Dm'}).isEmpty, isFalse);
    expect(const CatalogFilterState(excludedRhythms: {'Fox'}).isEmpty, isFalse);
    expect(const CatalogFilterState(excludedTags: {'Avulsos'}).isEmpty, isFalse);
    expect(const CatalogFilterState(excludedMaterialKindIds: {'k1'}).isEmpty, isFalse);
  });

  test('igualdade por conteúdo dos oito conjuntos', () {
    expect(
      const CatalogFilterState(
        tonalities: {'Dm', 'G'},
        excludedTags: {'Avulsos', 'CIAs'},
      ),
      const CatalogFilterState(
        tonalities: {'G', 'Dm'},
        excludedTags: {'CIAs', 'Avulsos'},
      ),
    );
    expect(
      const CatalogFilterState(tonalities: {'Dm'}),
      isNot(const CatalogFilterState(excludedTonalities: {'Dm'})),
    );
    expect(
      const CatalogFilterState(tonalities: {'Dm'}),
      isNot(const CatalogFilterState(rhythms: {'Dm'})),
    );
  });

  test('getters de URL: CSV ordenado; null quando vazio (incluir e ocultar)', () {
    const state = CatalogFilterState(
      tonalities: {'G', 'Dm'},
      tags: {'PES · 9.2026', 'Avulsos'},
      materialKindIds: {'k2', 'k1'},
      excludedTonalities: {'C', 'Am'},
      excludedRhythms: {'Valsa'},
      excludedTags: {'Coletânea · Crianças'},
      excludedMaterialKindIds: {'k9', 'k3'},
    );

    expect(state.tonalityUrlValue, 'Dm,G');
    expect(state.tagsUrlValue, 'Avulsos,PES · 9.2026');
    expect(state.materialKindsUrlValue, 'k1,k2');
    expect(state.rhythmUrlValue, isNull);
    expect(state.exTonalityUrlValue, 'Am,C');
    expect(state.exRhythmUrlValue, 'Valsa');
    expect(state.exTagsUrlValue, 'Coletânea · Crianças');
    expect(state.exMaterialKindsUrlValue, 'k3,k9');
  });

  test('fromUrl/parseCsv aparam espaços, ignoram vazios e garantem exclusividade por valor exato', () {
    final state = CatalogFilterState.fromUrl(
      tonality: ' Dm , ,G',
      tags: 'Coletânea',
      materialKinds: 'k1',
      exTonality: 'Dm,C',
      exRhythm: 'Fox',
      exTags: 'Coletânea,Coletânea · Crianças',
      exMaterialKinds: 'k1,k2',
    );

    expect(state.tonalities, {'Dm', 'G'});
    expect(state.excludedTonalities, {'C'});
    expect(state.excludedRhythms, {'Fox'});
    expect(state.tags, {'Coletânea'});
    expect(state.excludedTags, {'Coletânea · Crianças'});
    expect(state.materialKindIds, {'k1'});
    expect(state.excludedMaterialKindIds, {'k2'});
  });

  test('fromUrl: category legado vira subtag de Coletânea somada às tags', () {
    // «Morte, Ressureição e Salvação» chega partido pela vírgula do CSV.
    final state = CatalogFilterState.fromUrl(
      category: 'Clamor,Morte, Ressureição e Salvação,Avulsos',
      tags: 'PES',
    );

    expect(state.tags, {
      'PES',
      'Coletânea',
      'Coletânea · Clamor',
      'Coletânea · Morte Ressurreição e Salvação',
    });
    expect(state.tonalities, isEmpty);
  });

  test('fromUrl: só categorias sem seção → estado vazio', () {
    expect(
      CatalogFilterState.fromUrl(category: 'Avulsos,Avulso Cias').isEmpty,
      isTrue,
    );
  });

  test(
    'formato gravado v4: ida e volta com incluir/ocultar; antigo e lixo → null',
    () {
      const state = CatalogFilterState(
        tonalities: {'Dm'},
        rhythms: {'Fox'},
        tags: {'PES'},
        materialKindIds: {'k1'},
        excludedTonalities: {'G'},
        excludedRhythms: {'Valsa'},
        excludedTags: {'PES · 9.2026'},
        excludedMaterialKindIds: {'k2'},
      );

      final json = jsonDecode(
        jsonEncode(state.toPersistedJson()),
      ) as Map<String, dynamic>;
      expect(CatalogFilterState.persistedVersion, 4);
      expect(json['v'], 4);
      expect(json, isNot(contains('categories')));
      expect(CatalogFilterState.fromPersistedJson(json), state);
      expect(
        CatalogFilterState.fromPersistedJson({
          'materials': ['Partitura'],
          'arranjos': <String>[],
        }),
        isNull,
      );
      expect(
        CatalogFilterState.fromPersistedJson({
          'v': 1,
          'tags': ['PES'],
        }),
        isNull,
      );
      expect(CatalogFilterState.fromPersistedJson('x'), isNull);
      expect(CatalogFilterState.fromPersistedJson(null), isNull);
    },
  );

  test('v2 gravado: categories converte para tags e nada mais se perde', () {
    final state = CatalogFilterState.fromPersistedJson(
      jsonDecode(
        jsonEncode({
          'v': 2,
          'tonalities': ['Dm'],
          'rhythms': <String>[],
          'categories': ['Clamor', 'Morte, Ressurreição e Salvação', 'Avulsos'],
          'tags': ['PES'],
          'materialKinds': ['k1'],
        }),
      ),
    );

    expect(
      state,
      const CatalogFilterState(
        tonalities: {'Dm'},
        tags: {
          'PES',
          'Coletânea',
          'Coletânea · Clamor',
          'Coletânea · Morte Ressurreição e Salvação',
        },
        materialKindIds: {'k1'},
      ),
    );
  });

  test('v3 gravado continua sendo lido (retrocompatibilidade) e categories também converte', () {
    expect(
      CatalogFilterState.fromPersistedJson({
        'v': 3,
        'tonalities': ['Dm'],
        'tags': ['PES'],
      }),
      const CatalogFilterState(tonalities: {'Dm'}, tags: {'PES'}),
    );
    expect(
      CatalogFilterState.fromPersistedJson({
        'v': 3,
        'categories': ['Louvor'],
      }),
      const CatalogFilterState(tags: {'Coletânea', 'Coletânea · Louvor'}),
    );
  });

  test('activeCount soma os valores escolhidos de todos os filtros (incluir + ocultar)', () {
    expect(CatalogFilterState.empty.activeCount, 0);
    const state = CatalogFilterState(
      tonalities: {'Dm', 'G'},
      tags: {'PES'},
      materialKindIds: {'k1'},
      excludedTonalities: {'C'},
      excludedRhythms: {'Fox', 'Valsa'},
      excludedTags: {'Avulsos'},
      excludedMaterialKindIds: {'k2'},
    );
    expect(state.tonalityActiveCount, 3);
    expect(state.rhythmActiveCount, 2);
    expect(state.tagActiveCount, 2);
    expect(state.materialKindActiveCount, 2);
    expect(state.activeCount, 9);
  });
}
