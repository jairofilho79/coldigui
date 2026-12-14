import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/safe_query_parameters.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';

/// Monta path da página inicial com query params sincronizados (spec
/// fim-fonte §2.5 + unificação Pesquisa/Biblioteca).
///
/// [pesquisa] vazia é omitida; [biblioteca] só vai como `biblioteca=1` quando
/// ativa e sem texto de busca; os filtros do catálogo (Incluir e Ocultar) vão
/// em CSV e são omitidos quando vazios. Valores de paginação/ordenação usam
/// defaults omitidos quando iguais ao padrão.
String buildHomeLocation({
  String pesquisa = '',
  bool biblioteca = false,
  String? tonality,
  String? rhythm,
  String? tags,
  String? materialKinds,
  String? exTonality,
  String? exRhythm,
  String? exTags,
  String? exMaterialKinds,
  String? category,
  String ordenar = UrlSyncParams.defaultOrdenar,
  String itensPorPagina = UrlSyncParams.defaultItensPorPagina,
  String pagina = UrlSyncParams.defaultPagina,
}) {
  final params = <String, String>{};

  void put(String key, String? value) {
    if (value != null && value.isNotEmpty) params[key] = value;
  }

  if (biblioteca && pesquisa.isEmpty) {
    params[UrlSyncParams.biblioteca] = '1';
  }
  put(UrlSyncParams.pesquisa, pesquisa);
  put(UrlSyncParams.tonality, tonality);
  put(UrlSyncParams.rhythm, rhythm);
  put(UrlSyncParams.tags, tags);
  put(UrlSyncParams.materialKinds, materialKinds);
  put(UrlSyncParams.exTonality, exTonality);
  put(UrlSyncParams.exRhythm, exRhythm);
  put(UrlSyncParams.exTags, exTags);
  put(UrlSyncParams.exMaterialKinds, exMaterialKinds);
  put(UrlSyncParams.category, category);

  if (biblioteca && ordenar != UrlSyncParams.defaultOrdenar) {
    params[UrlSyncParams.ordenar] = ordenar;
  }
  if ((biblioteca || pesquisa.isNotEmpty) &&
      itensPorPagina != UrlSyncParams.defaultItensPorPagina) {
    params[UrlSyncParams.itensPorPagina] = itensPorPagina;
  }
  if ((biblioteca || pesquisa.isNotEmpty) &&
      pagina != UrlSyncParams.defaultPagina) {
    params[UrlSyncParams.pagina] = pagina;
  }

  if (params.isEmpty) return RoutePaths.home;

  final query = params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');
  return '${RoutePaths.home}?$query';
}

/// Normaliza [uri] da página inicial para comparação com [buildHomeLocation].
///
/// `materiais`/`arranjo` de links antigos são ignorados (spec fim-fonte
/// §2.5), e `category` também: a hidratação já o converteu em tags (spec
/// seções-coletânea §4.2). Quem compara precisa forçar a regravação quando
/// o param legado está presente (ver `HomeScreen._applyUrlSyncFromState`).
String buildHomeLocationFromUri(Uri uri) => buildHomeLocation(
  pesquisa: uri.queryParameters[UrlSyncParams.pesquisa] ?? '',
  biblioteca: uri.queryParameters[UrlSyncParams.biblioteca] == '1',
  tonality: uri.queryParameters[UrlSyncParams.tonality],
  rhythm: uri.queryParameters[UrlSyncParams.rhythm],
  tags: uri.queryParameters[UrlSyncParams.tags],
  materialKinds: uri.queryParameters[UrlSyncParams.materialKinds],
  exTonality: uri.queryParameters[UrlSyncParams.exTonality],
  exRhythm: uri.queryParameters[UrlSyncParams.exRhythm],
  exTags: uri.queryParameters[UrlSyncParams.exTags],
  exMaterialKinds: uri.queryParameters[UrlSyncParams.exMaterialKinds],
  ordenar:
      uri.queryParameters[UrlSyncParams.ordenar] ??
      UrlSyncParams.defaultOrdenar,
  itensPorPagina:
      uri.queryParameters[UrlSyncParams.itensPorPagina] ??
      UrlSyncParams.defaultItensPorPagina,
  pagina:
      uri.queryParameters[UrlSyncParams.pagina] ?? UrlSyncParams.defaultPagina,
);

/// Converte links legados `/biblioteca?...` em `/?biblioteca=1&...`,
/// preservando filtros (inclusive `?category=` legado), ordenação, itens por
/// página e página.
String buildLibraryRedirectLocation(Uri uri) {
  final params = safeQueryParameters(uri);
  return buildHomeLocation(
    biblioteca: true,
    tonality: params[UrlSyncParams.tonality],
    rhythm: params[UrlSyncParams.rhythm],
    tags: params[UrlSyncParams.tags],
    materialKinds: params[UrlSyncParams.materialKinds],
    exTonality: params[UrlSyncParams.exTonality],
    exRhythm: params[UrlSyncParams.exRhythm],
    exTags: params[UrlSyncParams.exTags],
    exMaterialKinds: params[UrlSyncParams.exMaterialKinds],
    category: params[UrlSyncParams.category],
    ordenar: params[UrlSyncParams.ordenar] ?? UrlSyncParams.defaultOrdenar,
    itensPorPagina:
        params[UrlSyncParams.itensPorPagina] ??
        UrlSyncParams.defaultItensPorPagina,
    pagina: params[UrlSyncParams.pagina] ?? UrlSyncParams.defaultPagina,
  );
}
