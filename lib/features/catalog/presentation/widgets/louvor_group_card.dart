import 'dart:async';

import 'package:coldigui/core/errors/user_message_for.dart';
import 'package:coldigui/core/routing/app_router.dart';
import 'package:coldigui/core/widgets/app_snackbar.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/audio_player/presentation/utils/active_list_audio_queue.dart';
import 'package:coldigui/features/audio_player/presentation/utils/open_audio_in_player.dart';
import 'package:coldigui/features/carousel/domain/entities/carousel_item.dart';
import 'package:coldigui/features/carousel/presentation/providers/carousel_items_provider.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_louvor_chip.dart';
import 'package:coldigui/features/carousel/presentation/widgets/chip_parts/peanut_lobe_border.dart';
import 'package:coldigui/features/catalog/domain/entities/catalog_material.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor_group.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_material_lookup_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_search_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/louvor_pdf_download_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/louvor_pdf_download_state.dart';
import 'package:coldigui/features/catalog/presentation/providers/open_material_provider.dart';
import 'package:coldigui/features/catalog/presentation/utils/open_louvor_in_reader.dart';
import 'package:coldigui/features/catalog/presentation/utils/preferred_material_for_group.dart';
import 'package:coldigui/features/catalog/presentation/widgets/material_sheet.dart';
import 'package:coldigui/features/catalog/presentation/widgets/material_sheet_actions.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import 'package:coldigui/features/offline/domain/exceptions/pdf_resolve_exceptions.dart';
import 'package:coldigui/features/offline/presentation/providers/material_availability_map_provider.dart';
import 'package:coldigui/features/offline/presentation/utils/pdf_offline_error_ui.dart';
import 'package:coldigui/features/pdf_opening/domain/entities/pdf_offline_availability.dart';
import 'package:coldigui/features/playlists/domain/entities/playlist_entry.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Card agrupado na Home/Biblioteca — um louvor lógico, vários materiais.
///
/// Tap: sublista se [LouvorGroup.totalMaterials] > 1; senão abre PDF/áudio direto.
/// Trailing +: adiciona ao carousel só com 1 PDF; com vários, + fica no sheet.
/// Long press: abre direto o material favorito do grupo (mesma resolução
/// do "+"); sem favorito adicionável, cai no mesmo caminho do tap.
class LouvorGroupCard extends ConsumerStatefulWidget {
  const LouvorGroupCard({
    required this.group,
    this.isNew = false,
    this.lobePosition,
    this.groupLabel,
    this.dimmed = false,
    this.highlightQuery,
    super.key,
  });

  final LouvorGroup group;

  /// Card vindo só da validação remota — chip «novo» (§6.3).
  final bool isNew;

  /// Gomo do amendoim (`LouvorClusterCard`) — ver `CarouselLouvorChip`.
  /// Com ele o card não leva o espaço de baixo: quem o põe é o cluster.
  final LobePosition? lobePosition;

  /// Etiqueta dourada da versão (`clusterMemberLabel`).
  final String? groupLabel;

  /// Membro que não casou com a busca ou os filtros (D3).
  final bool dimmed;

  /// Termo destacado no título; quando `null`, observa
  /// [homeSearchDebouncedQueryProvider] (compatibilidade com testes isolados).
  final String? highlightQuery;

  @override
  ConsumerState<LouvorGroupCard> createState() => _LouvorGroupCardState();
}

class _LouvorGroupCardState extends ConsumerState<LouvorGroupCard> {
  late Set<String> _cachedPdfIds;
  late Set<String> _cachedAddableIds;
  late List<String> _cachedMaterialIds;
  Louvor? _cachedPrimary;
  AudioTrack? _cachedSingleAudio;

  @override
  void initState() {
    super.initState();
    _rebuildGroupDerivedCaches();
  }

