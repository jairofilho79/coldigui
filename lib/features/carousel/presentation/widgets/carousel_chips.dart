import 'dart:async';

import 'package:coldigui/core/layout/breakpoints.dart';
import 'package:coldigui/core/routing/reading_navigation.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/material_id_kind.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/core/widgets/app_snackbar.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/audio_player/domain/utils/find_material_for_group.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_follow_reader_provider.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/audio_player/presentation/utils/active_list_audio_queue.dart';
import 'package:coldigui/features/audio_player/presentation/utils/open_audio_in_player.dart';
import 'package:coldigui/features/carousel/domain/entities/carousel_item.dart';
import 'package:coldigui/features/carousel/presentation/providers/carousel_focused_index_provider.dart';
import 'package:coldigui/features/carousel/presentation/providers/carousel_items_provider.dart';
import 'package:coldigui/features/carousel/presentation/providers/currently_open_item_provider.dart';
import 'package:coldigui/features/carousel/presentation/utils/open_carousel_pdf_in_reader.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_bar_shell.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_louvor_chip.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_navigator_bar.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_selection_sheet.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_swap_material_button.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_material_lookup_provider.dart';
import 'package:coldigui/features/live/presentation/providers/live_projection_provider.dart';
import 'package:coldigui/features/offline/domain/exceptions/pdf_resolve_exceptions.dart';
import 'package:coldigui/features/pdf_reader/domain/entities/carousel_reader_position.dart';
import 'package:coldigui/features/pdf_reader/domain/exceptions/invalid_pdf_path_exception.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_carousel_actions_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_carousel_position_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_route_params_provider.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Barra global de seleção temporária (UC-05 / UC-11) exibida no [ShellScaffold].
///
/// Única instância compartilhada em todas as rotas do shell, inclusive `/leitor`
/// e `/audio`.
///
/// Sem faces (spec 2026-09-12, D1): chips de toda a lista ativa
/// ([carouselItemsProvider]) — PDF, cifra, gesto e áudio juntos, na mesma
/// ordem em que estão na lista. O áudio vive no mini-player, fora daqui.
///
/// Retorna [SizedBox.shrink] quando a lista está vazia.
///
/// Monta também o listener de "Seguir o áudio"
/// ([listenAudioFollowReader]) — é o único widget presente em todas as rotas
/// do shell, inclusive quando a barra não desenha nada.
class CarouselChips extends ConsumerWidget {
  const CarouselChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenAudioFollowReader(ref, context);

    // Só a lista: a barra é montada em toda rota do shell e não pode
    // reconstruir a ~5 Hz com o estado da sessão de áudio (A7) — o áudio vive
    // no mini-player, fora daqui.
    final items = ref.watch(carouselItemsProvider);
    final openItem = ref.watch(currentlyOpenItemProvider);
    if (items.isEmpty && openItem == null) return const SizedBox.shrink();
    return _CarouselChipsBar(items: items, openItem: openItem);
  }
}

class _CarouselChipsBar extends ConsumerStatefulWidget {
  const _CarouselChipsBar({required this.items, this.openItem});

  final List<CarouselItem> items;
  final CarouselItem? openItem;

  @override
  ConsumerState<_CarouselChipsBar> createState() => _CarouselChipsBarState();
}

class _CarouselChipsBarState extends ConsumerState<_CarouselChipsBar> {
  var _openingReader = false;
  var _carouselNavLoading = false;
  var _routeSyncScheduled = false;
  String? _lastSyncedReaderMaterialId;

  List<CarouselItem> get items => widget.items;

  @override
  void initState() {
    super.initState();
    _onReaderRouteChanged();
  }

  @override
  void didUpdateWidget(covariant _CarouselChipsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _onReaderRouteChanged();
  }

