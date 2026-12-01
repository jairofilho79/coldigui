import '../../../../core/logging/app_logger.dart';
import '../../../../core/utils/playlist_share_url_builder.dart';
import '../entities/saved_playlist.dart';
import '../exceptions/invalid_share_playlist_exception.dart';
import '../exceptions/legacy_share_link_exception.dart';
import '../ports/praise_entry_resolver.dart';
import '../repositories/playlist_repository.dart';
import '../utils/content_fingerprint.dart';

final _log = AppLogger.of('playlists');

/// Resultado de [ImportSharedPlaylistFromUrl.call] (D7, spec C.2).
class ImportResult {
  const ImportResult({
    required this.playlist,
    required this.alreadyExisted,
    this.skippedCount = 0,
  });

  /// A lista salva — nova, ou a já existente reaproveitada.
  final SavedPlaylist playlist;

  /// `true` quando já havia uma lista salva com o mesmo conteúdo: nenhuma
  /// lista nova foi criada, [playlist] é a existente.
  final bool alreadyExisted;

  /// Tokens do link que não viraram entrada — louvor fora do catálogo local
  /// (ex.: mais novo que o dump de quem recebe) ou sem material adicionável
  /// (ex.: só letra). A UI avisa quantos ficaram de fora.
  final int skippedCount;
}

/// UC-07 — importar lista de um link por praise (spec fim-fonte-plpcg §4.3).
class ImportSharedPlaylistFromUrl {
  const ImportSharedPlaylistFromUrl(
    this._playlistRepository, {
    required this.loadPraiseEntryResolver,
    this.loadLegacyEntryResolver,
  });

  final PlaylistRepository _playlistRepository;
  final PraiseEntryResolverLoader loadPraiseEntryResolver;
  final LegacyPlaylistEntryResolverLoader? loadLegacyEntryResolver;

  /// Persiste a nova lista (ou reaproveita uma existente) e devolve o
  /// [ImportResult].
  ///
  /// Cada token do link vira a entrada escolhida pelo resolver correspondente:
  /// o atual por praise ou o crosswalk v1 por material. A seleção final usa o
  /// favorito da conta, senão PDF principal → único áudio → primeiro
  /// adicionável → cifra → gestos. Token desconhecido ou praise sem material
  /// adicionável é saltado e contado em [ImportResult.skippedCount];
  /// repetições ficam.
  ///
  /// **Dedupe por conteúdo (spec C.2):** antes de criar, procura entre as
  /// listas salvas e não apagadas uma com o mesmo [contentFingerprint]
  /// (`kind:id` por entrada, na ordem — o nome do link não entra na conta).
  /// Se existir, não cria: devolve a existente com `alreadyExisted: true`.
  ///
  /// [excludePlaylistId] tira da dedupe a lista na graça de uma exclusão
  /// adiada (C11), que o repositório ainda não sabe apagada.
  ///
  /// Lança [LegacyShareLinkException] para link antigo (§4.4) e
  /// [InvalidSharePlaylistException] sem token, com nome em branco ou sem
  /// nenhum token resolvido — inclusive quando o catálogo não chegou no prazo
  /// (§8).
  Future<ImportResult> call({
    required PlaylistShareParams params,
    String? excludePlaylistId,
  }) async {
    if (params.isLegacy) throw const LegacyShareLinkException();
    final nome = params.shareName.trim();
    // Sem token ou sem nome nem vale acordar o resolver, que espera o catálogo.
    if (!params.hasMaterial || nome.isEmpty) {
      throw const InvalidSharePlaylistException();
    }

    final resolvedEntries = await _resolveEntries(params);
    final entries = [for (final entry in resolvedEntries) ?entry];
    if (entries.isEmpty) throw const InvalidSharePlaylistException();
    final expectedCount =
        params.praiseShortIds.length +
        params.legacyShortIds.length +
        params.legacyPdfIds.length;
    final skipped = expectedCount - entries.length;
    if (skipped > 0) {
      _log.warn(
        'import: $skipped de $expectedCount louvores do '
        'link sem entrada — saltados',
      );
    }

    final fingerprint = contentFingerprint(entries);
    final saved = await _playlistRepository.getAll();
    for (final playlist in saved) {
      if (!playlist.salva || playlist.deletedAt != null) continue;
      if (playlist.playlistId == excludePlaylistId) continue;
      if (contentFingerprint(playlist.entries) == fingerprint) {
        return ImportResult(
          playlist: playlist,
          alreadyExisted: true,
          skippedCount: skipped,
        );
      }
    }

    final now = DateTime.now();
    final playlistId = await _playlistRepository.create(
      nome: nome,
      entries: entries,
      salva: true,
      savedAt: now,
    );
    final created = await _playlistRepository.getById(playlistId);
    return ImportResult(
      playlist: created!,
      alreadyExisted: false,
      skippedCount: skipped,
    );
  }

  Future<List<PlaylistEntry?>> _resolveEntries(
    PlaylistShareParams params,
  ) async {
    final resolved = <PlaylistEntry?>[];
    if (params.legacyShortIds.isNotEmpty) {
      final resolver = await _loadLegacyEntryResolver();
      resolved.addAll(await resolver.resolveShortIds(params.legacyShortIds));
    } else if (params.legacyPdfIds.isNotEmpty) {
      final resolver = await _loadLegacyEntryResolver();
      resolved.addAll(await resolver.resolvePdfIds(params.legacyPdfIds));
    } else {
      final resolve = await loadPraiseEntryResolver();
      resolved.addAll([for (final id in params.praiseShortIds) resolve(id)]);
    }

    final expectedCount =
        params.praiseShortIds.length +
        params.legacyShortIds.length +
        params.legacyPdfIds.length;
    if (resolved.length != expectedCount) {
      throw StateError(
        'resolvedor devolveu ${resolved.length} entradas para '
        '$expectedCount IDs',
      );
    }
    return resolved;
  }

  Future<LegacyPlaylistEntryResolver> _loadLegacyEntryResolver() async {
    final loader = loadLegacyEntryResolver;
    if (loader == null) {
      throw StateError('resolvedor de links PLPCG v1 não configurado');
    }
    return loader();
  }
}
