import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/safe_query_parameters.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';

import '../../features/coldigom/domain/utils/praise_short_id.dart';

/// `shortId` de praise válido (spec fim-fonte-plpcg §4.1): **string** hex
/// minúscula de 3 a 8 caracteres. Nunca é número — `"000"` é um id.
///
/// Delega em `normalizePraiseShortId` (plano 1, `praise_short_id.dart`) — uma
/// fonte só para o padrão `[0-9a-f]{3,8}`.
bool isPraiseShortId(Object? value) =>
    value is String && normalizePraiseShortId(value) == value;

/// Lê o param `p`: `trim`, maiúsculas viram minúsculas, token fora do padrão
/// é ignorado; ordem e repetições ficam (a lista pode repetir um louvor).
List<String> decodePraiseShareIds(String raw) => [
  for (final part in raw.split('-')) ?normalizePraiseShortId(part),
];

final RegExp _legacyShortIdPattern = RegExp(r'^[0-9a-f]{4,8}$');

/// `shortId` do material PLPCG v1. Diferente do `shortId` de praise v2:
/// o contrato antigo garantia 4 a 8 caracteres hexadecimais.
String? _normalizeLegacyShortId(String raw) {
  final value = raw.trim().toLowerCase();
  return _legacyShortIdPattern.hasMatch(value) ? value : null;
}

List<String> decodeLegacyShortShareIds(String raw) => [
  for (final part in raw.split('-')) ?_normalizeLegacyShortId(part),
];

/// IDs Base64 do formato longo v1. Um `+` cru chega como espaço pela regra de
/// `application/x-www-form-urlencoded`; Base64 nunca contém espaços, então a
/// conversão inversa restaura links realmente antigos.
List<String> decodeLegacyPdfShareIds(String raw) => [
  for (final part in raw.split(','))
    if (part.trim().isNotEmpty) part.trim().replaceAll(' ', '+'),
];

/// Monta `/?p=…&n=…` (spec fim-fonte-plpcg §4.1).
///
/// Lança [ArgumentError] com [praiseShortIds] vazio, com um token que não é
/// [isPraiseShortId] (quem gera valida antes — aqui seria bug) ou com
/// [shareName] em branco.
String buildPraiseShareLocation({
  required List<String> praiseShortIds,
  required String shareName,
}) {
  if (praiseShortIds.isEmpty) {
    throw ArgumentError.value(
      praiseShortIds,
      'praiseShortIds',
      'must not be empty',
    );
  }
  final invalid = [
    for (final id in praiseShortIds)
      if (!isPraiseShortId(id)) id,
  ];
  if (invalid.isNotEmpty) {
    throw ArgumentError.value(invalid, 'praiseShortIds', 'invalid shortId');
  }
  if (shareName.trim().isEmpty) {
    throw ArgumentError.value(shareName, 'shareName', 'must not be empty');
  }
  return '${RoutePaths.home}'
      '?${UrlSyncParams.praiseItems}=${praiseShortIds.join('-')}'
      '&${UrlSyncParams.shortName}=${Uri.encodeComponent(shareName)}';
}

/// URL absoluta do link por praise ([origin] + [buildPraiseShareLocation]).
String buildPraiseShareUrl({
  required String origin,
  required List<String> praiseShortIds,
  required String shareName,
}) {
  final normalizedOrigin = origin.endsWith('/')
      ? origin.substring(0, origin.length - 1)
      : origin;
  return '$normalizedOrigin'
      '${buildPraiseShareLocation(praiseShortIds: praiseShortIds, shareName: shareName)}';
}

/// Params históricos removidos da URL depois de um import ou aviso.
const Set<String> legacyPlaylistShareParams = {
  UrlSyncParams.shortItems,
  UrlSyncParams.shareItems,
  UrlSyncParams.sharePdfs,
  UrlSyncParams.shareAudios,
  UrlSyncParams.shareName,
};

/// Params históricos que não têm tradutor no crosswalk PLPCG. `sharename`
/// sozinho nunca marca link; ele só acompanha `sharepdfs`.
const Set<String> _standaloneLegacyParams = {
  UrlSyncParams.shareItems,
  UrlSyncParams.shareAudios,
};

bool _isLegacyShareQuery(Map<String, String> query) =>
    query.keys.any(_standaloneLegacyParams.contains);

/// Link curto antigo `/l/<código>` (§4.4) — também só avisa.
bool _isLegacyShortLinkPath(Uri uri) => uri.path.startsWith('/l/');

/// Params de um link de lista (UC-07).
class PlaylistShareParams {
  /// Link atual por praise (`?p=…&n=…`). [praiseShortIds] validados.
  const PlaylistShareParams({
    required this.shareName,
    required this.praiseShortIds,
  }) : legacyShortIds = const [],
       legacyPdfIds = const [],
       isLegacy = false;

  /// Link curto do PLPCG v1 (`?s=…&n=…`) por `shortId` de material.
  const PlaylistShareParams.legacyPlpcgShortIds({
    required this.shareName,
    required this.legacyShortIds,
  }) : praiseShortIds = const [],
       legacyPdfIds = const [],
       isLegacy = false;

  /// Link longo do PLPCG v1 (`sharepdfs`/`sharename`) por `pdfId`.
  const PlaylistShareParams.legacyPlpcgPdfIds({
    required this.shareName,
    required this.legacyPdfIds,
  }) : praiseShortIds = const [],
       legacyShortIds = const [],
       isLegacy = false;

  /// Formato antigo sem tradutor suportado — não importa nada.
  const PlaylistShareParams.legacy()
    : shareName = '',
      praiseShortIds = const [],
      legacyShortIds = const [],
      legacyPdfIds = const [],
      isLegacy = true;

