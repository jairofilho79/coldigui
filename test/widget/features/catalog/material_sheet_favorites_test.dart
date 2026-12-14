import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/utils/material_id_kind.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor.dart';
import 'package:coldigui/features/catalog/domain/entities/catalog_material.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor_group.dart';
import 'package:coldigui/features/catalog/domain/entities/material_kind_taxonomy.dart';
import 'package:coldigui/features/catalog/presentation/widgets/material_sheet.dart';
import 'package:coldigui/features/chords/domain/entities/chord_material.dart';
import 'package:coldigui/features/chords/presentation/providers/available_chords_provider.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/features/gestures/domain/entities/gesture_material.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/score_reader/domain/entities/score_material.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Louvor _pdf(String categoria, String pdfId, {String? kind}) =>
    Louvor.fromManifest(
      nome: 'Comigo habita',
      numero: '692',
      categoria: categoria,
      classificacao: 'Coletânea',
      pdf: '$pdfId.pdf',
      pdfId: pdfId,
      groupId: 'g1',
      materialKindId: kind,
    );

AudioTrack _audio(String categoria, String id, {String? kind}) => AudioTrack(
  audioId: id,
  r2Key: '$id.mp3',
  nome: 'Comigo habita',
  numero: '692',
  groupId: 'g1',
  categoria: categoria,
  classificacao: 'Coletânea',
  materialKindId: kind,
);

LouvorGroup _group() => LouvorGroup(
  groupId: 'g1',
  numero: '692',
  nome: 'Comigo habita',
  sections: [
    LouvorMaterialSection(
      classificacao: 'Coletânea',
      displayLabel: 'Coletânea',
      materials: [
        LouvorMaterialEntry(
          categoria: 'Grade',
          pdfId: 'p1',
          louvor: _pdf('Grade', 'p1', kind: 'k-grade'),
        ),
        LouvorMaterialEntry(
          categoria: 'Trompete',
          pdfId: 'p2',
          louvor: _pdf('Trompete', 'p2', kind: 'k-trompete'),
        ),
        LouvorMaterialEntry(
          categoria: 'Partitura',
          pdfId: 'p3',
          louvor: _pdf('Partitura', 'p3', kind: 'k-partitura'),
        ),
      ],
    ),
  ],
  audioTracks: [
    _audio('Coro', 'a1', kind: 'k-coro'),
    _audio('Voz soprano', 'a2', kind: 'k-soprano'),
    _audio('Playback', 'a3'),
  ],
);

