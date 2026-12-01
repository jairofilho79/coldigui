import '../constants/deep_link_config.dart';
import '../routing/route_paths.dart';
import 'safe_query_parameters.dart';

const _webHosts = {'plpcg.com', 'v2.plpcg.com'};

const _staticRoutes = {
  RoutePaths.home,
  RoutePaths.library,
  RoutePaths.reader,
  RoutePaths.chords,
  RoutePaths.gestos,
  RoutePaths.partitura,
  RoutePaths.audio,
  RoutePaths.events,
  RoutePaths.social,
  RoutePaths.profile,
  RoutePaths.offline,
  RoutePaths.playlists,
  RoutePaths.publicPlaylists,
  RoutePaths.about,
  RoutePaths.favoriteMaterialKinds,
  RoutePaths.lyrics,
  RoutePaths.contribute,
  RoutePaths.myContributions,
};

Uri buildCustomSchemeDeepLink(Uri webUri) {
  final routeUri = _fragmentRouteUri(webUri) ?? webUri;
  final path = routeUri.path.isEmpty ? RoutePaths.home : routeUri.path;
  final query = routeUri.hasQuery ? '?${routeUri.query}' : '';
  return Uri.parse('${DeepLinkConfig.customScheme}://$path$query');
}

String? parseAppDeepLinkLocation(Uri uri) {
  final path = _appPathFromUri(uri);
  if (path == null || !_isSupportedRoute(path)) return null;

  final queryUri = uri.scheme == DeepLinkConfig.customScheme
      ? uri
      : (_fragmentRouteUri(uri) ?? uri);
  final query = safeQueryParameters(queryUri);
  return Uri(
    path: path,
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}

String? _appPathFromUri(Uri uri) {
  if (uri.scheme == DeepLinkConfig.customScheme) {
    if (uri.host.isEmpty) return uri.path.isEmpty ? RoutePaths.home : uri.path;
    return '/${uri.host}${uri.path.isEmpty ? '' : uri.path}';
  }

  if (uri.scheme != 'https' || !_webHosts.contains(uri.host.toLowerCase())) {
    return null;
  }
  return (_fragmentRouteUri(uri) ?? uri).path;
}

Uri? _fragmentRouteUri(Uri uri) {
  final fragment = uri.fragment;
  if (!fragment.startsWith('/')) return null;
  final fragmentUri = Uri.tryParse(fragment);
  if (fragmentUri == null || !fragmentUri.path.startsWith('/')) return null;
  return fragmentUri;
}

bool _isSupportedRoute(String path) {
  if (_staticRoutes.contains(path)) return true;

  final segments = Uri(path: path).pathSegments;
  if (segments.length != 2 || segments.any((segment) => segment.isEmpty)) {
    return false;
  }
  return switch (segments.first) {
    'louvor' || 'ao-vivo' || 'contribuicoes' => true,
    _ => false,
  };
}