  /// Nome da lista (`n`).
  final String shareName;

  /// Tokens do `p`, na ordem, com repetições.
  final List<String> praiseShortIds;

  /// Tokens do `s` do v1, na ordem, com repetições.
  final List<String> legacyShortIds;

  /// `pdfId`s do `sharepdfs` do v1, na ordem, com repetições.
  final List<String> legacyPdfIds;

  /// `true` somente para formatos históricos sem importador suportado.
  final bool isLegacy;

  /// Há o que importar. Tokens inválidos transformam-se em link sem material,
  /// não em “não é link”.
  bool get hasMaterial =>
      praiseShortIds.isNotEmpty ||
      legacyShortIds.isNotEmpty ||
      legacyPdfIds.isNotEmpty;
}

/// Remove de [uri] os params de link de lista — `p`, `n` e os antigos.
Uri stripPlaylistShareParams(Uri uri) {
  final query = Map<String, String>.from(safeQueryParameters(uri))
    ..remove(UrlSyncParams.praiseItems)
    ..remove(UrlSyncParams.shortName)
    ..removeWhere((key, _) => legacyPlaylistShareParams.contains(key));
  if (query.isEmpty) {
    return uri.replace(queryParameters: const {});
  }
  return uri.replace(queryParameters: query);
}

/// Lê um link de lista em [uri].
///
/// - `p` presente → link por praise, mesmo sem token válido ou sem `n` (aí é
///   inválido e o import avisa — D.6 de 2026-09-13).
/// - `s` + `n` → IDs de material PLPCG v1;
/// - `sharepdfs` (+ `sharename`) → IDs longos PLPCG v1;
/// - sem `p`/`s`/`sharepdfs`, com path `/l/<código>`, `shareitems` ou
///   `shareaudios` → [PlaylistShareParams.legacy].
/// - senão `null`: não é link de lista (todo link comum do app passa aqui;
///   `n`, `s` ou `sharename` sozinhos também não são).
///
/// Lê a query por [safeQueryParameters] — `%` malformado não lança.
PlaylistShareParams? parsePlaylistShareParams(Uri uri) {
  final query = safeQueryParameters(uri);
  final praiseRaw = query[UrlSyncParams.praiseItems];
  if (praiseRaw != null) {
    return PlaylistShareParams(
      shareName: query[UrlSyncParams.shortName] ?? '',
      praiseShortIds: decodePraiseShareIds(praiseRaw),
    );
  }
  final legacyShortRaw = query[UrlSyncParams.shortItems];
  final shortName = query[UrlSyncParams.shortName];
  if (legacyShortRaw != null && shortName != null) {
    return PlaylistShareParams.legacyPlpcgShortIds(
      shareName: shortName,
      legacyShortIds: decodeLegacyShortShareIds(legacyShortRaw),
    );
  }
  final legacyPdfRaw = query[UrlSyncParams.sharePdfs];
  if (legacyPdfRaw != null) {
    return PlaylistShareParams.legacyPlpcgPdfIds(
      shareName: query[UrlSyncParams.shareName] ?? '',
      legacyPdfIds: decodeLegacyPdfShareIds(legacyPdfRaw),
    );
  }
  if (_isLegacyShortLinkPath(uri) || _isLegacyShareQuery(query)) {
    return const PlaylistShareParams.legacy();
  }
  return null;
}

/// Primeiro link (`http(s)://…` ou `plpcg:…`) dentro de um texto colado.
final RegExp _linkInText = RegExp(
  r'(?:https?://|plpcg:)\S+',
  caseSensitive: false,
);

/// Aceita URL completa, query crua ou texto colado com o link no meio
/// («Importar lista», UC-07).
///
/// Lê primeiro o primeiro link (`http(s)://…` ou `plpcg:…`) achado no texto —
/// a legenda do folheto é «{nome}\n\n{url}» e o nome pode ter `?`. Depois,
/// como recurso, as leituras do texto inteiro (URL, query crua, trecho depois
/// do primeiro `?`); a primeira com material vence. Sem material em nenhuma,
/// devolve o melhor recurso — link antigo antes de um `p` sem token válido,
/// porque a mensagem de link antigo diz mais ao usuário — ou `null` se nada
/// parece link de lista.
PlaylistShareParams? extractShareParamsFromUserInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  PlaylistShareParams? fallback;
  PlaylistShareParams? consider(PlaylistShareParams? params) {
    if (params == null) return null;
    if (params.hasMaterial) return params;
    final current = fallback;
    if (current == null || (params.isLegacy && !current.isLegacy)) {
      fallback = params;
    }
    return null;
  }

  final link = _linkInText.firstMatch(trimmed)?.group(0);
  final linkUri = link == null ? null : Uri.tryParse(link);
  if (linkUri != null) {
    final fromLink = consider(parsePlaylistShareParams(linkUri));
    if (fromLink != null) return fromLink;
  }

  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.hasQuery) {
    final fromUri = consider(parsePlaylistShareParams(uri));
    if (fromUri != null) return fromUri;
  }

  final queryOnly = trimmed.startsWith('?') ? trimmed.substring(1) : trimmed;
  final fromQuery = consider(parsePlaylistShareParams(Uri(query: queryOnly)));
  if (fromQuery != null) return fromQuery;

  final questionIndex = trimmed.indexOf('?');
  if (questionIndex >= 0) {
    final fromFragment = consider(
      parsePlaylistShareParams(
        Uri(query: trimmed.substring(questionIndex + 1)),
      ),
    );
    if (fromFragment != null) return fromFragment;
  }

  return fallback;
}
