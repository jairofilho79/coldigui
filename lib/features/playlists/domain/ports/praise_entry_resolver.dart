import '../entities/playlist_entry.dart';

/// `shortId` de praise → a entrada que o import grava (spec fim-fonte-plpcg
/// §4.3), com o material já escolhido: favorito da conta, senão PDF
/// principal → único áudio → primeiro adicionável → primeira cifra →
/// primeiro documento de gestos. `null` = token desconhecido no catálogo ou
/// praise sem material adicionável (ex.: só letra) — o import salta.
typedef PraiseEntryResolver = PlaylistEntry? Function(String praiseShortId);

/// Espera o catálogo local (com prazo) e os favoritos e devolve o
/// [PraiseEntryResolver]. Com o prazo esgotado — ou com a sync do catálogo
/// falhada sem nada local —, o resolver devolve `null` para tudo, e o import
/// vira «link inválido» (§8).
typedef PraiseEntryResolverLoader = Future<PraiseEntryResolver> Function();

/// Resolve os dois formatos importáveis do PLPCG v1 em uma única chamada ao
/// crosswalk. Cada posição da saída corresponde à entrada da lista, inclusive
/// quando o valor é `null` (ID desconhecido/material sem entrada adicionável).
abstract interface class LegacyPlaylistEntryResolver {
  Future<List<PlaylistEntry?>> resolveShortIds(List<String> shortIds);

  Future<List<PlaylistEntry?>> resolvePdfIds(List<String> pdfIds);
}

typedef LegacyPlaylistEntryResolverLoader =
    Future<LegacyPlaylistEntryResolver> Function();
