import 'dart:async';

import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/database/storage_unavailable_exception.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/core/utils/pdf_id_codec.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/playlists/domain/entities/playlist_entry.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_louvor_chip.dart';
import 'package:coldigui/features/catalog/domain/entities/catalog_material.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor_group.dart';
import 'package:coldigui/features/catalog/domain/entities/youtube_material.dart';
import 'package:coldigui/features/catalog/domain/utils/louvor_material_icons.dart';
import 'package:coldigui/features/catalog/presentation/providers/open_material_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card.dart';
import 'package:coldigui/features/catalog/presentation/widgets/material_sheet.dart';
import 'package:coldigui/features/chords/domain/entities/chord_material.dart';
import 'package:coldigui/features/chords/domain/entities/chordpro_song.dart';
import 'package:coldigui/features/chords/domain/usecases/parse_chordpro.dart';
import 'package:coldigui/features/chords/presentation/providers/available_chords_provider.dart';
import 'package:coldigui/features/chords/data/providers/chord_providers.dart';
import 'package:coldigui/features/coldigom/data/adapters/coldigom_louvor_adapter.dart';
import 'package:coldigui/features/coldigom/data/mappers/coldigom_praise_cache_mapper.dart';
import 'package:coldigui/features/coldigom/data/models/coldigom_catalog_dto.dart';
import 'package:coldigui/features/coldigom/data/providers/coldigom_providers.dart';
import 'package:coldigui/features/coldigom/data/providers/coldigom_catalog_source_provider.dart';
import 'package:coldigui/features/coldigom/data/sources/coldigom_catalog_source.dart';
import 'package:coldigui/features/coldigom/domain/entities/coldigom_praise_metadata.dart';
import 'package:coldigui/features/gestures/domain/entities/gesture_material.dart';
import 'package:coldigui/features/playlists/presentation/providers/playlists_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

// ---------------------------------------------------------------- fixtures

Louvor _pdf({
  required String categoria,
  required String pdfId,
  String classificacao = 'Básico',
}) {
  return Louvor.fromManifest(
    nome: 'Comigo habita',
    numero: '692',
    categoria: categoria,
    classificacao: classificacao,
    pdf: '$pdfId.pdf',
    pdfId: pdfId,
    groupId: 'g1',
  );
}

ChordMaterial _chord(String categoria, String r2Key) {
  return ChordMaterial(
    chordId: 'chord-$categoria',
    r2Key: r2Key,
    nome: 'Comigo habita',
    numero: '692',
    groupId: 'g1',
    categoria: categoria,
    classificacao: 'Básico',
  );
}

const _track = AudioTrack(
  audioId: 'audio1',
  r2Key: 'audio-key',
  nome: 'Comigo habita',
  numero: '692',
  groupId: 'g1',
  categoria: 'Playback',
  classificacao: 'Básico',
  author: 'CIAS',
);

const _youtube = YoutubeMaterial(
  id: 'yt1',
  url: 'https://www.youtube.com/watch?v=1Pks43ceAac',
  nome: 'Comigo habita',
  numero: '692',
  groupId: 'g1',
  categoria: 'Gestos CIAs',
  classificacao: 'Básico',
);

const _track2 = AudioTrack(
  audioId: 'audio2',
  r2Key: 'audio-key-2',
  nome: 'Comigo habita',
  numero: '692',
  groupId: 'g1',
  categoria: 'Voz',
  classificacao: 'Básico',
  author: 'CIAS',
);

const _youtube2 = YoutubeMaterial(
  id: 'yt2',
  url: 'https://www.youtube.com/watch?v=2Pks43ceAac',
  nome: 'Comigo habita',
  numero: '692',
  groupId: 'g1',
  categoria: 'Culto',
  classificacao: 'Básico',
);

// ------------------------------------------------------------------- fakes

/// Registra o material que o sheet mandou abrir pelo `openMaterialProvider`.
class _OpenMaterialSpy extends OpenMaterial {
  _OpenMaterialSpy();

  CatalogMaterial? opened;
  List<AudioTrack>? openedQueue;

  @override
  Future<void> open(
    BuildContext context,
    WidgetRef ref,
    CatalogMaterial material, {
    List<AudioTrack>? audioQueue,
  }) async {
    opened = material;
    openedQueue = audioQueue;
  }
}

class _RecordingPlaylistsNotifier extends PlaylistsNotifier {
  @override
  List<PlaylistViewItem> build() => const [];
}

/// Registra cada `addToActive` do sheet — o `+` passa pelo editor (B.3).
class _RecordingActiveEditor extends ActivePlaylistEditor {
  _RecordingActiveEditor({
    this.outcome = AddToActiveOutcome.added,
    this.removeThrows = false,
    this.initialEntries,
    this.replaceResult = true,
    this.replaceThrows = false,
  });

  /// O que o editor responde — o sheet só traduz o resultado em snackbar.
  final AddToActiveOutcome outcome;

  /// `removeById` sem storage: lança como o editor real.
  final bool removeThrows;
  final List<PlaylistEntry>? initialEntries;
  final bool replaceResult;
  final bool replaceThrows;
  final List<({String id, MaterialKind? kind, bool allowDuplicate})> added = [];
  final List<String> removed = [];
  final List<({String key, PlaylistEntry entry})> replaced = [];
  List<PlaylistEntry>? get entries => state;

  @override
  List<PlaylistEntry>? build() => initialEntries;

  @override
  Future<AddToActiveOutcome> addToActive(
    String materialId, {
    MaterialKind? kind,
    bool allowDuplicate = false,
  }) async {
    added.add((id: materialId, kind: kind, allowDuplicate: allowDuplicate));
    if (state != null && outcome == AddToActiveOutcome.added) {
      state = [...state!, PlaylistEntry(id: materialId, kind: kind!)];
    }
    return outcome;
  }

  @override
  Future<bool> replaceByKey(String key, PlaylistEntry replacement) async {
    replaced.add((key: key, entry: replacement));
    if (replaceThrows) throw const StorageUnavailableException('teste');
    if (!replaceResult) return false;
    if (state != null) {
      final index = activeEntriesOf(state!).indexWhere((e) => e.key == key);
      state = [...state!]..[index] = replacement;
    }
    return true;
  }

