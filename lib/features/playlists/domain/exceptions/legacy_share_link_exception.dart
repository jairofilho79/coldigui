/// Link de lista histórico sem tradutor suportado (`/l/`, `shareitems`,
/// `shareaudios`). Os formatos emitidos pelo site v1 (`?s=` e `sharepdfs`) são
/// importáveis pelo crosswalk Coldigom.
///
/// Lançada por `ImportSharedPlaylistFromUrl`; a UI mostra
/// `playlistShareLegacyLinkUnsupported`.
class LegacyShareLinkException implements Exception {
  const LegacyShareLinkException();

  @override
  String toString() => 'LegacyShareLinkException';
}
