import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/tutorial/presentation/providers/tutorial_provider.dart';
import '../../../../core/utils/share_position_origin.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../live/presentation/providers/live_projection_provider.dart';
import '../../../playlists/data/providers/playlist_providers.dart';
import '../../../playlists/domain/entities/playlist_share_option.dart';
import '../../../playlists/domain/entities/saved_playlist.dart';
import '../../../playlists/presentation/providers/active_playlist_editor.dart';
import '../../../playlists/presentation/providers/active_playlist_provider.dart';
import '../../../playlists/presentation/providers/playlist_share_actions_provider.dart';
import '../../../playlists/presentation/providers/playlists_provider.dart';
import '../../../playlists/presentation/widgets/playlist_share_sheet.dart';
import '../../../playlists/presentation/widgets/save_playlist_dialog.dart';
import '../../domain/entities/carousel_item.dart';
import '../providers/carousel_focused_index_provider.dart';
import '../providers/carousel_items_provider.dart';
import '../providers/currently_open_item_provider.dart';
import '../utils/save_active_playlist_from_bar.dart';
import 'active_list_panel.dart';
import 'carousel_clear_choice_dialog.dart';
import 'carousel_swap_material_button.dart';

/// Proxy transparente para [ReorderableListView.proxyDecorator] no bottom sheet
/// de seleção temporária e no painel lateral do leitor.
Widget carouselSelectionReorderProxyDecorator(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) => Material(
      color: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      child: child,
    ),
    child: child,
  );
}

/// Abre Bottom Sheet responsivo com **a lista ativa inteira** (PDF, cifra,
/// gesto, partitura, letra e áudio juntos), edição de nome e ações da lista.
Future<void> showCarouselSelectionSheet(
  BuildContext context, {
  Future<void> Function(String removedMaterialId)? onItemRemoved,
  Future<void> Function(CarouselItem item)? onItemTap,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _CarouselSelectionBottomSheet(
      onItemRemoved: onItemRemoved,
      onItemTap: onItemTap == null
          ? null
          : (item) async {
              Navigator.of(sheetContext).pop();
              await onItemTap(item);
            },
    ),
  );
}

class _CarouselSelectionBottomSheet extends ConsumerStatefulWidget {
  const _CarouselSelectionBottomSheet({this.onItemRemoved, this.onItemTap});

  final Future<void> Function(String removedMaterialId)? onItemRemoved;
  final Future<void> Function(CarouselItem item)? onItemTap;

  @override
  ConsumerState<_CarouselSelectionBottomSheet> createState() =>
      _CarouselSelectionBottomSheetState();
}

