import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/database/storage_unavailable_exception.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../../core/providers/feature_flags_provider.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/widgets/actionable_empty_state.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../live/domain/live_room_link.dart';
import '../../../live/presentation/providers/my_live_room_provider.dart';
import '../../../live/presentation/widgets/join_live_room_dialog.dart';
import '../../../social/presentation/widgets/public_playlists_entry_button.dart';
import '../../domain/entities/playlist_tab.dart';
import '../providers/playlist_sync_lifecycle.dart';
import '../providers/playlist_sync_provider.dart';
import '../providers/playlists_provider.dart';
import '../providers/playlists_ui_provider.dart';
import '../providers/shared_import_outcome.dart';
import '../widgets/import_playlist_dialog.dart';
import '../widgets/playlist_list_tile.dart';
import '../widgets/playlist_sync_error_banner.dart';

/// UC-06/07 — Gestão de playlists com abas [PlaylistTab] (Fase 4.8 + UC-15 sync).
///
/// **Layout (polish jun/2026):** [TabBar] sobre fundo creme; lista ou estado vazio
/// com texto [AppColors.textLight] (contraste no [AppColors.background] do scaffold).
/// **FAB stack:** [FloatingActionButton.extended] importar (sempre visível); acima
/// dele, «Sala ao Vivo» (`heroTag: live-room-menu`) — ao tocar (`_liveMenuOpen`),
/// expande em «Abrir Sala» (`live-open-room`, sala do usuário logado, ou o Perfil
/// se deslogado) e «Entrar na sala» (`live-join-room`, cola link/código); na aba
/// `unsaved`, [FloatingActionButton.small] branco (`heroTag: playlist-delete-all-unsaved`,
/// `Icons.delete_sweep_outlined`) 12px acima — tooltip [playlistDeleteAllUnsaved].
/// Com `FF_SOCIAL`, o [PublicPlaylistsEntryButton] («Listas públicas») fica
/// logo abaixo do banner de sync.
class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        PlaylistSyncLifecycleMixin {
  late final TabController _tabController;
  final _tileKeys = <String, GlobalKey>{};
  bool _liveMenuOpen = false;

