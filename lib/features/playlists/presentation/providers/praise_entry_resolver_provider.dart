import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../coldigom/data/datasources/coldigom_remote_datasource.dart';
import '../../../coldigom/data/providers/coldigom_providers.dart';
import '../../../coldigom/presentation/providers/await_coldigom_search_index.dart';
import '../../../coldigom/domain/search/coldigom_search_index.dart';
import '../../../material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import '../../domain/entities/playlist_entry.dart';
import '../../domain/ports/praise_entry_resolver.dart';
import '../utils/preferred_entry_for_praise.dart';

final _log = AppLogger.of('playlists');

/// Import de link por praise (spec fim-fonte-plpcg §4.3): espera o índice
/// ([awaitColdigomSearchIndex], prazo [sharedPlaylistCatalogTimeout]) e os
/// favoritos ([awaitFavoriteMaterialPreferences]) em paralelo, e resolve cada
/// token por [preferredEntryForPraise]. Token sem entrada vira log.
///
/// Sem `watch` de propósito: o `ref` fica estável durante a espera. Pela
/// mesma razão, quem usa só faz `read` deste provider — nunca `watch`/`listen`
/// (ver [awaitColdigomSearchIndex]).
final praiseEntryResolverLoaderProvider = Provider<PraiseEntryResolverLoader>((
  ref,
) {
  return () async {
    final (index, prefs) = await (
      awaitColdigomSearchIndex(ref),
      awaitFavoriteMaterialPreferences(ref),
    ).wait;
    return (praiseShortId) {
      final entry = preferredEntryForPraise(
        index,
        praiseShortId,
        rank: prefs.rank,
        preferredTypes: prefs.preferredTypeByKind,
      );
      if (entry == null) {
        _log.warn(
          index.groupByShortId(praiseShortId) == null
              ? 'praise $praiseShortId fora do catálogo — ignorado'
              : 'praise $praiseShortId sem material adicionável — ignorado',
        );
      }
      return entry;
    };
  };
});

/// Import de link PLPCG v1 (`?s=` ou `sharepdfs`): o crosswalk devolve o ID
/// encodificado do material Coldigom atual; o índice local resolve o grupo e
/// aplica a mesma preferência usada no link `?p=` atual.
final legacyPlaylistEntryResolverLoaderProvider =
    Provider<LegacyPlaylistEntryResolverLoader>((ref) {
      return () async {
        final (index, prefs) = await (
          awaitColdigomSearchIndex(ref),
          awaitFavoriteMaterialPreferences(ref),
        ).wait;
        return _LegacyPlaylistEntryResolver(
          remote: ref.read(coldigomRemoteDatasourceProvider),
          index: index,
          rank: prefs.rank,
          preferredTypes: prefs.preferredTypeByKind,
        );
      };
    });

class _LegacyPlaylistEntryResolver implements LegacyPlaylistEntryResolver {
  const _LegacyPlaylistEntryResolver({
    required this.remote,
    required this.index,
    required this.rank,
    required this.preferredTypes,
  });

  final ColdigomRemoteDatasource remote;
  final ColdigomSearchIndex index;
  final Map<String, int> rank;
  final Map<String, String> preferredTypes;

  @override
  Future<List<PlaylistEntry?>> resolveShortIds(List<String> shortIds) =>
      _resolve(shortIds, remote.resolveLegacyShortIds);

  @override
  Future<List<PlaylistEntry?>> resolvePdfIds(List<String> pdfIds) =>
      _resolve(pdfIds, remote.resolveLegacyPdfIds);

  Future<List<PlaylistEntry?>> _resolve(
    List<String> ids,
    Future<Map<String, String>> Function(Iterable<String>) crosswalk,
  ) async {
    final mapped = await crosswalk(ids);
    return [for (final id in ids) _entryForMappedMaterial(id, mapped[id])];
  }

  PlaylistEntry? _entryForMappedMaterial(String legacyId, String? materialId) {
    if (materialId == null) {
      _log.warn('crosswalk PLPCG não conhece $legacyId — ignorado');
      return null;
    }
    final group = index.groupForMaterialId(materialId);
    if (group == null) {
      _log.warn(
        'crosswalk de $legacyId aponta material fora do catálogo — ignorado',
      );
      return null;
    }
    final entry = preferredEntryForGroup(
      group,
      rank: rank,
      preferredTypes: preferredTypes,
    );
    if (entry == null) {
      _log.warn('praise mapeado de $legacyId sem material — ignorado');
    }
    return entry;
  }
}