Future<void> _pumpSheet(
  WidgetTester tester, {
  required Map<String, int> rank,
  Map<String, String> preferredTypes = const {},
  LouvorGroup? group,
  MaterialKind? initialKind,
  MaterialKindTaxonomy? taxonomy,
  Future<List<ChordMaterial>> Function(Ref ref)? chordsOverride,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final effectiveGroup = group ?? _group();
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        isarStatusProvider.overrideWithValue(IsarStatus.unavailable),
        activeEntriesProvider.overrideWithValue(const []),
        favoriteMaterialKindRankProvider.overrideWithValue(rank),
        favoriteMaterialTypePreferencesProvider.overrideWithValue(
          preferredTypes,
        ),
        if (taxonomy != null)
          coldigomKindTaxonomyProvider.overrideWithValue(taxonomy),
        if (chordsOverride != null)
          availableChordsProvider(effectiveGroup.groupId)
              .overrideWith(chordsOverride)
        else if (group != null)
          availableChordsProvider(group.groupId)
              .overrideWith((ref) async => group.chordMaterials),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showMaterialSheet(
                context,
                ref,
                effectiveGroup,
                canAddToPlaylist: false,
                initialKind: initialKind,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

/// Ordem vertical dos textos [labels] que estão na tela.
List<String> _visibleOrder(WidgetTester tester, List<String> labels) {
  final present = labels
      .where((l) => find.text(l).evaluate().isNotEmpty)
      .toList();
  present.sort(
    (a, b) => tester
        .getTopLeft(find.text(a))
        .dy
        .compareTo(tester.getTopLeft(find.text(b)).dy),
  );
  return present;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('sem rank a ordem é a do grupo', (tester) async {
    await _pumpSheet(tester, rank: const {});
    expect(_visibleOrder(tester, ['Grade', 'Trompete', 'Partitura']), [
      'Grade',
      'Trompete',
      'Partitura',
    ]);
  });

  testWidgets('favoritos sobem na aba PDF na ordem do rank', (tester) async {
    await _pumpSheet(tester, rank: const {'k-partitura': 0, 'k-trompete': 1});
    expect(_visibleOrder(tester, ['Grade', 'Trompete', 'Partitura']), [
      'Partitura',
      'Trompete',
      'Grade',
    ]);
  });

  testWidgets('favorito de áudio legado não altera a ordem da aba', (
    tester,
  ) async {
    await _pumpSheet(tester, rank: const {'k-soprano': 0});
    await tester.tap(find.text('Áudio'));
    await tester.pumpAndSettle();
    expect(_visibleOrder(tester, ['Coro', 'Voz soprano', 'Playback']), [
      'Coro',
      'Voz soprano',
      'Playback',
    ]);
  });

  final cifra = ChordMaterial(
    chordId: 'c1',
    r2Key: 'c1.chord',
    nome: 'Comigo habita',
    numero: '692',
    groupId: 'g1',
    categoria: 'Cifra editável',
    classificacao: 'Coletânea',
    materialKindId: 'k-cifra',
  );
  LouvorGroup mixedGroup() => LouvorGroup.fromLouvores(
    [_pdf('Cifra PDF', 'p1', kind: 'k-cifra')],
    chordMaterials: [cifra],
    lyricsByGroupId: const {
      'g1': LyricsMaterial(
        praiseId: 'g1',
        nome: 'Comigo habita',
        numero: '692',
      ),
    },
  ).first;

  testWidgets('abre na aba do formato preferido da categoria favorita', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      rank: const {'k-cifra': 0},
      preferredTypes: const {'k-cifra': 'chord'},
      group: mixedGroup(),
    );
    expect(find.text('Cifra editável'), findsOneWidget);
    expect(find.text('Cifra PDF'), findsNothing);
  });

  testWidgets('aba explícita do usuário vence o formato preferido', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      rank: const {'k-cifra': 0},
      preferredTypes: const {'k-cifra': 'chord'},
      group: mixedGroup(),
      initialKind: MaterialKind.pdf,
    );
    expect(find.text('Cifra PDF'), findsOneWidget);
    expect(find.text('Cifra editável'), findsNothing);
  });

  testWidgets('Letra favorita abre Extraídos sem inventar kind real', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      rank: const {'type:lyrics': 0},
      group: mixedGroup(),
    );
    expect(find.text('Extraídos'), findsOneWidget);
    expect(find.text('Cifra PDF'), findsNothing);
    expect(find.text('Cifra editável'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Letra'), findsOneWidget);
  });

  group('PRD 03 — Seção ★ Favoritos no MaterialSheet', () {
    final taxonomy = MaterialKindTaxonomy(
      classes: const [
        MaterialKindClass(id: 'regencia', label: 'Regência e geral'),
        MaterialKindClass(id: 'madeiras', label: 'Madeiras'),
        MaterialKindClass(id: 'metais', label: 'Metais'),
        MaterialKindClass(id: 'banda', label: 'Banda'),
      ],
      kinds: const {
        'k-partitura': MaterialKindTaxon(
          name: 'Partitura',
          classId: 'regencia',
          order: 10,
        ),
        'k-grade': MaterialKindTaxon(
          name: 'Grade',
          classId: 'regencia',
          order: 20,
        ),
        'k-flauta': MaterialKindTaxon(
          name: 'Flauta',
          classId: 'madeiras',
          order: 10,
        ),
        'k-trompete': MaterialKindTaxon(
          name: 'Trompete',
          classId: 'metais',
          order: 10,
        ),
        'k-violao': MaterialKindTaxon(
          name: 'Violão',
          classId: 'banda',
          order: 10,
        ),
      },
    );

    LouvorGroup pdfTaxonomyGroup() => LouvorGroup(
      groupId: 'g-tax',
      numero: '101',
      nome: 'Louvor Orquestral',
      sections: [
        LouvorMaterialSection(
          classificacao: 'Coletânea',
          displayLabel: 'Coletânea',
          materials: [
            LouvorMaterialEntry(
              categoria: 'Partitura',
              pdfId: 'p1',
              louvor: _pdf('Partitura', 'p1', kind: 'k-partitura'),
            ),
            LouvorMaterialEntry(
              categoria: 'Grade',
              pdfId: 'p2',
              louvor: _pdf('Grade', 'p2', kind: 'k-grade'),
            ),
            LouvorMaterialEntry(
              categoria: 'Flauta',
              pdfId: 'p3',
              louvor: _pdf('Flauta', 'p3', kind: 'k-flauta'),
            ),
            LouvorMaterialEntry(
              categoria: 'Trompete',
              pdfId: 'p4',
              louvor: _pdf('Trompete', 'p4', kind: 'k-trompete'),
            ),
            LouvorMaterialEntry(
              categoria: 'Violão',
              pdfId: 'p5',
              louvor: _pdf('Violão', 'p5', kind: 'k-violao'),
            ),
          ],
        ),
      ],
    );

    testWidgets(
      'aba PDF promove Violão (#1) e Trompete (#2) para FAVORITOS e omite classes vazias',
      (tester) async {
        await _pumpSheet(
          tester,
          group: pdfTaxonomyGroup(),
          taxonomy: taxonomy,
          rank: const {'k-violao': 0, 'k-trompete': 1},
        );

        expect(find.text('FAVORITOS'), findsOneWidget);
        expect(find.byIcon(Icons.star), findsOneWidget);
        expect(find.text('REGÊNCIA E GERAL'), findsOneWidget);
        expect(find.text('MADEIRAS'), findsOneWidget);
        // Metais e Banda ficaram vazias e não devem aparecer.
        expect(find.text('METAIS'), findsNothing);
        expect(find.text('BANDA'), findsNothing);

        expect(
          _visibleOrder(tester, [
            'FAVORITOS',
            'Violão',
            'Trompete',
            'REGÊNCIA E GERAL',
            'Partitura',
            'Grade',
            'MADEIRAS',
            'Flauta',
          ]),
          [
            'FAVORITOS',
            'Violão',
            'Trompete',
            'REGÊNCIA E GERAL',
            'Partitura',
            'Grade',
            'MADEIRAS',
            'Flauta',
          ],
        );
        expect(find.text('Violão'), findsOneWidget);
        expect(find.text('Trompete'), findsOneWidget);
      },
    );

    testWidgets('aba PDF sem favoritos não exibe seção Favoritos', (
      tester,
    ) async {
      await _pumpSheet(
        tester,
        group: pdfTaxonomyGroup(),
        taxonomy: taxonomy,
        rank: const {},
      );

      expect(find.text('FAVORITOS'), findsNothing);
      expect(find.byIcon(Icons.star), findsNothing);
      expect(find.text('REGÊNCIA E GERAL'), findsOneWidget);
    });

    testWidgets(
      'aba PDF com fallback sem taxonomia e múltiplas seções promove favoritos sem duplicar',
      (tester) async {
        final legacyGroup = LouvorGroup(
          groupId: 'g-leg',
          numero: '202',
          nome: 'Louvor Legado',
          sections: [
            LouvorMaterialSection(
              classificacao: 'Coletânea',
              displayLabel: 'Coletânea',
              materials: [
                LouvorMaterialEntry(
                  categoria: 'Partitura',
                  pdfId: 'p1',
                  louvor: _pdf('Partitura', 'p1', kind: 'k-partitura'),
                ),
              ],
            ),
            LouvorMaterialSection(
              classificacao: 'Banda',
              displayLabel: 'Banda',
              materials: [
                LouvorMaterialEntry(
                  categoria: 'Violão',
                  pdfId: 'p2',
                  louvor: _pdf('Violão', 'p2', kind: 'k-violao'),
                ),
              ],
            ),
          ],
        );

        await _pumpSheet(
          tester,
          group: legacyGroup,
          taxonomy: MaterialKindTaxonomy.empty,
          rank: const {'k-violao': 0},
        );

        expect(find.text('FAVORITOS'), findsOneWidget);
        expect(find.text('Coletânea'), findsOneWidget);
        // Seção Banda ficou vazia e foi omitida.
        expect(find.text('Banda'), findsNothing);
        expect(
          _visibleOrder(tester, ['FAVORITOS', 'Violão', 'Coletânea', 'Partitura']),
          ['FAVORITOS', 'Violão', 'Coletânea', 'Partitura'],
        );
      },
    );

    testWidgets(
      'aba Extraídos promove Letra (#1) e Gestos (#2) com chaves sintéticas para FAVORITOS',
      (tester) async {
        final extractedGroup = LouvorGroup(
          groupId: 'g1',
          numero: '692',
          nome: 'Comigo habita',
          sections: const [],
          scoreMaterials: const [
            ScoreMaterial(
              scoreId: 's1',
              r2Key: 's1.mscz',
              nome: 'Comigo habita',
              numero: '692',
              groupId: 'g1',
              categoria: 'Partitura editável',
              classificacao: 'Coletânea',
              materialKindId: 'k-partitura',
            ),
          ],
          chordMaterials: [cifra],
          gestureMaterials: const [
            GestureMaterial(
              gestureId: 'ge1',
              r2Key: 'ge1.gestures',
              nome: 'Comigo habita',
              numero: '692',
              groupId: 'g1',
              categoria: 'Gestos',
              classificacao: 'Coletânea',
              materialKindId: null,
            ),
          ],
          lyrics: const LyricsMaterial(
            praiseId: 'g1',
            nome: 'Comigo habita',
            numero: '692',
          ),
        );

        await _pumpSheet(
          tester,
          group: extractedGroup,
          rank: const {'type:lyrics': 0, 'type:gestures': 1},
        );

        expect(find.text('FAVORITOS'), findsOneWidget);
        expect(find.byIcon(Icons.star), findsOneWidget);
        expect(find.text('Partituras'), findsOneWidget);
        expect(find.text('Cifras'), findsOneWidget);
        // Seções Gestos e Letra ficaram vazias e não devem aparecer (só existem os tiles em FAVORITOS).
        expect(find.text('Gestos'), findsOneWidget);
        expect(find.text('Letra'), findsOneWidget);

        expect(
          _visibleOrder(tester, [
            'FAVORITOS',
            'Letra',
            'Gestos',
            'Partituras',
            'Partitura editável',
            'Cifras',
            'Cifra editável',
          ]),
          [
            'FAVORITOS',
            'Letra',
            'Gestos',
            'Partituras',
            'Partitura editável',
            'Cifras',
            'Cifra editável',
          ],
        );
        expect(find.widgetWithText(ListTile, 'Letra'), findsOneWidget);
        expect(find.widgetWithText(ListTile, 'Gestos'), findsOneWidget);
      },
    );

    testWidgets(
      'aba Extraídos desempata múltiplos formatos do mesmo kind favorito por preferredTypes',
      (tester) async {
        final sameKindGroup = LouvorGroup(
          groupId: 'g1',
          numero: '692',
          nome: 'Comigo habita',
          sections: const [],
          scoreMaterials: const [
            ScoreMaterial(
              scoreId: 's1',
              r2Key: 's1.mscz',
              nome: 'Comigo habita',
              numero: '692',
              groupId: 'g1',
              categoria: 'Cifra Score',
              classificacao: 'Coletânea',
              materialKindId: 'k-cifra',
            ),
          ],
          chordMaterials: const [
            ChordMaterial(
              chordId: 'c1',
              r2Key: 'c1.chord',
              nome: 'Comigo habita',
              numero: '692',
              groupId: 'g1',
              categoria: 'Cifra ChordPro',
              classificacao: 'Coletânea',
              materialKindId: 'k-cifra',
            ),
          ],
        );

        await _pumpSheet(
          tester,
          group: sameKindGroup,
          rank: const {'k-cifra': 0},
          preferredTypes: const {'k-cifra': 'chord'},
        );

        expect(find.text('FAVORITOS'), findsOneWidget);
        expect(
          _visibleOrder(tester, ['FAVORITOS', 'Cifra ChordPro', 'Cifra Score']),
          ['FAVORITOS', 'Cifra ChordPro', 'Cifra Score'],
        );
      },
    );

    testWidgets(
      'aba Extraídos mantém retry de Cifras quando chordsAsync falha e Letra é favorita',
      (tester) async {
        final groupWithErrorChords = LouvorGroup(
          groupId: 'g1',
          numero: '692',
          nome: 'Comigo habita',
          sections: const [],
          chordMaterials: [cifra],
          lyrics: const LyricsMaterial(
            praiseId: 'g1',
            nome: 'Comigo habita',
            numero: '692',
          ),
        );

        await _pumpSheet(
          tester,
          group: groupWithErrorChords,
          rank: const {'type:lyrics': 0},
          chordsOverride: (ref) => Future<List<ChordMaterial>>.error(
            StateError('falha rede'),
          ),
        );

        expect(find.text('FAVORITOS'), findsOneWidget);
        expect(find.widgetWithText(ListTile, 'Letra'), findsOneWidget);
        expect(find.text('Cifras'), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsOneWidget);
        expect(
          _visibleOrder(tester, ['FAVORITOS', 'Letra', 'Cifras']),
          ['FAVORITOS', 'Letra', 'Cifras'],
        );
      },
    );
  });
}