  /// A rota é uma dependência herdada (`GoRouterState.of` lê um
  /// `InheritedNotifier`): é por aqui que a troca de rota chega — a barra vive
  /// no shell, acima do `navigationShell`, e não recebe `didUpdateWidget` só
  /// porque o leitor trocou de louvor.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onReaderRouteChanged();
  }

  /// Sincroniza o foco da lista com o material da rota do leitor — **só
  /// quando a rota mudou**.
  void _onReaderRouteChanged() {
    if (_routeSyncScheduled) return;
    _routeSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _routeSyncScheduled = false;
      if (!mounted) return;

      if (!_isReaderRoute) {
        _lastSyncedReaderMaterialId = null;
        if (ref.read(readerRouteParamsProvider).isNotEmpty) {
          ref.read(readerRouteParamsProvider.notifier).clear();
        }
        return;
      }

      final materialId = _resolveReaderMaterialId(readOnly: true);
      if (materialId == _lastSyncedReaderMaterialId) return;

      setState(() {
        _lastSyncedReaderMaterialId = materialId;
        _carouselNavLoading = false;
        _openingReader = false;
      });
      if (materialId != null) _focusMaterialId(materialId);
    });
  }

  /// Foca a ocorrência de [materialId] na face de partituras.
  ///
  /// A ocorrência já focada vence (B.5): o mesmo louvor pode estar duas vezes
  /// na lista e trocar o foco para a primeira delas moveria o usuário sozinho.
  void _focusMaterialId(String materialId) {
    final all = ref.read(carouselItemsProvider);
    if (all.isEmpty) return;
    final focused = ref.read(carouselFocusedIndexProvider);
    if (focused >= 0 &&
        focused < all.length &&
        all[focused].materialId == materialId) {
      return;
    }
    for (final item in all) {
      if (item.materialId != materialId) continue;
      ref.read(carouselFocusedIndexProvider.notifier).focusKey(item.key);
      return;
    }
  }

  static bool _isReaderPath(String? path) {
    return path == RoutePaths.reader ||
        path == RoutePaths.chords ||
        path == RoutePaths.gestos ||
        path == RoutePaths.partitura ||
        path == RoutePaths.lyrics;
  }

  GoRouterState? get _routerState {
    final router = GoRouter.maybeOf(context);
    return router == null ? null : GoRouterState.of(context);
  }

  bool get _isReaderRoute => _isReaderPath(_routerState?.uri.path);

  Map<String, String> _resolveReaderRouteParams({
    required bool isReaderRoute,
    required Map<String, String> routerQueryParams,
    required bool readOnly,
  }) {
    if (!isReaderRoute) return const {};
    if (routerQueryParams.isNotEmpty) return routerQueryParams;
    return readOnly
        ? ref.read(readerRouteParamsProvider)
        : ref.watch(readerRouteParamsProvider);
  }

  String? _resolveReaderMaterialIdFrom({
    required bool isReaderRoute,
    required String? path,
    required Map<String, String> params,
    required bool readOnly,
  }) {
    if (path == RoutePaths.lyrics) {
      final praiseId = params[UrlSyncParams.praiseId];
      if (praiseId != null && praiseId.isNotEmpty) return 'lyrics:$praiseId';
    }
    final fromUrl = params[UrlSyncParams.pdfId];
    if (fromUrl != null && fromUrl.isNotEmpty) return fromUrl;

    if (!isReaderRoute) return null;
    if (widget.openItem != null) return widget.openItem!.materialId;
    if (items.isEmpty) return null;
    final focusedIndex =
        (readOnly
                ? ref.read(carouselFocusedIndexProvider)
                : ref.watch(carouselFocusedIndexProvider))
            .clamp(0, items.length - 1);
    return items[focusedIndex].materialId;
  }

  String? _resolveReaderMaterialId({required bool readOnly}) {
    final routerState = _routerState;
    final path = routerState?.uri.path;
    final isReader = _isReaderPath(path);
    final params = _resolveReaderRouteParams(
      isReaderRoute: isReader,
      routerQueryParams: routerState?.uri.queryParameters ?? const {},
      readOnly: readOnly,
    );
    return _resolveReaderMaterialIdFrom(
      isReaderRoute: isReader,
      path: path,
      params: params,
      readOnly: readOnly,
    );
  }

  String _resolveReaderTituloFrom({
    required Map<String, String> routeParams,
    required String? materialId,
  }) {
    final titulo = routeParams[UrlSyncParams.titulo];
    if (titulo != null && titulo.isNotEmpty) return titulo;
    if (materialId == null) return '';
    return _itemForMaterialId(materialId, '').nome;
  }

  /// Item da face para [materialId] — a ocorrência focada quando é a dele,
  /// senão a primeira. Fora da lista, um item enriquecido pelo catálogo.
  CarouselItem _itemForMaterialId(String materialId, String titulo) {
    final focused = ref.read(carouselFocusedIndexProvider);
    if (focused >= 0 &&
        focused < items.length &&
        items[focused].materialId == materialId) {
      return items[focused];
    }
    for (final item in items) {
      if (item.materialId == materialId) return item;
    }
    if (widget.openItem != null && widget.openItem!.materialId == materialId) {
      return widget.openItem!;
    }
    final lookup = ref.read(catalogMaterialLookupProvider);
    return enrichMaterialToCarouselItem(
      materialId: materialId,
      kind: materialIdKindOf(materialId),
      lookup: lookup,
      fallbackNome: titulo,
    );
  }

  /// «Abrir» o item focado: leitor para o que se lê, player para áudio
  /// (spec 2026-09-12, §3.2). O chip da barra, o botão «Abrir» e o toque no
  /// sheet de seleção (fora do leitor) despacham todos por aqui.
  Future<void> _openItem(CarouselItem item) async {
    if (item.isAudio) return _openAudio(item);
    return _openInReader(item);
  }

  /// Chip e «Abrir» da barra. Em `/audio`, a entrada focada que já é a
  /// faixa da sessão é a própria tela: abrir leva à leitura do louvor — o
  /// mesmo do botão de partitura do player — em vez de recarregar a faixa.
  Future<void> _openFocusedItem(CarouselItem item) {
    if (item.isAudio && currentRoutePath(context) == RoutePaths.audio) {
      final track = ref
          .read(catalogMaterialLookupProvider)
          .audioTrack(item.materialId);
      if (track != null &&
          isAudioTrackLoaded(ref.read(audioPlayerSessionProvider), track)) {
        return _openReadingOfGroup(track.groupId);
      }
    }
    return _openItem(item);
  }

  Future<void> _openReadingOfGroup(String groupId) async {
    if (_openingReader) return;
    setState(() => _openingReader = true);
    try {
      await openMaterialForGroupInReader(
        ref: ref,
        context: context,
        groupId: groupId,
      );
    } finally {
      if (mounted) setState(() => _openingReader = false);
    }
  }

  Future<void> _openInReader(CarouselItem item) async {
    if (_openingReader) return;
    setState(() => _openingReader = true);
    try {
      await openCarouselPdfInReader(
        ref: ref,
        context: context,
        materialId: item.materialId,
        navigate: (location) async => openReadingLocation(context, location),
      );
      if (!mounted) return;
      ref.read(carouselFocusedIndexProvider.notifier).focusKey(item.key);
    } finally {
      if (mounted) setState(() => _openingReader = false);
    }
  }

  /// Toca [item] no player global — fila híbrida (spec §3.2:
  /// `queueForTrack`, a lista quando a faixa está nela, senão o grupo).
  Future<void> _openAudio(CarouselItem item) async {
    if (_openingReader) return;
    final lookup = ref.read(catalogMaterialLookupProvider);
    final track = lookup.audioTrack(item.materialId);
    if (track == null) {
      final l10n = AppLocalizations.of(context);
      showAppSnackbar(
        context,
        l10n?.audioPlaybackError ?? 'Não foi possível tocar o áudio',
      );
      return;
    }
    setState(() => _openingReader = true);
    try {
      ref.read(carouselFocusedIndexProvider.notifier).focusKey(item.key);
      await openAudioInPlayer(
        ref: ref,
        context: context,
        track: track,
        queue: queueForTrack(
          track: track,
          groupTracks: tracksForGroup(
            track.groupId,
            lookup.audioTracksById.values.toList(growable: false),
          ),
          activeQueue: activeListAudioQueue(ref),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingReader = false);
    }
  }

  Future<void> _handleCarouselItemRemoved(String removedMaterialId) async {
    final currentMaterialId = _resolveReaderMaterialId(readOnly: true);
    if (currentMaterialId == null || removedMaterialId != currentMaterialId) {
      return;
    }

    final remaining = ref.read(carouselItemsProvider);
    if (!mounted) return;

    // O material aberto pode estar repetido: sair uma ocorrência não tira o
    // leitor de onde ele está enquanto sobrar outra do mesmo material.
    if (remaining.any((item) => item.materialId == currentMaterialId)) return;

    if (remaining.isEmpty) {
      context.pop();
      return;
    }

    setState(() => _carouselNavLoading = true);
    try {
      final location = await ref
          .read(readerCarouselActionsProvider.notifier)
          .navigateToKey(key: remaining.first.key);
      if (!mounted) return;

      if (location != null) {
        replaceReadingLocation(context, location);
      }
    } finally {
      if (mounted) setState(() => _carouselNavLoading = false);
    }
  }

  Future<void> _openReaderSelectionSheet() {
    return showCarouselSelectionSheet(
      context,
      onItemRemoved: _handleCarouselItemRemoved,
      onItemTap: _replaceReaderWithCarouselItem,
    );
  }

  Future<void> _replaceReaderWithCarouselItem(CarouselItem selected) async {
    // Áudio não troca o leitor (é outra face) — abre no player, como faria
    // fora do leitor (spec §3.2).
    if (selected.isAudio) return _openAudio(selected);

    final activeMaterialId = _resolveReaderMaterialId(readOnly: true);
    if (activeMaterialId != null && selected.materialId == activeMaterialId) {
      return;
    }
    if (_carouselNavLoading) return;

    setState(() => _carouselNavLoading = true);
    try {
      // O foco vai **antes** da rota: é a chave focada que diz a
      // `readerCarouselPositionProvider` qual ocorrência está aberta, e as
      // setas do leitor têm que sair desta, não da primeira do mesmo id.
      ref.read(carouselFocusedIndexProvider.notifier).focusKey(selected.key);
      await openCarouselPdfInReader(
        ref: ref,
        context: context,
        materialId: selected.materialId,
        navigate: (location) async => replaceReadingLocation(context, location),
      );
    } finally {
      if (mounted) setState(() => _carouselNavLoading = false);
    }
  }

  Future<void> _navigateCarouselInReader({
    required CarouselReaderDirection direction,
    required CarouselReaderPosition position,
  }) async {
    if (_carouselNavLoading) return;

    // Navega por **chave**: o mesmo louvor repetido na lista tem vizinhos
    // diferentes em cada ocorrência, e um id sozinho não diz qual é a daqui.
    final targetKey = switch (direction) {
      CarouselReaderDirection.previous => position.previousKey,
      CarouselReaderDirection.next => position.nextKey,
    };
    if (targetKey == null) return;

    final l10n = AppLocalizations.of(context);
    setState(() => _carouselNavLoading = true);

    try {
      // `navigateToKey` já foca a ocorrência antes de resolver a rota.
      final location = await ref
          .read(readerCarouselActionsProvider.notifier)
          .navigateToKey(key: targetKey);
      if (!mounted) return;

      if (location == null) {
        showAppSnackbar(
          context,
          l10n?.pdfActionError ?? 'Não foi possível concluir a ação',
        );
        return;
      }

      replaceReadingLocation(context, location);
    } on InvalidPdfPathException {
      if (mounted) {
        showAppSnackbar(
          context,
          l10n?.pdfActionError ?? 'Não foi possível concluir a ação',
        );
      }
    } on PdfOfflineUnavailableException catch (e) {
      if (mounted) showAppSnackbar(context, e.message);
    } on PdfExternallyDeletedException {
      // A exceção não carrega mais literal PT: o texto vem do l10n (D.6).
      if (mounted) {
        showAppSnackbar(
          context,
          l10n?.pdfExternallyDeleted ??
              'O PDF foi removido do dispositivo. Conecte-se ou baixe o '
                  'tipo dele de novo em Offline → Baixar para usar offline.',
        );
      }
    } on PdfFetchFailedException catch (e) {
      if (mounted) showAppSnackbar(context, e.message);
    } on Object {
      if (mounted) {
        showAppSnackbar(
          context,
          l10n?.pdfActionError ?? 'Não foi possível concluir a ação',
        );
      }
    } finally {
      if (mounted) setState(() => _carouselNavLoading = false);
    }
  }

  Widget _buildNavigatorBar({
    required CarouselItem item,
    required bool canGoPrevious,
    required bool canGoNext,
    required bool loading,
    required bool showListName,
    required bool showLabels,
    required double barWidth,
    required dynamic swapGroup,
    required String? listName,
    required bool isLive,
    int? currentIndex,
    int? totalCount,
    VoidCallback? onPrevious,
    VoidCallback? onNext,
    required VoidCallback onOpenSelection,
    VoidCallback? onOpen,
    VoidCallback? onAdd,
    bool isAdded = false,
  }) {
    final isCompact = barWidth < kSidebarCompactBreakpoint;

    return CarouselBarShell(
      applySafeArea: false,
      child: CarouselNavigatorBar(
        item: item,
        chipVariant: CarouselLouvorChipVariant.topBar,
        canGoPrevious: canGoPrevious,
        canGoNext: canGoNext,
        showLabels: showLabels,
        compactNavZones: isCompact,
        currentIndex: currentIndex,
        totalCount: totalCount,
        listName: listName,
        showListName: showListName,
        isLive: isLive,
        loading: loading,
        onPrevious: onPrevious,
        onNext: onNext,
        onChipTap: onOpenSelection,
        onOpen: isCompact ? null : onOpen,
        onOpenSelection: onOpenSelection,
        onAdd: onAdd,
        isAdded: isAdded,
        swapMaterial: swapGroup == null
            ? null
            : CarouselSwapMaterialButton(
                materialId: item.isAudio ? null : item.materialId,
                audioId: item.isAudio ? item.materialId : null,
                entryKey: item.key,
                group: swapGroup,
                showLabel: showLabels,
                barWidth: barWidth,
              ),
      ),
    );
  }

  Widget _buildShellMode({
    required bool isReaderRoute,
    required int focusedIndex,
    required Set<String> activeIds,
    required dynamic swapGroup,
    required bool showListName,
    required bool showLabels,
    required double barWidth,
    required String? listName,
    required bool isLive,
  }) {
    if (items.isEmpty && widget.openItem != null) {
      final openItem = widget.openItem!;
      final isAdded = activeIds.contains(openItem.materialId);
      final onAdd = isAdded
          ? null
          : () async {
              await ref
                  .read(activePlaylistEditorProvider.notifier)
                  .addToActive(openItem.materialId, kind: openItem.kind);
            };
      return _buildNavigatorBar(
        item: openItem,
        canGoPrevious: false,
        canGoNext: false,
        loading: _openingReader || _carouselNavLoading,
        showListName: showListName,
        showLabels: showLabels,
        barWidth: barWidth,
        swapGroup: swapGroup,
        listName: listName,
        isLive: isLive,
        onOpen: () => _openFocusedItem(openItem),
        onOpenSelection: () => showCarouselSelectionSheet(
          context,
          onItemTap: (item) => _openItem(item),
        ),
        isAdded: isAdded,
        onAdd: onAdd,
      );
    }

    final focusedItem = items[focusedIndex];
    final onReaderWithoutPdfId = isReaderRoute;

    return _buildNavigatorBar(
      item: focusedItem,
      canGoPrevious: focusedIndex > 0,
      canGoNext: focusedIndex < items.length - 1,
      loading: _openingReader || _carouselNavLoading,
      showListName: showListName,
      showLabels: showLabels,
      barWidth: barWidth,
      swapGroup: swapGroup,
      listName: listName,
      isLive: isLive,
      currentIndex: focusedIndex,
      totalCount: items.length,
      isAdded: true,
      onPrevious: onReaderWithoutPdfId
          ? (focusedIndex > 0
                ? () => _replaceReaderWithCarouselItem(items[focusedIndex - 1])
                : null)
          : () => ref.read(carouselFocusedIndexProvider.notifier).goPrevious(),
      onNext: onReaderWithoutPdfId
          ? (focusedIndex < items.length - 1
                ? () => _replaceReaderWithCarouselItem(items[focusedIndex + 1])
                : null)
          : () => ref.read(carouselFocusedIndexProvider.notifier).goNext(),
      onOpen: onReaderWithoutPdfId ? null : () => _openFocusedItem(focusedItem),
      onOpenSelection: () => showCarouselSelectionSheet(
        context,
        onItemTap: (item) async {
          if (onReaderWithoutPdfId) {
            await _replaceReaderWithCarouselItem(item);
          } else {
            await _openItem(item);
          }
        },
      ),
    );
  }

  Widget _buildReaderMode(
    CarouselItem item,
    CarouselReaderPosition? position, {
    required Set<String> activeIds,
    required dynamic swapGroup,
    required bool showListName,
    required bool showLabels,
    required double barWidth,
    required String? listName,
    required bool isLive,
  }) {
    final loading = _carouselNavLoading;
    final isAdded = activeIds.contains(item.materialId);
    final onAdd = isAdded
        ? null
        : () async {
            await ref
                .read(activePlaylistEditorProvider.notifier)
                .addToActive(item.materialId, kind: item.kind);
          };

    if (position == null) {
      return _buildNavigatorBar(
        item: item,
        canGoPrevious: false,
        canGoNext: false,
        loading: loading,
        showListName: showListName,
        showLabels: showLabels,
        barWidth: barWidth,
        swapGroup: swapGroup,
        listName: listName,
        isLive: isLive,
        totalCount: items.isNotEmpty ? items.length : null,
        onOpenSelection: _openReaderSelectionSheet,
        isAdded: isAdded,
        onAdd: onAdd,
      );
    }

    return _buildNavigatorBar(
      item: item,
      canGoPrevious: position.canGoPrevious,
      canGoNext: position.canGoNext,
      loading: loading,
      showListName: showListName,
      showLabels: showLabels,
      barWidth: barWidth,
      swapGroup: swapGroup,
      listName: listName,
      isLive: isLive,
      currentIndex: position.currentIndex - 1,
      totalCount: position.total,
      isAdded: isAdded,
      onAdd: onAdd,
      onPrevious: position.canGoPrevious
          ? () => _navigateCarouselInReader(
              direction: CarouselReaderDirection.previous,
              position: position,
            )
          : null,
      onNext: position.canGoNext
          ? () => _navigateCarouselInReader(
              direction: CarouselReaderDirection.next,
              position: position,
            )
          : null,
      onOpenSelection: _openReaderSelectionSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final routerState = _routerState;
    final path = routerState?.uri.path;
    final isReaderRoute = _isReaderPath(path);
    final routeParams = _resolveReaderRouteParams(
      isReaderRoute: isReaderRoute,
      routerQueryParams: routerState?.uri.queryParameters ?? const {},
      readOnly: false,
    );
    final materialId = _resolveReaderMaterialIdFrom(
      isReaderRoute: isReaderRoute,
      path: path,
      params: routeParams,
      readOnly: false,
    );
    final activeIds = ref.watch(activeMaterialIdsProvider);
    final liveName = ref.watch(liveProjectionProvider.select((l) => l?.name));
    final isLive = liveName != null;
    final playlistMeta = ref.watch(
      activePlaylistProvider.select(
        (p) => p == null ? null : (nome: p.nome, salva: p.salva),
      ),
    );
    final savedName =
        playlistMeta != null &&
            playlistMeta.salva &&
            playlistMeta.nome.trim().isNotEmpty
        ? playlistMeta.nome.trim()
        : null;
    final listName = isLive ? liveName : savedName;
    final focusedIndex = items.isEmpty
        ? 0
        : ref.watch(carouselFocusedIndexProvider).clamp(0, items.length - 1);

    final useReaderMode = isReaderRoute && materialId != null;
    final CarouselReaderPosition? readerPosition = useReaderMode
        ? ref.watch(readerCarouselPositionProvider(materialId))
        : null;
    final CarouselItem activeItem;
    if (useReaderMode) {
      final titulo = _resolveReaderTituloFrom(
        routeParams: routeParams,
        materialId: materialId,
      );
      activeItem = _itemForMaterialId(materialId, titulo);
    } else if (items.isEmpty && widget.openItem != null) {
      activeItem = widget.openItem!;
    } else {
      activeItem = items[focusedIndex];
    }

    final swapGroup = resolveCarouselSwapMaterialGroup(
      ref,
      materialId: activeItem.isAudio ? null : activeItem.materialId,
      audioId: activeItem.isAudio ? activeItem.materialId : null,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final showListName = constraints.maxWidth >= kSidebarCompactBreakpoint;
        final showLabels = constraints.maxWidth >= carouselBarLabelsMinWidth;

        if (useReaderMode) {
          return _buildReaderMode(
            activeItem,
            readerPosition,
            activeIds: activeIds,
            swapGroup: swapGroup,
            showListName: showListName,
            showLabels: showLabels,
            barWidth: constraints.maxWidth,
            listName: listName,
            isLive: isLive,
          );
        }

        return _buildShellMode(
          isReaderRoute: isReaderRoute,
          focusedIndex: focusedIndex,
          activeIds: activeIds,
          swapGroup: swapGroup,
          showListName: showListName,
          showLabels: showLabels,
          barWidth: constraints.maxWidth,
          listName: listName,
          isLive: isLive,
        );
      },
    );
  }
}