  @override
  Future<void> removeById(String materialId) async {
    if (removeThrows) throw const StorageUnavailableException('teste');
    removed.add(materialId);
  }
}

/// Cache de metadados Coldigom pré-carregado (o card só lê, nunca busca).
class _SeededPraiseMetaCache extends ColdigomPraiseMetaCacheNotifier {
  _SeededPraiseMetaCache(this.seed);

  final Map<String, ColdigomPraiseMetadata> seed;

  @override
  Map<String, ColdigomPraiseMetadata> build() => seed;
}

Future<void> _pumpSheet(
  WidgetTester tester, {
  required LouvorGroup group,
  _OpenMaterialSpy? opener,
  PlaylistsNotifier Function()? playlists,
  ActivePlaylistEditor Function()? editor,
  List<ActiveEntry> activeEntries = const [],
  bool canAddToPlaylist = true,
  MaterialKind? initialKind,
  IsarStatus isarStatus = IsarStatus.available,
  List<Override> overrides = const [],
}) async {
  // O sheet é uma ListView e o modal ocupa 75% da altura: na janela padrão
  // (800x600) os materiais do fim da lista não chegam a ser construídos, e
  // `find.text` não rola.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  late WidgetRef capturedRef;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isarStatusProvider.overrideWithValue(isarStatus),
        activeEntriesProvider.overrideWith((ref) {
          final entries = ref.watch(activePlaylistEditorProvider);
          return entries == null ? activeEntries : activeEntriesOf(entries);
        }),
        if (editor != null) activePlaylistEditorProvider.overrideWith(editor),
        if (playlists != null) playlistsProvider.overrideWith(playlists),
        if (opener != null) openMaterialProvider.overrideWithValue(opener),
        ...overrides,
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Locale fixo: o default do flutter_test é inglês e os asserts abaixo
        // esperam as strings em português.
        locale: const Locale('pt'),
        home: Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return Scaffold(
              body: ElevatedButton(
                onPressed: () => showMaterialSheet(
                  context,
                  ref,
                  group,
                  canAddToPlaylist: canAddToPlaylist,
                  initialKind: initialKind,
                ),
                child: const Text('abrir'),
              ),
            );
          },
        ),
      ),
    ),
  );
  // Quem monta o grupo (busca/browse, detalhe do praise) já fundiu as cifras
  // no cache pelo escritor — o sheet só lê (C.3). O teste repete o contrato.
  capturedRef
      .read(coldigomCacheWriterProvider)
      .mergeChords(group.chordMaterials);
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  final song = parseChordPro('{title: X}\n\nA [Bb]noite vem,\n');

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('PDF por seção', () {
    testWidgets('duas seções mostram rótulo, entradas e abrem pelo opener', (
      tester,
    ) async {
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1', classificacao: 'Básico'),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2', classificacao: 'Fox'),
      ]).first;

      await _pumpSheet(tester, group: group, opener: opener);

      // Duas seções → os rótulos de classificação aparecem.
      expect(find.text('Básico'), findsOneWidget);
      expect(find.text('Fox'), findsOneWidget);
      expect(find.text('Partitura'), findsOneWidget);
      expect(find.text('Cifra'), findsOneWidget);

      await tester.tap(find.text('Cifra'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<PdfMaterial>());
      expect(opener.opened!.id, 'pdf2');
    });

    testWidgets('seção única e nada mais não mostra rótulo nenhum', (
      tester,
    ) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('Básico'), findsNothing);
      expect(find.text('Partitura'), findsOneWidget);
      expect(find.text('Cifra'), findsOneWidget);
    });

    // Dois tipos → abas «PDFs» | «Extraídos»; a seção única de PDF não
    // ganha rótulo (a aba já diz o que é).
    testWidgets('uma seção de PDF com cifras vira duas abas', (tester) async {
      final group = LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first.sections,
        chordMaterials: [_chord('Cifra I', 'k1'), _chord('Cifra II', 'k2')],
      );

      await _pumpSheet(
        tester,
        group: group,
        overrides: [chordSongProvider.overrideWith((ref, r2Key) async => song)],
      );

      expect(find.text('Básico'), findsNothing);
      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Extraídos'), findsOneWidget);
      expect(find.text('Partitura'), findsOneWidget);
      expect(find.text('Cifra I'), findsNothing);

      await tester.tap(find.text('Extraídos'));
      await tester.pumpAndSettle();

      expect(find.text('Cifra I'), findsOneWidget);
      expect(find.text('Cifra II'), findsOneWidget);
      expect(find.text('Partitura'), findsNothing);
    });

    testWidgets(
      'partitura derivada do dump fica em Extraídos e abre o leitor',
      (tester) async {
        final catalog = ColdigomCatalogDto.fromJson({
          'generatedAt': '',
          'kinds': [
            {'id': 'k-grade', 'name': 'Grade'},
            {'id': 'k-cifra', 'name': 'Cifra'},
          ],
          'praises': [
            {
              'id': 'praise-1',
              'number': '499',
              'name': 'Grande Deus',
              'rhythm': 'Coletânea',
              'lyrics': 'Letra preservada',
              'materials': [
                {'id': 'score-499', 'kind': 'k-grade', 'type': 'mscz'},
                {'id': 'chord-499', 'kind': 'k-cifra', 'type': 'chord'},
              ],
            },
          ],
        });
        final row = ColdigomPraiseCacheMapper.fromCatalogPraise(
          catalog.praises.single,
          kindNames: catalog.kindNames,
        );
        final detail = ColdigomPraiseCacheMapper.toPraiseDetail(row);
        const scoreR2Key = 'assets/praises/praise-1/score-499.mscz';
        final group = LouvorGroup(
          groupId: 'praise-1',
          numero: '499',
          nome: 'Grande Deus',
          sections: const [],
          scoreMaterials: ColdigomLouvorAdapter.toScoreMaterials(detail),
          chordMaterials: ColdigomLouvorAdapter.toChordMaterials(detail),
          lyrics: ColdigomLouvorAdapter.toLyricsMaterial(detail, row.lyrics),
          audioTracks: [_track],
        );
        final opener = _OpenMaterialSpy();

        await _pumpSheet(
          tester,
          group: group,
          opener: opener,
          canAddToPlaylist: false,
          initialKind: MaterialKind.score,
          overrides: [
            chordSongProvider.overrideWith((ref, r2Key) async => song),
          ],
        );

        expect(find.text('Interativas'), findsNothing);
        expect(find.text('Extraídos'), findsOneWidget);
        expect(find.text('Partituras'), findsOneWidget);
        expect(find.widgetWithText(ListTile, 'Grade'), findsOneWidget);
        expect(find.widgetWithText(ListTile, 'Letra'), findsOneWidget);
        expect(find.text('Cifra'), findsOneWidget);

        await tester.tap(find.widgetWithText(ListTile, 'Grade'));
        await tester.pumpAndSettle();

        expect(opener.opened, isA<ScoreMaterialRef>());
        expect(opener.opened!.id, encodePdfId(scoreR2Key));
      },
    );

    testWidgets('sem edição, aba com 1 material continua abrindo direto', (
      tester,
    ) async {
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first.sections,
        chordMaterials: [_chord('Cifra I', 'k1')],
      );

      await _pumpSheet(
        tester,
        group: group,
        opener: opener,
        canAddToPlaylist: false,
        overrides: [chordSongProvider.overrideWith((ref, r2Key) async => song)],
      );

      await tester.tap(find.text('Extraídos'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<ChordMaterialRef>());
      expect(opener.opened!.id, 'chord-Cifra I');
    });

    testWidgets('seção sem classificação usa «PDFs» como rótulo', (
      tester,
    ) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1', classificacao: ''),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2', classificacao: 'Fox'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Fox'), findsOneWidget);
    });

    // Praise Coldigom de seção única sem cifra/áudio/YouTube: um bloco só.
    testWidgets('praise de bloco único não mostra rótulo', (tester) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('Básico'), findsNothing);
      expect(find.text('PDFs'), findsNothing);
      expect(find.text('Cifras'), findsNothing);
      expect(find.text('Áudio'), findsNothing);
      expect(find.text('YouTube'), findsNothing);
      expect(find.text('Partitura'), findsOneWidget);
    });
  });

  group('YouTube', () {
    testWidgets('ícone vermelho, sem + e abertura pelo opener', (tester) async {
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'pdf1')],
        youtubeMaterials: const [_youtube, _youtube2],
      ).first;

      await _pumpSheet(
        tester,
        group: group,
        opener: opener,
        playlists: _RecordingPlaylistsNotifier.new,
      );

      expect(find.text('YouTube'), findsOneWidget);
      // PDF tem botão +; a aba de YouTube nem tile com + tem.
      expect(find.byType(CarouselLouvorAddButton), findsOneWidget);
      expect(find.text('Gestos CIAs'), findsNothing);

      await tester.tap(find.text('YouTube'));
      await tester.pumpAndSettle();

      expect(find.text('Gestos CIAs'), findsOneWidget);
      expect(find.text('Culto'), findsOneWidget);
      expect(find.byType(CarouselLouvorAddButton), findsNothing);

      final youtubeIcon = tester.widget<Icon>(
        find.byIcon(LouvorMaterialIcons.youtube).first,
      );
      expect(youtubeIcon.color, AppColors.youtube);

      final youtubeTile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Gestos CIAs'),
      );
      expect(youtubeTile.trailing, isNull);

      await tester.tap(find.text('Gestos CIAs'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<YoutubeMaterialRef>());
      expect(opener.opened!.id, 'yt1');
    });
  });

  group('cabeçalho Coldigom', () {
    testWidgets('meta, número separado do nome e abas por tipo', (
      tester,
    ) async {
      final group = LouvorGroup.fromLouvores(
        [
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
          _pdf(categoria: 'Cifra I', pdfId: 'pdf2'),
        ],
        audioTracks: const [_track, _track2],
        youtubeMaterials: const [_youtube, _youtube2],
        coldigomMetaByGroupId: const {
          'g1': ColdigomPraiseMetadata(
            name: 'Comigo habita',
            tonality: 'Dm',
            author: 'CIAS',
            rhythm: 'Básico',
            tagNames: ['PES'],
          ),
        },
      ).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('692'), findsOneWidget);
      expect(find.text('Comigo habita'), findsOneWidget);
      expect(find.text('Tom'), findsOneWidget);
      expect(find.text('Dm'), findsOneWidget);
      expect(find.text('Autor'), findsOneWidget);
      expect(find.text('CIAS'), findsOneWidget);
      expect(find.text('Ritmo'), findsOneWidget);
      // Só no bloco de meta: a seção única de PDF não ganha rótulo, a aba
      // «PDFs» já diz o que é.
      expect(find.text('Básico'), findsOneWidget);
      // Sem linha «Categoria»: a seção da Coletânea aparece nas tags (spec
      // seções-coletânea §4.1).
      expect(find.text('Categoria'), findsNothing);
      expect(find.text('PES'), findsOneWidget);
      expect(find.text('TAGS'), findsOneWidget);

      // Título concatenado antigo do sheet PLPCG não existe.
      expect(find.text('692 — Comigo habita'), findsNothing);

      // Abas: PDF aberta, as outras só com o rótulo.
      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Áudio'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('Partitura'), findsOneWidget);
      expect(find.text('Cifra I'), findsOneWidget);
      expect(find.text('Playback'), findsNothing);
      expect(find.text('Gestos CIAs'), findsNothing);

      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();

      expect(find.text('Partitura'), findsNothing);
      expect(find.text('Playback'), findsOneWidget);
      // O autor permanece só no bloco de metadados do louvor.
      expect(find.text('CIAS'), findsOneWidget);

      await tester.tap(find.text('YouTube'));
      await tester.pumpAndSettle();

      expect(find.text('Playback'), findsNothing);
      expect(find.text('Gestos CIAs'), findsOneWidget);
    });

    testWidgets('sem coldigomMeta não desenha o bloco de metadados', (
      tester,
    ) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('Tom'), findsNothing);
      expect(find.text('TAGS'), findsNothing);
    });
  });

  group('cifras', () {
    LouvorGroup groupWithChords(List<ChordMaterial> chords) {
      return LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: const [],
        chordMaterials: chords,
      );
    }

    testWidgets('cifra que carrega tarde aparece dentro de Extraídos', (
      tester,
    ) async {
      final chordLoad = Completer<ChordProSong?>();
      final group = LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first.sections,
        chordMaterials: [_chord('Cifra I', 'k1')],
        gestureMaterials: [
          GestureMaterial(
            gestureId: 'gesture1',
            r2Key: 'gesture-key',
            nome: 'Comigo habita',
            numero: '692',
            groupId: 'g1',
            categoria: 'Gestos CIAs',
            classificacao: 'Básico',
          ),
        ],
        lyrics: const LyricsMaterial(
          praiseId: 'g1',
          nome: 'Comigo habita',
          numero: '692',
        ),
        audioTracks: const [_track],
        youtubeMaterials: const [_youtube],
      );

      await _pumpSheet(
        tester,
        group: group,
        overrides: [
          chordSongProvider.overrideWith((ref, r2Key) => chordLoad.future),
        ],
      );

      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Extraídos'), findsOneWidget);
      expect(find.text('Cifras'), findsNothing);
      expect(find.text('Áudio'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);

      await tester.tap(find.text('Extraídos'));
      await tester.pumpAndSettle();

      expect(find.text('Gestos CIAs'), findsOneWidget);
      expect(find.text('Cifra I'), findsNothing);

      chordLoad.complete(song);
      await tester.pumpAndSettle();

      expect(find.text('Cifra I'), findsOneWidget);
      expect(find.text('Gestos CIAs'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Letra'), findsOneWidget);
      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Áudio'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
    });

    testWidgets('cifra lenta abre Extraídos mesmo sem outros materiais', (
      tester,
    ) async {
      final chordLoad = Completer<ChordProSong?>();
      final group = LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first.sections,
        chordMaterials: [_chord('Cifra I', 'k1')],
      );

      await _pumpSheet(
        tester,
        group: group,
        initialKind: MaterialKind.chord,
        overrides: [
          chordSongProvider.overrideWith((ref, r2Key) => chordLoad.future),
        ],
      );

      expect(find.text('PDFs'), findsOneWidget);
      expect(find.text('Extraídos'), findsOneWidget);
      expect(find.text('Carregando cifras…'), findsOneWidget);
      expect(find.text('Cifra I'), findsNothing);

      chordLoad.complete(song);
      await tester.pumpAndSettle();

      expect(find.text('Extraídos'), findsOneWidget);
      expect(find.text('Cifra I'), findsOneWidget);
      expect(find.text('Partitura'), findsNothing);
    });

    testWidgets('lista só as cifras disponíveis', (tester) async {
      await _pumpSheet(
        tester,
        group: groupWithChords([
          _chord('Cifra I', 'k1'),
          _chord('Cifra II', 'k2'),
        ]),
        overrides: [
          chordSongProvider.overrideWith(
            (ref, r2Key) async => r2Key == 'k1' ? song : null,
          ),
        ],
      );

      // Tipo único: sem rótulo de aba ou cabeçalho de seção.
      expect(find.text('Extraídos'), findsNothing);
      expect(find.text('Cifras'), findsNothing);
      expect(find.text('Cifra I'), findsOneWidget);
      expect(find.text('Cifra II'), findsNothing);
    });

    testWidgets('esconde a seção quando nenhuma cifra está disponível', (
      tester,
    ) async {
      await _pumpSheet(
        tester,
        group: groupWithChords([_chord('Cifra I', 'k1')]),
        overrides: [
          chordSongProvider.overrideWith(
            (ref, r2Key) async => null as ChordProSong?,
          ),
        ],
      );

      expect(find.text('Cifras'), findsNothing);
    });

    testWidgets('esconde a seção quando o grupo não tem cifra', (tester) async {
      await _pumpSheet(tester, group: groupWithChords(const []));

      expect(find.text('Cifras'), findsNothing);
    });

    // B3: o `kind` da cifra é confiável; a `categoria` é texto livre do Worker.
    // Uma cifra rotulada "Gestos CIAs" continua com ícone de cifra.
    testWidgets('ícone vem do kind, não da categoria livre', (tester) async {
      await _pumpSheet(
        tester,
        group: groupWithChords([_chord('Gestos CIAs', 'k1')]),
        overrides: [chordSongProvider.overrideWith((ref, r2Key) async => song)],
      );

      expect(
        find.byIcon(LouvorMaterialIcons.forKind(MaterialKind.chord)),
        findsOneWidget,
      );
      expect(
        find.byIcon(LouvorMaterialIcons.forKind(MaterialKind.gesture)),
        findsNothing,
      );
    });

    testWidgets('toque na cifra abre pelo opener', (tester) async {
      final opener = _OpenMaterialSpy();
      await _pumpSheet(
        tester,
        group: groupWithChords([_chord('Cifra', 'k1')]),
        opener: opener,
        overrides: [chordSongProvider.overrideWith((ref, r2Key) async => song)],
      );

      await tester.tap(find.text('Cifra'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<ChordMaterialRef>());
      expect(opener.opened!.categoria, 'Cifra');
    });

    // Defensivo (A4): em produção `availableChordsProvider` engole falha de
    // rede e nunca emite `AsyncError` — ver
    // `available_chords_provider_test.dart`, "falha de rede nunca vira
    // AsyncError". O override abaixo força o estado que só um erro inesperado
    // (bug de parsing, provider trocado) produziria; o teste existe para que a
    // linha de retry continue correta se isso acontecer.
    testWidgets(
      'defensivo: AsyncError mostra "indisponível · tentar de novo" e o toque '
      'retenta',
      (tester) async {
        var failing = true;
        var calls = 0;
        await _pumpSheet(
          tester,
          group: groupWithChords([_chord('Cifra I', 'k1')]),
          overrides: [
            availableChordsProvider.overrideWith((ref, groupId) async {
              calls++;
              if (failing) throw Exception('sem rede');
              return [_chord('Cifra I', 'k1')];
            }),
          ],
        );

        // Erro não some com a lista: a linha de retry ocupa o lugar da cifra.
        expect(
          find.text('Cifra indisponível · tentar de novo'),
          findsOneWidget,
        );
        expect(find.text('Cifra I'), findsNothing);

        final callsBeforeRetry = calls;
        failing = false;
        await tester.tap(find.text('Cifra indisponível · tentar de novo'));
        await tester.pumpAndSettle();

        expect(calls, greaterThan(callsBeforeRetry));
        expect(find.text('Cifra indisponível · tentar de novo'), findsNothing);
        expect(find.text('Cifra I'), findsOneWidget);
      },
    );
  });

  group('gestos', () {
    LouvorGroup groupWithGestures(List<GestureMaterial> gestures) {
      return LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: const [],
        gestureMaterials: gestures,
      );
    }

    GestureMaterial gesture([
      String key = 'm1.gestures',
      String categoria = 'Gestos',
    ]) => GestureMaterial(
      gestureId: encodePdfId('assets/praises/p1/$key'),
      r2Key: 'assets/praises/p1/$key',
      nome: 'N',
      numero: '1',
      groupId: 'p1',
      categoria: categoria,
      classificacao: 'x',
      author: '',
    );

    testWidgets(
      'lista o documento de gestos com ícone pan_tool e rótulo Gestos',
      (tester) async {
        await _pumpSheet(tester, group: groupWithGestures([gesture()]));

        // Rótulo da seção + categoria do tile.
        expect(find.text('Gestos'), findsWidgets);
        expect(find.byIcon(Icons.pan_tool_outlined), findsOneWidget);
      },
    );

    testWidgets(
      'toque no gesto chama onMaterialSelected com GestureMaterialRef',
      (tester) async {
        final opener = _OpenMaterialSpy();
        await _pumpSheet(
          tester,
          group: groupWithGestures([gesture()]),
          opener: opener,
        );

        await tester.tap(find.byIcon(Icons.pan_tool_outlined));
        await tester.pumpAndSettle();

        expect(opener.opened, isA<GestureMaterialRef>());
      },
    );

    testWidgets(
      'PDF com gestos vira duas abas; Extraídos lista o documento',
      (tester) async {
        final group = LouvorGroup(
          groupId: 'g1',
          numero: '692',
          nome: 'Comigo habita',
          sections: LouvorGroup.fromLouvores([
            _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
          ]).first.sections,
          gestureMaterials: [
            gesture('m1.gestures', 'Gestos 1'),
            gesture('m2.gestures', 'Gestos 2'),
          ],
        );

        await _pumpSheet(tester, group: group);

        expect(find.text('PDFs'), findsOneWidget);
        expect(find.text('Extraídos'), findsOneWidget);
        expect(find.byIcon(Icons.pan_tool_outlined), findsNothing);

        await tester.tap(find.text('Extraídos'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.pan_tool_outlined), findsNWidgets(2));
        expect(find.text('Partitura'), findsNothing);
      },
    );
  });

  group('áudio', () {
    testWidgets('não mostra autor no subtítulo e abre pelo opener', (tester) async {
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'pdf1')],
        audioTracks: const [_track, _track2],
      ).first;

      await _pumpSheet(tester, group: group, opener: opener);

      expect(find.text('Áudio'), findsOneWidget);
      expect(find.text('Playback'), findsNothing);

      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();

      expect(find.text('Playback'), findsOneWidget);
      expect(find.text('CIAS'), findsNothing);

      await tester.tap(find.text('Playback'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<AudioMaterial>());
      expect(opener.opened!.id, 'audio1');
    });

    testWidgets('aba com 1 material abre direto pelo opener ao tocar na aba', (
      tester,
    ) async {
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup.fromLouvores(
        [
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
          _pdf(categoria: 'Cifra I', pdfId: 'pdf2'),
        ],
        audioTracks: const [_track],
      ).first;

      await _pumpSheet(tester, group: group, opener: opener);

      expect(find.text('Áudio'), findsOneWidget);
      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();

      expect(opener.opened, isA<AudioMaterial>());
      expect(opener.opened!.id, 'audio1');
    });

    testWidgets('toque leva a fila inteira do grupo, não só a faixa', (
      tester,
    ) async {
      const segunda = AudioTrack(
        audioId: 'audio2',
        r2Key: 'audio-key-2',
        nome: 'Comigo habita',
        numero: '692',
        groupId: 'g1',
        categoria: 'Instrumental',
        classificacao: 'Básico',
      );
      const terceira = AudioTrack(
        audioId: 'audio3',
        r2Key: 'audio-key-3',
        nome: 'Comigo habita',
        numero: '692',
        groupId: 'g1',
        categoria: 'Coral',
        classificacao: 'Básico',
      );
      final opener = _OpenMaterialSpy();
      final group = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'pdf1')],
        audioTracks: const [_track, segunda, terceira],
      ).first;

      await _pumpSheet(tester, group: group, opener: opener);

      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Instrumental'));
      await tester.pumpAndSettle();

      expect(opener.opened!.id, 'audio2');
      expect(opener.openedQueue?.map((t) => t.audioId).toList(), [
        'audio1',
        'audio2',
        'audio3',
      ]);
    });

    testWidgets('grupo sem áudio não mostra o cabeçalho Áudio', (tester) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.text('Áudio'), findsNothing);
    });
  });

  group('ações de trailing', () {
    final extracted = <CatalogMaterial>[
      ChordMaterialRef(_chord('Cifra extraída', 'm1.chord')),
      const GestureMaterialRef(
        GestureMaterial(
          gestureId: 'gesture-1',
          r2Key: 'm1.gestures',
          nome: 'Comigo habita',
          numero: '692',
          groupId: 'g1',
          categoria: 'Gesto extraído',
          classificacao: 'Básico',
        ),
      ),
      const LyricsMaterial(
        praiseId: 'g1',
        nome: 'Comigo habita',
        numero: '692',
      ),
    ];

    for (final material in [
      PdfMaterial(_pdf(categoria: 'Cifra', pdfId: 'pdf2')),
      const AudioMaterial(_track),
      ...extracted,
    ]) {
      testWidgets('${material.kind}: troca preserva a posição e não adiciona', (
        tester,
      ) async {
        const before = PlaylistEntry(id: 'before', kind: MaterialKind.pdf);
        const current = PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf);
        const after = PlaylistEntry(id: 'after', kind: MaterialKind.audio);
        final editor = _RecordingActiveEditor(
          initialEntries: [before, current, after],
        );
        final group = LouvorGroup(
          groupId: 'g1',
          numero: '692',
          nome: 'Comigo habita',
          sections: LouvorGroup.fromLouvores([
            _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
            if (material case PdfMaterial(:final louvor)) louvor,
          ]).single.sections,
          extras: [if (material is! PdfMaterial) material],
        );
        await _pumpSheet(
          tester,
          group: group,
          editor: () => editor,
          opener: _OpenMaterialSpy(),
          overrides: [
            availableChordsProvider.overrideWith(
              (ref, groupId) async => group.chordMaterials,
            ),
          ],
        );

        final tab = switch (material.kind) {
          MaterialKind.audio => 'Áudio',
          MaterialKind.chord => 'Extraídos',
          MaterialKind.gesture => 'Extraídos',
          MaterialKind.lyrics => 'Extraídos',
          _ => null,
        };
        if (tab != null) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
        }

        expect(find.byType(CarouselLouvorAddButton), findsNothing);
        final swap = find.descendant(
          of: find.widgetWithText(ListTile, material.categoria),
          matching: find.byTooltip('Trocar material'),
        );
        expect(swap, findsOneWidget);
        expect(
          find.descendant(
            of: swap,
            matching: find.byIcon(Icons.change_circle_outlined),
          ),
          findsOneWidget,
        );
        await tester.tap(swap);
        await tester.pumpAndSettle();

        final replacement = PlaylistEntry(id: material.id, kind: material.kind);
        expect(editor.replaced, [(key: 'pdf1', entry: replacement)]);
        expect(editor.entries, [before, replacement, after]);
        expect(editor.added, isEmpty);
        expect(find.byTooltip('Remover da lista'), findsOneWidget);
        expect(find.byType(MaterialSheet), findsOneWidget);
      });
    }

    testWidgets('adicionar atualiza as alternativas para troca sem fechar', (
      tester,
    ) async {
      const other = PlaylistEntry(id: 'other', kind: MaterialKind.audio);
      final editor = _RecordingActiveEditor(initialEntries: [other]);
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
      ]).single;
      await _pumpSheet(tester, group: group, editor: () => editor);
      expect(find.byType(CarouselLouvorAddButton), findsNWidgets(2));

      await tester.tap(find.byType(CarouselLouvorAddButton).first);
      await tester.pumpAndSettle();

      expect(find.byType(CarouselLouvorAddButton), findsNothing);
      expect(find.byTooltip('Remover da lista'), findsOneWidget);
      expect(find.byTooltip('Trocar material'), findsOneWidget);
      await tester.tap(find.byTooltip('Trocar material'));
      await tester.pumpAndSettle();
      expect(editor.entries, [
        other,
        const PlaylistEntry(id: 'pdf2', kind: MaterialKind.pdf),
      ]);
      expect(editor.added, hasLength(1));
    });

    testWidgets('reconhece material do praise mesmo fora do grupo exibido', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor(
        initialEntries: const [
          PlaylistEntry(id: 'audio1', kind: MaterialKind.audio),
        ],
      );
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).single;
      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        overrides: [
          coldigomCatalogSourceProvider.overrideWithValue(
            const ColdigomCatalogSource(audioTracks: {'audio1': _track}),
          ),
        ],
      );

      expect(find.byType(CarouselLouvorAddButton), findsNothing);
      await tester.tap(find.byTooltip('Trocar material'));
      await tester.pumpAndSettle();
      expect(editor.entries, [
        const PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf),
      ]);
      expect(editor.added, isEmpty);
    });

    for (final storageUnavailable in [false, true]) {
      testWidgets(
        'troca sem ${storageUnavailable ? 'storage' : 'entrada'} informa falha sem adicionar',
        (tester) async {
          const current = PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf);
          final editor = _RecordingActiveEditor(
            initialEntries: [current],
            replaceResult: false,
            replaceThrows: storageUnavailable,
          );
          await _pumpSheet(
            tester,
            group: LouvorGroup.fromLouvores([
              _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
              _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
            ]).single,
            editor: () => editor,
          );
          await tester.tap(find.byTooltip('Trocar material'));
          await tester.pumpAndSettle();

          expect(editor.entries, [current]);
          expect(editor.added, isEmpty);
          expect(
            find.text(
              storageUnavailable
                  ? 'Armazenamento local indisponível. Listas não podem ser salvas.'
                  : 'Não foi possível encontrar. O item pode ter sido removido.',
            ),
            findsOneWidget,
          );
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(find.byTooltip('Trocar material'), findsOneWidget);
        },
      );
    }

    for (final material in extracted) {
      LouvorGroup extractedGroup() => LouvorGroup(
        groupId: 'g1',
        numero: '692',
        nome: 'Comigo habita',
        sections: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).single.sections,
        extras: [material],
      );

      final tabLabel = switch (material.kind) {
        MaterialKind.chord => 'Extraídos',
        MaterialKind.gesture => 'Extraídos',
        MaterialKind.lyrics => 'Extraídos',
        _ => throw StateError('não é extraído'),
      };

      testWidgets('${material.kind}: aba unitária permite adicionar e abrir', (
        tester,
      ) async {
        final editor = _RecordingActiveEditor();
        final opener = _OpenMaterialSpy();
        await _pumpSheet(
          tester,
          group: extractedGroup(),
          editor: () => editor,
          opener: opener,
        );

        await tester.tap(find.text(tabLabel));
        await tester.pumpAndSettle();
        expect(opener.opened, isNull);
        expect(find.byType(CarouselLouvorAddButton), findsOneWidget);

        await tester.tap(find.byType(CarouselLouvorAddButton));
        await tester.pumpAndSettle();
        expect(editor.added.single, (
          id: material.id,
          kind: material.kind,
          allowDuplicate: false,
        ));
        expect(find.byType(MaterialSheet), findsOneWidget);

        await tester.tap(find.widgetWithText(ListTile, material.categoria));
        await tester.pumpAndSettle();
        expect(opener.opened?.id, material.id);
      });

      testWidgets('${material.kind}: já adicionado permite remover', (
        tester,
      ) async {
        final editor = _RecordingActiveEditor();
        await _pumpSheet(
          tester,
          group: extractedGroup(),
          editor: () => editor,
          activeEntries: [
            ActiveEntry(
              index: 0,
              entry: PlaylistEntry(id: material.id, kind: material.kind),
              key: material.id,
            ),
          ],
        );

        await tester.tap(find.text(tabLabel));
        await tester.pumpAndSettle();
        expect(find.byType(CarouselLouvorAddButton), findsNothing);
        await tester.tap(find.byTooltip('Remover da lista'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();
        expect(editor.removed, [material.id]);
      });

      testWidgets('${material.kind}: sem edição não mostra ações', (
        tester,
      ) async {
        await _pumpSheet(
          tester,
          group: LouvorGroup(
            groupId: 'g1',
            numero: '692',
            nome: 'Comigo habita',
            sections: const [],
            extras: [material],
          ),
          canAddToPlaylist: false,
        );
        expect(
          find.widgetWithText(ListTile, material.categoria),
          findsOneWidget,
        );
        expect(find.byType(CarouselLouvorAddButton), findsNothing);
        expect(find.byTooltip('Remover da lista'), findsNothing);
      });
    }
    testWidgets('+ do PDF e do áudio entram pelo editor com o kind certo', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor();
      final group = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'pdf1')],
        audioTracks: const [_track, _track2],
      ).first;

      await _pumpSheet(tester, group: group, editor: () => editor);

      expect(find.byType(CarouselLouvorAddButton), findsOneWidget);

      await tester.tap(find.byType(CarouselLouvorAddButton));
      await tester.pumpAndSettle();
      expect(editor.added, [
        (id: 'pdf1', kind: MaterialKind.pdf, allowDuplicate: false),
      ]);

      // O + não fecha o sheet.
      expect(find.text('Partitura'), findsOneWidget);

      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CarouselLouvorAddButton).first);
      await tester.pumpAndSettle();
      expect(editor.added.last, (
        id: 'audio1',
        kind: MaterialKind.audio,
        allowDuplicate: false,
      ));
      expect(find.text('Playback'), findsOneWidget);
    });

    testWidgets('material já na lista mostra × e remove após confirmar', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor();
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        activeEntries: const [
          ActiveEntry(
            index: 0,
            entry: PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf),
            key: 'pdf1',
          ),
        ],
      );

      expect(find.byType(CarouselLouvorAddButton), findsNothing);
      expect(find.text('Adicionar de novo'), findsNothing);
      expect(find.byTooltip('Remover da lista'), findsOneWidget);

      await tester.tap(find.byTooltip('Remover da lista'));
      await tester.pumpAndSettle();

      expect(find.text('Remover da lista?'), findsOneWidget);
      expect(find.text('«Partitura» sai da lista ativa.'), findsOneWidget);

      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(editor.removed, ['pdf1']);
      expect(editor.added, isEmpty);
      expect(find.text('Removido da lista'), findsOneWidget);
    });

    testWidgets('cancelar a confirmação não remove nada', (tester) async {
      final editor = _RecordingActiveEditor();
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        activeEntries: const [
          ActiveEntry(
            index: 0,
            entry: PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf),
            key: 'pdf1',
          ),
        ],
      );

      await tester.tap(find.byTooltip('Remover da lista'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(editor.removed, isEmpty);
      expect(find.text('Remover da lista?'), findsNothing);
      // O sheet continua aberto, com o × no lugar.
      expect(find.byTooltip('Remover da lista'), findsOneWidget);
    });

    testWidgets('remover sem storage vira a snackbar de storage', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor(removeThrows: true);
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        activeEntries: const [
          ActiveEntry(
            index: 0,
            entry: PlaylistEntry(id: 'pdf1', kind: MaterialKind.pdf),
            key: 'pdf1',
          ),
        ],
      );

      await tester.tap(find.byTooltip('Remover da lista'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('Removido da lista'), findsNothing);
      expect(
        find.text(
          'Armazenamento local indisponível. Listas não podem ser salvas.',
        ),
        findsOneWidget,
      );
    });

    // A8: enquanto o Isar ainda **abre** (web fria), o `+` não pré-julga o
    // storage no toque — quem decide é o editor, que espera a abertura.
    testWidgets('com o Isar abrindo, o + entra pelo editor sem pré-julgar', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor();
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        isarStatus: IsarStatus.opening,
      );

      await tester.tap(find.byType(CarouselLouvorAddButton));
      await tester.pumpAndSettle();

      expect(editor.added, hasLength(1));
      expect(find.text('Adicionado à seleção'), findsOneWidget);
      expect(
        find.text(
          'Armazenamento local indisponível. Listas não podem ser salvas.',
        ),
        findsNothing,
      );
    });

    testWidgets('storageUnavailable do editor vira a snackbar de storage', (
      tester,
    ) async {
      final editor = _RecordingActiveEditor(
        outcome: AddToActiveOutcome.storageUnavailable,
      );
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(
        tester,
        group: group,
        editor: () => editor,
        isarStatus: IsarStatus.opening,
      );

      await tester.tap(find.byType(CarouselLouvorAddButton));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Armazenamento local indisponível. Listas não podem ser salvas.',
        ),
        findsOneWidget,
      );
      expect(find.text('Adicionado à seleção'), findsNothing);
    });

    testWidgets('canAddToPlaylist falso esconde todos os +', (tester) async {
      final group = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'pdf1')],
        audioTracks: const [_track, _track2],
      ).first;

      await _pumpSheet(
        tester,
        group: group,
        canAddToPlaylist: false,
        playlists: _RecordingPlaylistsNotifier.new,
      );

      expect(find.byType(CarouselLouvorAddButton), findsNothing);
      await tester.tap(find.text('Áudio'));
      await tester.pumpAndSettle();
      expect(find.byType(CarouselLouvorAddButton), findsNothing);
    });
  });

  group('LouvorGroupCard abre o mesmo sheet nos dois acervos', () {
    Future<void> pumpCard(
      WidgetTester tester, {
      required LouvorGroup group,
      Map<String, ColdigomPraiseMetadata> praiseMeta = const {},
    }) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isarAvailableProvider.overrideWithValue(true),
            activeEntriesProvider.overrideWithValue(const []),
            playlistsProvider.overrideWith(_RecordingPlaylistsNotifier.new),
            coldigomPraiseMetaCacheProvider.overrideWith(
              () => _SeededPraiseMetaCache(praiseMeta),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('pt'),
            home: Scaffold(body: LouvorGroupCard(group: group)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Comigo habita').first);
      await tester.pumpAndSettle();
    }

    testWidgets('grupo PLPCG abre o MaterialSheet', (tester) async {
      await pumpCard(
        tester,
        group: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
          _pdf(categoria: 'Cifra', pdfId: 'pdf2'),
        ]).first,
      );

      expect(find.byType(MaterialSheet), findsOneWidget);
      expect(find.text('Partitura'), findsOneWidget);
      expect(find.text('Tom'), findsNothing);
    });

    testWidgets('grupo Coldigom abre o mesmo sheet, com o cabeçalho de meta', (
      tester,
    ) async {
      await pumpCard(
        tester,
        group: LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
          _pdf(categoria: 'Cifra I', pdfId: 'pdf2'),
        ]).first,
        // Grupo sem coldigomMeta: groupWithColdigomMeta anexa o do cache.
        praiseMeta: const {
          'g1': ColdigomPraiseMetadata(name: 'Comigo habita', tonality: 'Dm'),
        },
      );

      expect(find.byType(MaterialSheet), findsOneWidget);
      expect(find.text('Tom'), findsOneWidget);
      expect(find.text('Dm'), findsOneWidget);
    });
  });

  group('contribuições (Tarefa 5)', () {
    testWidgets('header tem o botão Reportar com tooltip', (tester) async {
      final group = LouvorGroup.fromLouvores([
        _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
      ]).first;

      await _pumpSheet(tester, group: group);

      expect(find.byTooltip('Reportar'), findsOneWidget);
    });

    testWidgets(
      'toque no Reportar abre o formulário com o alvo certo antes de fechar '
      'o sheet',
      (tester) async {
        // `openContribute` precisa achar um `GoRouter` a partir do `context`
        // do sheet — diferente do `_pumpSheet` genérico, aqui a árvore
        // precisa de um router de verdade com `/contribuir` de destino.
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final group = LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first;

        Map<String, String>? capturedQuery;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => showMaterialSheet(context, ref, group),
                    child: const Text('abrir'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RoutePaths.contribute,
              builder: (context, state) {
                capturedQuery = state.uri.queryParameters;
                return const Scaffold(body: Text('stub-contribuir'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isarStatusProvider.overrideWithValue(IsarStatus.available),
              activeEntriesProvider.overrideWithValue(const []),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        expect(find.byType(MaterialSheet), findsOneWidget);

        await tester.tap(find.byTooltip('Reportar'));
        await tester.pumpAndSettle();

        // Se o `pop` tivesse rodado antes do `push` (ordem errada), o
        // `context` do sheet já estaria morto quando `openContribute`
        // tentasse achar o `GoRouter` — a navegação não teria acontecido e
        // o stub abaixo não apareceria.
        expect(find.text('stub-contribuir'), findsOneWidget);
        expect(find.byType(MaterialSheet), findsNothing);
        expect(capturedQuery?['source'], 'coldigom');
        expect(capturedQuery?['praiseId'], 'g1');
      },
    );

    testWidgets(
      'botão de expandir tem ícone diagonal, distância segura do fechar e navega para /louvor/:id',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final group = LouvorGroup.fromLouvores([
          _pdf(categoria: 'Partitura', pdfId: 'pdf1'),
        ]).first;

        String? navigatedRoute;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => showMaterialSheet(context, ref, group),
                    child: const Text('abrir'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/louvor/:id',
              builder: (context, state) {
                navigatedRoute = state.uri.toString();
                return const Scaffold(body: Text('tela-louvor'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isarStatusProvider.overrideWithValue(IsarStatus.available),
              activeEntriesProvider.overrideWithValue(const []),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        expect(find.byType(MaterialSheet), findsOneWidget);

        // Verifica a presença do botão com o ícone de setas diagonais (open_in_full)
        final expandFinder = find.byIcon(Icons.open_in_full);
        final closeFinder = find.byIcon(Icons.close);
        final reportFinder = find.byIcon(Icons.handshake_outlined);

        expect(expandFinder, findsOneWidget);
        expect(closeFinder, findsOneWidget);
        expect(reportFinder, findsOneWidget);

        // Verifica que o botão de expandir não está colado ao de fechar (separados pelo botão de reportar)
        final expandOffset = tester.getCenter(expandFinder);
        final reportOffset = tester.getCenter(reportFinder);
        final closeOffset = tester.getCenter(closeFinder);

        expect(expandOffset.dx < reportOffset.dx, isTrue);
        expect(reportOffset.dx < closeOffset.dx, isTrue);
        // Distância horizontal entre expandir e fechar deve ser superior a 60px para evitar misclick
        expect((closeOffset.dx - expandOffset.dx).abs(), greaterThan(60));

        // Toque no botão de expandir
        await tester.tap(expandFinder);
        await tester.pumpAndSettle();

        expect(find.text('tela-louvor'), findsOneWidget);
        expect(find.byType(MaterialSheet), findsNothing);
        expect(navigatedRoute, '/louvor/g1');
      },
    );
  });

  group('tutorial no MaterialSheet', () {
    testWidgets('contém os alvos de tutorial e toque no botão info dispara o tutorial', (tester) async {
      final testGroup = LouvorGroup.fromLouvores(
        [_pdf(categoria: 'Partitura', pdfId: 'p1')],
        chordMaterials: [_chord('Cifra 1', 'k1')],
      ).first;

      await _pumpSheet(
        tester,
        group: testGroup,
        overrides: [
          chordSongProvider.overrideWith((ref, r2Key) async => song),
        ],
      );

      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'material-sheet-info',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'material-sheet-contribute',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'material-sheet-tabs',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'material-sheet-add-playlist',
        ),
        findsOneWidget,
      );

      // Toque no botão de info inicia o tutorial
      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();

      expect(find.text('Formatos Disponíveis'), findsOneWidget);
    });
  });
}
