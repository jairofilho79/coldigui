/// Chaves de [SharedPreferences] e flags leves.
abstract final class StorageKeys {
  static const String pdfPreferredFitMode = 'pdfPreferredFitMode';
  static const String pdfHorizontalSwipeEnabled = 'pdfHorizontalSwipeEnabled';
  static const String pdfVerticalScrollEnabled = 'pdfVerticalScrollEnabled';
  static const String pdfTapNavigationMode = 'pdfTapNavigationMode';
  static const String perfDebug = 'plpcjf_perf_debug';

  /// Versão do layout offline nativo — [MigrateOfflineStorage] (Fase 3.6).
  static const String offlineStorageVersion = 'offlineStorageVersion';

  /// Timestamp (epoch ms) do último reconcile global UC-10 (backlog #12).
  static const String lastReconcileAt = 'lastReconcileAt';

  /// Corpo da letra no leitor de cifras, em px.
  static const String chordReaderFontSize = 'chordReaderFontSize';

  /// Auto-expandir a letra até a largura da coluna no leitor de cifras
  /// (`bool`, default `true`).
  static const String chordReaderAutoFit = 'chordReaderAutoFit';

  /// Corpo da letra no leitor de gestos (`double`).
  static const String gestureReaderFontSize = 'gestureReaderFontSize';

  /// Claro/escuro do leitor de gestos (`light` | `dark`).
  static const String gestureReaderMode = 'gestureReaderMode';

  /// Leitura linear do leitor de gestos (`bool`, default `true`).
  static const String gestureReaderLinear = 'gestureReaderLinear';

  /// Velocidade do autoscroll do leitor de gestos (`int` 1–5).
  static const String gestureAutoscrollSpeed = 'gestureAutoscrollSpeed';

  /// Claro/escuro do leitor de cifras (`light` | `dark`).
  static const String chordReaderMode = 'chordReaderMode';

  /// Filtros do catálogo da página inicial (JSON v3: tom, ritmo, tags, tipos de material; a v2
  /// com `categories` ainda é lida e convertida em tags) — C13, spec
  /// fim-fonte §2.2 e seções-coletânea §4.2.
  static const String catalogFilters = 'catalogFilters';

  /// Filtros do catálogo da /biblioteca (JSON v3: tom, ritmo, tags, tipos de material).
  static const String libraryCatalogFilters = 'libraryCatalogFilters';

  /// Itens por página da Biblioteca (UC-03) — C13.
  static const String libraryItemsPerPage = 'libraryItemsPerPage';

  /// Ids de material abertos recentemente na Home, JSON (C4).
  static const String recentlyOpened = 'recentlyOpened';

  /// LRU (50) da última página vista por `pdfId` — JSON `[{"id":..,"p":..}]`
  /// (UC-11 / spec A.3 C8, "lembrar última página").
  static const String pdfLastPages = 'pdfLastPages';

  /// Última posição do player de áudio, JSON `{"trackId":..,"positionMs":..}`
  /// (spec B.4 C12, retomar posição no boot).
  static const String audioLastPosition = 'audioLastPosition';

  /// ETag do último dump `GET /api/plpcg/catalog` gravado no Isar.
  static const String coldigomCatalogEtag = 'coldigomCatalogEtag';

  /// Timestamp ISO-8601 do último sync do catálogo Coldigom (200 ou 304).
  static const String coldigomCatalogSyncedAt = 'coldigomCatalogSyncedAt';

  /// Quantos praises o último sync gravou — linha de estado do `/offline`.
  static const String coldigomCatalogCount = 'coldigomCatalogCount';

  /// Classes e famílias dos material kinds do último dump (JSON no formato
  /// do dump: `{kindClasses, kinds}`). Ausente = nunca gravada, e o próximo
  /// sync pede o dump inteiro (spec filtro-materiais §4.1).
  static const String coldigomKindTaxonomy = 'coldigomKindTaxonomy';

  /// Versão do formato do dump que as linhas do Isar sabem ler
  /// (`coldigomCatalogSchemaVersion`). Menor que a do app, ou ausente, faz o
  /// próximo sync pedir o dump inteiro (spec louvores-agrupados §3.4).
  static const String coldigomCatalogSchemaVersion =
      'coldigomCatalogSchemaVersion';

  /// Corpo da letra no leitor de letras `/letra` (`double`).
  static const String lyricsReaderFontSize = 'lyricsReaderFontSize';

  /// Kinds Coldigom marcados para download no /offline (O11) — JSON array.
  static const String offlineColdigomKindIds = 'offlineColdigomKindIds';

  /// Log cronológico dos ajustes de autoscroll por louvor (JSON array).
  static const String autoscrollAdjustmentsLog = 'autoscrollAdjustmentsLog';

  /// Mapa de recomendações de autoscroll por louvor: `praiseId` -> `{speed, fontSize, updatedAt}` (JSON map).
  static const String praiseAutoscrollRecommendations =
      'praiseAutoscrollRecommendations';

  /// Velocidade do autoscroll no leitor de letras `/letra` (`int` 1–15).
  static const String lyricsAutoscrollSpeed = 'lyricsAutoscrollSpeed';

  /// Prefixo para tutoriais de rotas/modais já visualizados (`tutorial_seen_<route>`).
  static const String tutorialSeenPrefix = 'tutorial_seen_';

  /// Flag booleana que desativa a exibição automática de tutoriais ("Não mostrar novamente").
  static const String tutorialDismissAll = 'tutorial_dismiss_all';

  /// Flag booleana que indica se o diálogo de boas-vindas do primeiro acesso já foi exibido.
  static const String welcomeHeroSeen = 'welcome_hero_seen';

  /// Número de colunas preferido nos leitores de texto/diagrama (`int` 1–4, default `2`).
  static const String readerColumns = 'readerColumns';

  /// Quando em 1 coluna, indica se a leitura usa paginação em vez de scroll infinito (`bool`, default `false`).
  static const String readerSingleColumnPaginated =
      'readerSingleColumnPaginated';

  /// Modo de avanço paginado dos leitores (`page` | `column`, default `page`).
  static const String readerPaginationMode = 'readerPaginationMode';

  /// Claro/escuro do leitor de letras (`light` | `dark`, default `light`).
  static const String lyricsReaderMode = 'lyricsReaderMode';
}