  @override
  void initState() {
    super.initState();
    final initialUi = ref.read(playlistsUiProvider);
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: initialUi.tab.index,
    );
    _tabController.addListener(_onTabChanged);
    startPlaylistSyncLifecycle();
    if (initialUi.scrollToPlaylistId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTabFromProvider(ref.read(playlistsUiProvider));
      });
    }
  }

  @override
  void dispose() {
    stopPlaylistSyncLifecycle();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final tab = PlaylistTab.values[_tabController.index];
    ref.read(playlistsUiProvider.notifier).selectTab(tab);
  }

  void _syncTabFromProvider(PlaylistsUiState ui) {
    final index = ui.tab.index;
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
    final scrollId = ui.scrollToPlaylistId;
    if (scrollId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final key = _tileKeys[scrollId];
        final context = key?.currentContext;
        if (context != null) {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: 0.1,
          );
        }
        ref.read(playlistsUiProvider.notifier).clearScrollTarget();
      });
    }
  }

  GlobalKey _keyFor(String playlistId) =>
      _tileKeys.putIfAbsent(playlistId, GlobalKey.new);

  String _emptyMessage(AppLocalizations l10n, PlaylistTab tab) {
    return switch (tab) {
      PlaylistTab.unsaved => l10n.playlistEmptyUnsaved,
      PlaylistTab.saved => l10n.playlistEmptySaved,
      PlaylistTab.favorites => l10n.playlistEmptyFavorites,
    };
  }

  Widget _buildEmptyTab(
    BuildContext context,
    AppLocalizations l10n,
    PlaylistTab tab,
  ) {
    final (
      icon,
      description,
      primaryLabel,
      primaryIcon,
      onPrimary,
    ) = switch (tab) {
      PlaylistTab.unsaved => (
        Icons.queue_music_rounded,
        'Busque louvores pelo número ou título e adicione-os para montar o repertório do culto.',
        'Buscar Louvores',
        Icons.search_rounded,
        () => context.go(RoutePaths.home),
      ),
      PlaylistTab.saved => (
        Icons.bookmark_outline_rounded,
        'Salve suas seleções de louvores para acessá-las rapidamente em cultos e ensaios.',
        l10n.playlistImport,
        Icons.download_rounded,
        () => _importPlaylist(context),
      ),
      PlaylistTab.favorites => (
        Icons.star_outline_rounded,
        'Toque na estrela de qualquer lista salva para fixá-la nos seus favoritos e encontrá-la rapidamente.',
        null,
        null,
        null,
      ),
    };

    return _buildScrollableEmpty(
      ActionableEmptyState(
        icon: icon,
        title: _emptyMessage(l10n, tab),
        description: description,
        primaryActionLabel: primaryLabel,
        primaryActionIcon: primaryIcon,
        onPrimaryAction: onPrimary != null ? () => onPrimary() : null,
      ),
    );
  }

  Widget _buildScrollableEmpty(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }

  void _toggleLiveMenu() => setState(() => _liveMenuOpen = !_liveMenuOpen);

  /// «Abrir Sala»: sala ao vivo do usuário logado — a antiga ação do Perfil,
  /// agora sub-botão do FAB «Sala ao Vivo». Deslogado, encaminha para o
  /// Perfil (única tela com o login do Google no app).
  Future<void> _openLiveRoom(BuildContext context) async {
    setState(() => _liveMenuOpen = false);
    if (ref.read(authStateProvider).asData?.value == null) {
      context.go(RoutePaths.profile);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    try {
      final room = await ref.read(myLiveRoomProvider.notifier).ensure();
      if (context.mounted) {
        context.go(RoutePaths.liveRoomFor(room.code));
      }
    } on Object {
      if (context.mounted) {
        showAppSnackbar(context, l10n.liveRoomError);
      }
    }
  }

  /// «Entrar na sala»: cola o link/código e abre a sala ao vivo — o par do
  /// «Importar lista» para quem recebeu o link fora do app (ou onde o
  /// Universal Link não abre no app, como o PWA do iOS).
  Future<void> _joinLiveRoom(BuildContext context) async {
    setState(() => _liveMenuOpen = false);
    final code = await showJoinLiveRoomDialog(context);
    if (code == null || !context.mounted) return;
    context.go(liveRoomRouteFor(code));
  }

  Future<void> _importPlaylist(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showImportPlaylistDialog(context);
    if (result == null || !context.mounted) return;

    // Formato histórico sem tradutor: nada a importar.
    if (result.isLegacy) {
      showAppSnackbar(context, l10n.playlistShareLegacyLinkUnsupported);
      return;
    }

    // D6: a lista importada vira a ativa e a anterior continua salva — nada
    // a "substituir", logo nada a confirmar (paridade com o deep link).
    final SharedImportOutcome outcome;
    try {
      outcome = await ref
          .read(playlistsProvider.notifier)
          .importSharedFromUrl(params: result);
    } on StorageUnavailableException catch (e) {
      debugPrint('[playlists] import sem armazenamento: $e');
      if (context.mounted) {
        showAppSnackbar(context, l10n.offlineStorageUnavailable);
      }
      return;
    }
    if (!context.mounted) return;

    switch (outcome.status) {
      case SharedImportStatus.invalid:
        showAppSnackbar(context, l10n.playlistImportInvalidUrl);
      case SharedImportStatus.legacy:
        showAppSnackbar(context, l10n.playlistShareLegacyLinkUnsupported);
      case SharedImportStatus.failed:
        showAppSnackbar(context, l10n.deepLinkImportFailed);
      case SharedImportStatus.imported:
        ref.read(playlistsUiProvider.notifier).selectTab(PlaylistTab.saved);
        showAppSnackbar(
          context,
          outcome.skippedCount > 0
              ? l10n.playlistImportedWithSkipped(outcome.skippedCount)
              : l10n.playlistImported,
        );
    }
  }

  Future<void> _deleteAllUnsaved(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10n.playlistDeleteAllUnsavedTitle,
      message: l10n.playlistDeleteAllUnsavedMessage,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(playlistsProvider.notifier).deleteAllUnsaved();
    } on StorageUnavailableException catch (e) {
      // Isar fechado (web em modo degradado): a escrita não pode fingir
      // sucesso, e o usuário precisa saber por que a lista continua aí.
      debugPrint('[playlists] limpeza sem armazenamento: $e');
      if (context.mounted) {
        showAppSnackbar(context, l10n.offlineStorageUnavailable);
      }
      return;
    }
    if (context.mounted) {
      showAppSnackbar(context, l10n.playlistDeleteAllUnsavedDone);
    }
  }

  /// Avisa que listas sumiram porque alguém as apagou em outro aparelho.
  ///
  /// Não é erro (não vai para o banner), mas some da tela sem explicação seria
  /// pior: vira snackbar informativo (spec A.2). Só quando a rodada terminou e
  /// o resultado é novo — um rebuild não repete o aviso.
  void _announceRemoteRemovals(
    PlaylistSyncState? previous,
    PlaylistSyncState next,
  ) {
    if (next.isSyncing) return;
    final result = next.lastResult;
    if (result == null || result.deletedRemotely == 0) return;
    if (identical(previous?.lastResult, result)) return;
    if (!mounted) return;
    showAppSnackbar(
      context,
      AppLocalizations.of(context)!
          .playlistsRemovedRemotely(result.deletedRemotely),
    );
  }

  Future<void> _showMobileActionsSheet(
    BuildContext context,
    AppLocalizations l10n,
    PlaylistTab currentTab,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.fromBorderSide(
              BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.title.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.playlist_add,
                        color: AppColors.title,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.playlistsActionsTitle,
                          style: AppTypography.headline.copyWith(
                            fontSize: 18,
                            color: AppColors.title,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.carouselListClose,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close, color: AppColors.title),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _PlaylistSheetActionTile(
                    icon: Icons.download,
                    label: l10n.playlistImport,
                    highlighted: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_importPlaylist(context));
                    },
                  ),
                  const SizedBox(height: 8),
                  _PlaylistSheetActionTile(
                    icon: Icons.sensors,
                    label: l10n.liveOpenRoom,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_openLiveRoom(context));
                    },
                  ),
                  const SizedBox(height: 8),
                  _PlaylistSheetActionTile(
                    icon: Icons.meeting_room,
                    label: l10n.liveJoinRoom,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_joinLiveRoom(context));
                    },
                  ),
                  if (currentTab == PlaylistTab.unsaved) ...[
                    const SizedBox(height: 8),
                    _PlaylistSheetActionTile(
                      icon: Icons.delete_sweep_outlined,
                      label: l10n.playlistDeleteAllUnsaved,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_deleteAllUnsaved(context));
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.listen<List<PlaylistViewItem>>(playlistsProvider, (_, next) {
      final activeIds = {for (final item in next) item.playlist.playlistId};
      _tileKeys.removeWhere((id, _) => !activeIds.contains(id));
    });
    final currentTab = ref.watch(playlistsUiProvider.select((u) => u.tab));
    final syncing = ref.watch(playlistSyncProvider.select((s) => s.isSyncing));
    ref.listen(playlistsUiProvider, (_, next) => _syncTabFromProvider(next));
    ref.listen(playlistSyncProvider, _announceRemoteRemovals);

    final isCompact =
        MediaQuery.sizeOf(context).width < kSidebarCompactBreakpoint;
    final showSocial = ref.watch(featureFlagsProvider.select((f) => f.social));

    return Scaffold(
      floatingActionButton: isCompact
          ? SpotlightGuideTarget(
              id: 'playlists-import-button',
              child: SpotlightGuideTarget(
                id: 'playlists-live-room-button',
                child: FloatingActionButton.extended(
                  heroTag: 'playlists-mobile-actions',
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.audioSurface,
                  onPressed: () => unawaited(
                    _showMobileActionsSheet(context, l10n, currentTab),
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.playlistsActionsButton),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          SpotlightGuideTarget(
            id: 'playlists-tabs',
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              child: TabBar(
                controller: _tabController,
                labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                tabs: [
                  _buildTab(
                    icon: Icons.queue_music_rounded,
                    label: l10n.playlistTabUnsaved,
                  ),
                  _buildTab(
                    icon: Icons.bookmark_outline_rounded,
                    label: l10n.playlistTabSaved,
                    trailing: syncing
                        ? const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                  _buildTab(
                    icon: Icons.star_outline_rounded,
                    label: l10n.playlistTabFavorites,
                  ),
                ],
              ),
            ),
          ),
          const PlaylistSyncErrorBanner(),
          if (!isCompact)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (showSocial)
                    const PublicPlaylistsEntryButton()
                  else
                    const SizedBox.shrink(),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (currentTab == PlaylistTab.unsaved)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.card,
                            side: BorderSide(
                              color: AppColors.gold.withValues(alpha: 0.5),
                            ),
                          ),
                          onPressed: () => _deleteAllUnsaved(context),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.playlistDeleteAllUnsaved),
                        ),
                      SpotlightGuideTarget(
                        id: 'playlists-live-room-button',
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.card,
                            backgroundColor: _liveMenuOpen
                                ? AppColors.gold.withValues(alpha: 0.18)
                                : AppColors.btnBackground,
                            side: const BorderSide(color: AppColors.gold),
                          ),
                          onPressed: _toggleLiveMenu,
                          icon: Icon(
                            _liveMenuOpen ? Icons.close : Icons.sensors,
                            size: 18,
                          ),
                          label: Text(l10n.liveRoomMenu),
                        ),
                      ),
                      if (_liveMenuOpen) ...[
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.btnBackground,
                            foregroundColor: AppColors.textLight,
                          ),
                          onPressed: () => _openLiveRoom(context),
                          icon: const Icon(Icons.sensors, size: 18),
                          label: Text(l10n.liveOpenRoom),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.btnBackground,
                            foregroundColor: AppColors.textLight,
                          ),
                          onPressed: () => _joinLiveRoom(context),
                          icon: const Icon(Icons.meeting_room, size: 18),
                          label: Text(l10n.liveJoinRoom),
                        ),
                      ],
                      SpotlightGuideTarget(
                        id: 'playlists-import-button',
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.audioSurface,
                          ),
                          onPressed: () => _importPlaylist(context),
                          icon: const Icon(Icons.download, size: 18),
                          label: Text(l10n.playlistImport),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else if (showSocial)
            const PublicPlaylistsEntryButton(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: PlaylistTab.values
                  .map(
                    (tab) => _PlaylistTabBody(
                      tab: tab,
                      keyForPlaylist: _keyFor,
                      emptyTabBuilder: () => _buildEmptyTab(context, l10n, tab),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required IconData icon,
    required String label,
    Widget? trailing,
  }) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _PlaylistSheetActionTile extends StatelessWidget {
  const _PlaylistSheetActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted
          ? AppColors.gold.withValues(alpha: 0.2)
          : AppColors.title.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: highlighted
                  ? AppColors.gold
                  : AppColors.title.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.title, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.label.copyWith(
                    color: AppColors.title,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: AppColors.title.withValues(alpha: 0.6),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistTabBody extends ConsumerWidget {
  const _PlaylistTabBody({
    required this.tab,
    required this.keyForPlaylist,
    required this.emptyTabBuilder,
  });

  final PlaylistTab tab;
  final GlobalKey Function(String playlistId) keyForPlaylist;
  final Widget Function() emptyTabBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(playlistsProvider);
    final items = ref.read(playlistsProvider.notifier).itemsForTab(tab);
    if (items.isEmpty) {
      return emptyTabBuilder();
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return PlaylistListTile(
          key: keyForPlaylist(item.playlist.playlistId),
          item: item,
          tab: tab,
        );
      },
    );
  }
}