  @override
  void didUpdateWidget(covariant LouvorGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.group, widget.group) &&
        oldWidget.group != widget.group) {
      _rebuildGroupDerivedCaches();
    }
  }

  void _rebuildGroupDerivedCaches() {
    final g = widget.group;
    _cachedPdfIds = {
      for (final section in g.sections)
        for (final material in section.materials) material.pdfId,
    };
    final materials = g.materials;
    _cachedAddableIds = {
      for (final material in materials)
        if (canAddMaterialToPlaylist(material)) material.id,
    };
    _cachedMaterialIds = [for (final m in materials) m.id];
    _cachedPrimary = g.primaryLouvor;
    _cachedSingleAudio =
        (g.totalMaterials == 1 && g.audioTracks.length == 1)
        ? g.audioTracks.first
        : null;
  }

  /// PDF único (sem áudio/YouTube). YouTube sozinho sempre passa pelo sheet.
  Louvor? get _singleLouvor {
    if (widget.group.totalMaterials != 1) return null;
    return _cachedPrimary;
  }

  AudioTrack? get _singleAudio => _cachedSingleAudio;

  CarouselItem _toCarouselItem(Louvor louvor) {
    return CarouselItem(
      materialId: louvor.pdfId,
      index: 0,
      numero: widget.group.numero,
      nome: widget.group.nome,
      categoria: louvor.categoria,
      classificacao: louvor.classificacao,
    );
  }

  Future<void> _openLouvor(Louvor louvor) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await openLouvorInReader(ref: ref, context: context, louvor: louvor);
    } on PdfOfflineUnavailableException catch (e) {
      if (mounted) {
        showPdfOfflineUnavailableSnackbar(context, message: e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        showAppSnackbar(context, louvorPdfErrorMessage(l10n, e));
      }
    }
  }

  Future<void> _openAudio(AudioTrack track) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await openAudioInPlayer(
        ref: ref,
        context: context,
        track: track,
        queue: queueForTrack(
          track: track,
          groupTracks: widget.group.audioTracks,
          activeQueue: activeListAudioQueue(ref),
        ),
      );
    } on Object catch (e) {
      debugPrint('[audio] falha ao abrir ${track.audioId}: $e');
      if (mounted) {
        showAppSnackbar(context, userMessageFor(l10n, e));
      }
    }
  }

  Future<void> _handleTap() async {
    final singleAudio = _singleAudio;
    if (singleAudio != null) {
      await _openAudio(singleAudio);
      return;
    }

    final single = _singleLouvor;
    if (single != null) {
      await _openLouvor(single);
      return;
    }

    // YouTube (mesmo único) sempre via sheet — ícone vermelho e abertura externa.
    await _openMaterialSheet();
  }

  /// Grupo com metadados Coldigom anexados — insumo do `MaterialSheet`.
  LouvorGroup get _resolvedGroup =>
      ref.read(catalogMaterialLookupProvider).withPraiseMeta(widget.group);

  /// Abre o sheet padrão (abre o material tocado, sem trocar a lista ativa).
  ///
  /// Reaberto tanto pelo tap no corpo do card (multi-material) quanto pelo
  /// toque num ícone de `MaterialKindsRow` (C5).
  Future<void> _openMaterialSheet({MaterialKind? initialKind}) async {
    await showMaterialSheet(
      context,
      ref,
      _resolvedGroup,
      initialKind: initialKind,
    );
  }

  Future<void> _handleKindTap(MaterialKind kind) async {
    final group = _resolvedGroup;
    final materials = _materialsForKind(kind, group);
    if (materials.length == 1) {
      await ref
          .read(openMaterialProvider)
          .open(context, ref, materials.first, audioQueue: group.audioTracks);
    } else {
      await _openMaterialSheet(initialKind: kind);
    }
  }

  List<CatalogMaterial> _materialsForKind(
    MaterialKind kind,
    LouvorGroup group,
  ) {
    return switch (kind) {
      MaterialKind.pdf => [
        for (final s in group.sections)
          for (final e in s.materials) PdfMaterial(e.louvor),
      ],
      MaterialKind.chord => [
        for (final c in group.chordMaterials) ChordMaterialRef(c),
      ],
      MaterialKind.gesture => [
        for (final g in group.gestureMaterials) GestureMaterialRef(g),
      ],
      MaterialKind.score => [
        for (final s in group.scoreMaterials) ScoreMaterialRef(s),
      ],
      MaterialKind.audio => [
        for (final a in group.audioTracks) AudioMaterial(a),
      ],
      MaterialKind.youtube => [
        for (final y in group.youtubeMaterials) YoutubeMaterialRef(y),
      ],
      MaterialKind.lyrics => [if (group.lyrics != null) group.lyrics!],
      MaterialKind.unknown => const <CatalogMaterial>[],
    };
  }

  /// Pressionar e segurar o card: com favorito disponível — [preferredMaterial],
  /// o mesmo resolvido pelo "+" — abre-o direto, sem passar pelo sheet.
  ///
  /// Sem favorito adicionável (ex.: grupo só com YouTube), cai no mesmo
  /// caminho do [_handleTap] de hoje — nada muda para esses casos.
  Future<void> _handleLongPress(CatalogMaterial? preferredMaterial) async {
    if (preferredMaterial == null) {
      await _handleTap();
      return;
    }
    await ref
        .read(openMaterialProvider)
        .open(
          context,
          ref,
          preferredMaterial,
          audioQueue: widget.group.audioTracks,
        );
  }

  /// Mesmo caminho do `+` do sheet: o editor decide e a snackbar traduz o
  /// resultado — sem pré-julgar o storage no toque (A8).
  Future<void> _handleAddToCarousel() async {
    final louvor = widget.group.primaryLouvor;
    if (louvor == null) return;

    await addMaterialToActivePlaylist(
      context: context,
      ref: ref,
      material: PdfMaterial(louvor),
    );
  }

  /// "+" sempre visível (C5): adiciona [material] — já resolvido por
  /// [preferredMaterialForGroup] — e mostra «Adicionado à lista» com a ação
  /// «Trocar material», que reabre o sheet no fluxo de troca (`replaceByKey`
  /// da entrada recém-criada).
  Future<void> _handleAddPreferredMaterial(CatalogMaterial material) async {
    final l10n = AppLocalizations.of(context)!;
    final outcome = await ref
        .read(activePlaylistEditorProvider.notifier)
        .addToActive(material.id, kind: material.kind);

    if (!mounted) return;

    if (outcome == AddToActiveOutcome.storageUnavailable) {
      showAppSnackbar(context, l10n.playlistStorageUnavailable);
      return;
    }
    if (outcome == AddToActiveOutcome.following) {
      showAppSnackbar(context, l10n.liveFollowingCannotEdit);
      return;
    }

    // `addToActive` devolve só o desfecho (added/alreadyPresent), não a
    // chave da entrada — a última ocorrência do id na lista ativa é a que
    // acabou de entrar (added) ou a que já estava lá (alreadyPresent), e em
    // ambos os casos é a que faz sentido trocar.
    final key = _lastActiveKeyFor(material.id);
    final resolvedGroup = key == null ? null : _resolvedGroup;
    final snackContext = rootNavigatorKey.currentContext ?? context;
    // alreadyPresent não é "adicionado" — mesma mensagem que o caminho de
    // material único (`addMaterialToActivePlaylist`) usa para o mesmo
    // desfecho; a ação de trocar continua valendo (a entrada já existe).
    final message = outcome == AddToActiveOutcome.alreadyPresent
        ? l10n.carouselAlreadyAdded
        : l10n.cardAddedSwapMaterial;
    showAppSnackbar(
      context,
      message,
      clearPrevious: true,
      action: key == null
          ? null
          : SnackBarAction(
              label: l10n.cardSwapMaterialAction,
              onPressed: () => unawaited(
                _openSwapMaterialSheet(
                  key,
                  resolvedGroup: resolvedGroup!,
                  targetContext: snackContext,
                ),
              ),
            ),
    );
  }

  /// Chave da última ocorrência de [materialId] na lista ativa.
  String? _lastActiveKeyFor(String materialId) {
    String? key;
    for (final entry in ref.read(activeEntriesProvider)) {
      if (entry.id == materialId) key = entry.key;
    }
    return key;
  }

  /// Sheet no fluxo de troca: PDF/áudio substitui a entrada [key] da lista
  /// ativa em vez de só abrir; cifra/YouTube (sem entrada própria) seguem
  /// abrindo normalmente.
  Future<void> _openSwapMaterialSheet(
    String key, {
    required LouvorGroup resolvedGroup,
    required BuildContext targetContext,
  }) async {
    final sheetContext = targetContext.mounted
        ? targetContext
        : (mounted ? context : null);
    if (sheetContext == null) return;
    final container = ProviderScope.containerOf(sheetContext, listen: false);
    if (!mounted) return;
    await showMaterialSheet(
      sheetContext,
      ref,
      resolvedGroup,
      canAddToPlaylist: false,
      currentEntryKey: key,
      onMaterialSelected: (material) async {
        if (material is ChordMaterialRef || material is YoutubeMaterialRef) {
          if (!sheetContext.mounted || !mounted) return;
          await container
              .read(openMaterialProvider)
              .open(
                sheetContext,
                ref,
                material,
                audioQueue: resolvedGroup.audioTracks,
              );
          return;
        }
        await container
            .read(activePlaylistEditorProvider.notifier)
            .replaceByKey(
              key,
              PlaylistEntry(id: material.id, kind: material.kind),
            );
      },
    );
  }

  String? _downloadProgressLabel(
    LouvorPdfDownloadState? state,
    AppLocalizations l10n,
  ) {
    if (state == null || !state.isLoading) return null;
    if (state.showProgressLabel && state.progressFraction != null) {
      final percent = (state.progressFraction! * 100).round();
      return l10n.louvorPdfDownloadingWithProgress(percent);
    }
    return l10n.louvorPdfDownloading;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pdfIds = _cachedPdfIds;
    final activeDownload = ref.watch(
      louvorPdfDownloadProvider.select((states) {
        for (final pdfId in pdfIds) {
          final state = states[pdfId];
          if (state?.isLoading == true) return state;
        }
        return null;
      }),
    );
    final isLoading = activeDownload?.isLoading ?? false;
    final primary = _cachedPrimary;
    final singleAudio = _singleAudio;
    final groupAddableIds = _cachedAddableIds;
    final isAdded = ref.watch(
      activeMaterialIdsProvider.select(
        (ids) => groupAddableIds.any(ids.contains),
      ),
    );
    final isMultiMaterial = widget.group.totalMaterials > 1;
    final hasAudio = widget.group.audioTracks.isNotEmpty;
    final highlightQuery =
        widget.highlightQuery ?? ref.watch(homeSearchDebouncedQueryProvider);
    final lyricsSnippet = widget.group.coldigomMeta?.lyricsExcerpt;

    final chipItem = primary != null
        ? _toCarouselItem(primary)
        : CarouselItem(
            materialId: singleAudio?.audioId ?? widget.group.groupId,
            kind: singleAudio == null
                ? MaterialKind.unknown
                : MaterialKind.audio,
            index: 0,
            numero: widget.group.numero,
            nome: widget.group.nome,
            categoria: hasAudio ? 'Áudio' : '',
            classificacao: singleAudio?.classificacao ?? '',
          );

    // C5: a linha de metadados do card mostra os ícones por tipo de material
    // (`materialKindsGroup` no chip) em vez do resumo textual — a chave
    // `louvorGroupMetadataSummary` fica reservada para o sheet. O progresso
    // de download continua como texto, prioridade sobre os ícones.
    final metadataSummary = _downloadProgressLabel(activeDownload, l10n);

    // C5: "+" sempre visível — primeiro favorito adicionável do grupo
    // (favoriteMaterialKindRankProvider); sem favorito presente, PDF
    // principal, senão o único áudio, senão o primeiro extra adicionável.
    // O caminho de um único PDF é
    // preservado à parte para manter o "já adicionado" (✓) e a snackbar
    // genérica do editor.
    final isSinglePdfOnly = !isMultiMaterial && primary != null;
    final CatalogMaterial? preferredMaterial;
    if (isSinglePdfOnly) {
      preferredMaterial = null;
    } else {
      final favoriteRank = ref.watch(favoriteMaterialKindRankProvider);
      final preferredTypes = ref.watch(favoriteMaterialTypePreferencesProvider);
      preferredMaterial = preferredMaterialForGroup(
        widget.group,
        rank: favoriteRank,
        preferredTypes: preferredTypes,
      );
    }

    // §5.5: o grupo é «disponível» se **algum** material dele está no
    // aparelho — PDF, áudio, cifra ou gestos. Persistente ganha de LRU.
    final materialIds = _cachedMaterialIds;
    final offlineAvailability = ref.watch(
      materialAvailabilityMapProvider.select((map) {
        var best = PdfOfflineAvailability.notAvailable;
        for (final id in materialIds) {
          final value = map[id];
          // `map[id]` é nulável (`PdfOfflineAvailability?`); o `==` acima não
          // promove o tipo, então devolvemos as constantes, não `value`.
          if (value == PdfOfflineAvailability.persistentOffline) {
            return PdfOfflineAvailability.persistentOffline;
          }
          if (value == PdfOfflineAvailability.cachedLru) {
            best = PdfOfflineAvailability.cachedLru;
          }
        }
        return best;
      }),
    );

    final VoidCallback? onAdd = isLoading || isAdded
        ? null
        : isSinglePdfOnly
        ? _handleAddToCarousel
        : switch (preferredMaterial) {
            null => null,
            final resolvedPreferred => () =>
                unawaited(_handleAddPreferredMaterial(resolvedPreferred)),
          };

    final chip = CarouselLouvorChip(
      item: chipItem,
      metadataSummary: metadataSummary,
      materialKindsGroup: widget.group,
      onMaterialKindTap: (kind) => unawaited(_handleKindTap(kind)),
      highlightQuery: highlightQuery,
      lyricsSnippet: lyricsSnippet,
      onTap: isLoading ? null : _handleTap,
      onLongPress: isLoading
          ? null
          : () => unawaited(_handleLongPress(preferredMaterial)),
      onAdd: onAdd,
      isAdded: isAdded,
      loading: isLoading,
      offlineAvailability: offlineAvailability,
      isNew: widget.isNew,
      lobePosition: widget.lobePosition,
      groupLabel: widget.groupLabel,
      dimmed: widget.dimmed,
    );
    return widget.lobePosition == null
        ? Padding(padding: const EdgeInsets.only(bottom: 8), child: chip)
        : chip;
  }
}