class _CarouselSelectionBottomSheetState
    extends ConsumerState<_CarouselSelectionBottomSheet> {
  final SpotlightGuidePortalController _portalController =
      SpotlightGuidePortalController();
  var _sharing = false;

  @override
  void initState() {
    super.initState();
    try {
      ref
          .read(tutorialControllerProvider)
          .pushPortalController(_portalController);
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      if (_portalController.isShowing) {
        _portalController.hide();
      }
      ref
          .read(tutorialControllerProvider)
          .popPortalController(_portalController);
    } catch (_) {}
    super.dispose();
  }

  /// Some sozinho quando a última entrada é removida — o desfazer não existe
  /// aqui, então uma lista vazia não tem mais o que mostrar.
  Future<void> _handleRemoved(CarouselItem item) async {
    if (!mounted) return;

    if (ref.read(carouselItemsProvider).isEmpty &&
        ref.read(currentlyOpenItemProvider) == null) {
      Navigator.of(context).pop();
      return;
    }

    await widget.onItemRemoved?.call(item.materialId);
  }

  Future<void> _editListName(
    BuildContext context,
    SavedPlaylist playlist,
    AppLocalizations l10n,
  ) async {
    if (!playlist.salva) {
      await saveActivePlaylistFromBar(
        context,
        ref,
        initialName: playlist.nome,
      );
      return;
    }
    final nome = await showSavePlaylistDialog(
      context,
      initialName: playlist.nome,
      title: l10n.playlistRenameTitle,
      confirmLabel: l10n.playlistRenameConfirm,
    );
    if (nome == null || !context.mounted) return;
    await ref
        .read(playlistsProvider.notifier)
        .rename(playlistId: playlist.playlistId, nome: nome);
  }

  Future<void> _shareList(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final shareOrigin = sharePositionOriginFromContextOrFallback(context);
    final active = ref.read(activePlaylistProvider);
    if (active == null || active.entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.playlistEmptyPdfList)),
      );
      return;
    }

    final entries = ref
        .read(activeEntriesProvider)
        .map((activeEntry) => activeEntry.entry)
        .toList(growable: false);
    final option = await showPlaylistShareSheet(context);
    if (option == null || !context.mounted) return;

    setState(() => _sharing = true);
    try {
      await ref
          .read(playlistShareActionsProvider.notifier)
          .share(
            context,
            PlaylistShareContext(
              playlistId: active.playlistId,
              nome: active.nome,
              entries: entries,
              fromCarousel: true,
            ),
            option,
            sharePositionOrigin: shareOrigin,
          );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _clearList(BuildContext context) async {
    final activeId = ref.read(activePlaylistIdProvider);
    var canDelete = false;
    if (activeId != null) {
      final active = await ref
          .read(playlistRepositoryProvider)
          .getById(activeId);
      canDelete = active != null && !active.salva;
    }
    if (!context.mounted) return;
    final choice = await showCarouselClearChoiceDialog(
      context,
      canDelete: canDelete,
    );
    if (choice == null || !context.mounted) return;
    final playlists = ref.read(playlistsProvider.notifier);
    switch (choice) {
      case CarouselClearChoice.newList:
        await playlists.startNewEmptySelection();
      case CarouselClearChoice.deleteList:
        await playlists.deleteActiveUnsavedPlaylist();
    }
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final live = ref.watch(liveProjectionProvider);
    final following = live != null;
    final playlist = ref.watch(activePlaylistProvider);
    final items = ref.watch(carouselItemsProvider);
    final focusedIndex = ref.watch(carouselFocusedIndexProvider);
    final openItem = ref.watch(currentlyOpenItemProvider);

    final CarouselItem? currentItem;
    if (openItem != null) {
      currentItem = openItem;
    } else if (items.isNotEmpty) {
      currentItem = items[focusedIndex.clamp(0, items.length - 1)];
    } else {
      currentItem = null;
    }

    final swapGroup = currentItem == null
        ? null
        : resolveCarouselSwapMaterialGroup(
            ref,
            materialId: currentItem.isAudio ? null : currentItem.materialId,
            audioId: currentItem.isAudio ? currentItem.materialId : null,
          );

    final String headerTitle;
    if (live != null) {
      headerTitle = live.name;
    } else if (playlist != null) {
      final nome = playlist.nome.trim();
      headerTitle = playlist.salva && nome.isNotEmpty
          ? nome
          : l10n.playlistDraftLabel;
    } else {
      headerTitle = l10n.carouselListTitle;
    }

    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    final actionButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.title,
      side: BorderSide(
        color: AppColors.gold.withValues(alpha: 0.75),
        width: 1.2,
      ),
      backgroundColor: AppColors.gold.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      visualDensity: VisualDensity.compact,
    );

    return SpotlightGuidePortal(
      controller: _portalController,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.fromBorderSide(
                BorderSide(color: AppColors.gold, width: 1.5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
                  child: Row(
                    children: [
                      Icon(
                        following ? Icons.sensors : Icons.queue_music,
                        color: AppColors.title,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          headerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headline.copyWith(
                            fontSize: 18,
                            color: AppColors.title,
                          ),
                        ),
                      ),
                      if (!following && playlist != null)
                        IconButton(
                          tooltip: l10n.carouselEditListName,
                          onPressed: () => unawaited(
                            _editListName(context, playlist, l10n),
                          ),
                          icon: const Icon(Icons.edit, size: 20),
                          color: AppColors.title,
                        ),
                      SpotlightGuideTarget(
                        id: 'active-list-info',
                        child: IconButton(
                          tooltip: l10n.tutorialTooltipHowToManageList,
                          onPressed: () {
                            try {
                              final container = ProviderScope.containerOf(
                                context,
                                listen: false,
                              );
                              container
                                  .read(tutorialControllerProvider)
                                  .startCarouselSelectionTutorial(context);
                            } catch (_) {}
                          },
                          icon: const Icon(
                            Icons.info_outline,
                            color: AppColors.title,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.carouselListClose,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: AppColors.title),
                      ),
                    ],
                  ),
                ),
                if (swapGroup != null || !following)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (swapGroup != null && currentItem != null)
                          OutlinedButton.icon(
                            style: actionButtonStyle,
                            onPressed: () => showCarouselSwapMaterialSheet(
                              context: context,
                              ref: ref,
                              group: swapGroup,
                              currentMaterialId: currentItem!.isAudio
                                  ? null
                                  : currentItem.materialId,
                              currentEntryKey: currentItem.key,
                            ),
                            icon: const Icon(
                              Icons.change_circle_outlined,
                              size: 18,
                            ),
                            label: Text(l10n.carouselMaterial),
                          ),
                        if (!following)
                          OutlinedButton.icon(
                            style: actionButtonStyle,
                            onPressed: _sharing
                                ? null
                                : () => unawaited(_shareList(context, l10n)),
                            icon: _sharing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.title,
                                    ),
                                  )
                                : Icon(Icons.adaptive.share, size: 18),
                            label: Text(l10n.carouselSharePlaylist),
                          ),
                        if (!following)
                          SpotlightGuideTarget(
                            id: 'active-list-clear',
                            child: OutlinedButton.icon(
                              style: actionButtonStyle,
                              onPressed: () => unawaited(_clearList(context)),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(l10n.carouselClear),
                            ),
                          ),
                      ],
                    ),
                  ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.gold.withValues(alpha: 0.35),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    child: ActiveListPanel(
                      onOpen: widget.onItemTap,
                      onRemoved: _handleRemoved,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
