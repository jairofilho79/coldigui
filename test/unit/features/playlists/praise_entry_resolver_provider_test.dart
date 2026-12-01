import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/features/coldigom/data/providers/coldigom_remote_providers.dart';
import 'package:coldigui/features/coldigom/data/datasources/coldigom_remote_datasource.dart';
import 'package:coldigui/features/chords/domain/entities/chord_material.dart';
import 'package:coldigui/features/material_kind_prefs/domain/entities/material_kind_prefs.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import 'package:coldigui/features/playlists/domain/entities/playlist_entry.dart';
import 'package:coldigui/features/playlists/domain/ports/praise_entry_resolver.dart';
import 'package:coldigui/features/playlists/presentation/providers/praise_entry_resolver_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';

import '../../../helpers/material_kind_prefs_test_helpers.dart';
import '../../../helpers/praise_share_fixtures.dart';

class _FakeColdigomRemoteDatasource extends ColdigomRemoteDatasource {
  _FakeColdigomRemoteDatasource({
    this.shortIdMap = const {},
    this.pdfIdMap = const {},
  }) : super(Dio());

  final Map<String, String> shortIdMap;
  final Map<String, String> pdfIdMap;
  List<String>? requestedShortIds;
  List<String>? requestedPdfIds;

  @override
  Future<Map<String, String>> resolveLegacyShortIds(
    Iterable<String> legacyShortIds,
  ) async {
    requestedShortIds = List.of(legacyShortIds);
    return shortIdMap;
  }

  @override
  Future<Map<String, String>> resolveLegacyPdfIds(
    Iterable<String> legacyPdfIds,
  ) async {
    requestedPdfIds = List.of(legacyPdfIds);
    return pdfIdMap;
  }
}

void main() {
  final pdfId = praiseMaterialId('p1', 'partitura.pdf');
  final audioId = praiseMaterialId('p1', 'audio.mp3');
  final index = praiseIndex([
    praiseGroup(
      praiseId: 'p1',
      shortId: '0a1',
      pdfs: [praisePdf(praiseId: 'p1', pdfId: pdfId, materialKindId: 'k-part')],
      audios: [
        praiseAudio(
          praiseId: 'p1',
          audioId: audioId,
          materialKindId: 'k-audio',
        ),
      ],
      chords: [
        ChordMaterial(
          chordId: 'chord1',
          r2Key: 'assets/praises/p1/cifra.chord',
          nome: 'Louvor p1',
          numero: '001',
          groupId: 'p1',
          categoria: 'Cifra',
          classificacao: 'Coro',
          materialKindId: 'k-part',
        ),
      ],
      withLyrics: true,
    ),
  ]);

  Future<PraiseEntryResolver> load(MaterialKindPrefs prefs) {
    final c = ProviderContainer(
      overrides: [
        coldigomSearchIndexProvider.overrideWithValue(index),
        materialKindPrefsProvider.overrideWith(
          () => FixedMaterialKindPrefsNotifier(prefs),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c.read(praiseEntryResolverLoaderProvider)();
  }

  test('import não escolhe áudio favorito legado em vez do PDF', () async {
    final resolve = await load(
      MaterialKindPrefs.validated(
        kindIds: const ['k-audio'],
        updatedAt: DateTime.utc(2026, 9, 23),
      ),
    );
    expect(resolve('0a1'), PlaylistEntry(id: pdfId, kind: MaterialKind.pdf));
  });

  test('import aguarda e usa categoria e formato do mesmo documento', () async {
    final resolve = await load(
      MaterialKindPrefs.validated(
        kindIds: const ['k-part'],
        preferredTypeByKind: const {'k-part': 'chord'},
        updatedAt: DateTime.utc(2026, 11, 4),
      ),
    );
    expect(
      resolve('0a1'),
      const PlaylistEntry(id: 'chord1', kind: MaterialKind.chord),
    );
  });

  test('import usa a chave sintética da Letra favorita', () async {
    final resolve = await load(
      MaterialKindPrefs.validated(
        kindIds: const ['type:lyrics'],
        updatedAt: DateTime.utc(2026, 11, 4),
      ),
    );
    expect(
      resolve('0a1'),
      const PlaylistEntry(id: 'lyrics:p1', kind: MaterialKind.lyrics),
    );
  });

  test('import sem login: PDF principal', () async {
    final resolve = await load(MaterialKindPrefs.empty);
    expect(resolve('0a1'), PlaylistEntry(id: pdfId, kind: MaterialKind.pdf));
  });

  test('token desconhecido → null', () async {
    final resolve = await load(MaterialKindPrefs.empty);
    expect(resolve('fff'), isNull);
  });

  test(
    'resolvedor legado mapeia material atual, preserva ordem e repetições',
    () async {
      final secondPdfId = praiseMaterialId('p2', 'partitura.pdf');
      final legacyIndex = praiseIndex([
        praiseGroup(
          praiseId: 'p1',
          shortId: '0a1',
          pdfs: [praisePdf(praiseId: 'p1', pdfId: pdfId)],
        ),
        praiseGroup(
          praiseId: 'p2',
          shortId: '0c3',
          pdfs: [praisePdf(praiseId: 'p2', pdfId: secondPdfId)],
        ),
      ]);
      final remote = _FakeColdigomRemoteDatasource(
        shortIdMap: {'0a53': pdfId, '0616': secondPdfId},
      );
      final c = ProviderContainer(
        overrides: [
          coldigomSearchIndexProvider.overrideWithValue(legacyIndex),
          coldigomRemoteDatasourceProvider.overrideWithValue(remote),
          materialKindPrefsProvider.overrideWith(
            () => FixedMaterialKindPrefsNotifier(MaterialKindPrefs.empty),
          ),
        ],
      );
      addTearDown(c.dispose);

      final resolve = await c.read(legacyPlaylistEntryResolverLoaderProvider)();
      final entries = await resolve.resolveShortIds(const [
        '0a53',
        'ffff',
        '0616',
        '0a53',
      ]);

      expect(remote.requestedShortIds, ['0a53', 'ffff', '0616', '0a53']);
      expect(entries, [
        PlaylistEntry(id: pdfId, kind: MaterialKind.pdf),
        null,
        PlaylistEntry(id: secondPdfId, kind: MaterialKind.pdf),
        PlaylistEntry(id: pdfId, kind: MaterialKind.pdf),
      ]);
    },
  );

  test('resolvedor legado longo usa o mapa por pdfId', () async {
    final remote = _FakeColdigomRemoteDatasource(
      pdfIdMap: {'pdf-antigo': pdfId},
    );
    final c = ProviderContainer(
      overrides: [
        coldigomSearchIndexProvider.overrideWithValue(index),
        coldigomRemoteDatasourceProvider.overrideWithValue(remote),
        materialKindPrefsProvider.overrideWith(
          () => FixedMaterialKindPrefsNotifier(MaterialKindPrefs.empty),
        ),
      ],
    );
    addTearDown(c.dispose);

    final resolve = await c.read(legacyPlaylistEntryResolverLoaderProvider)();

    expect(await resolve.resolvePdfIds(const ['pdf-antigo']), [
      PlaylistEntry(id: pdfId, kind: MaterialKind.pdf),
    ]);
    expect(remote.requestedPdfIds, ['pdf-antigo']);
  });
}
