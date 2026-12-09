import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/platform/platform_capabilities_provider.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/tutorial/presentation/providers/tutorial_provider.dart';
import '../../../../core/utils/material_id_kind.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../audio_flags/domain/entities/saved_audio_flag.dart';
import '../../../audio_flags/presentation/providers/audio_flag_sync_provider.dart';
import '../../../audio_flags/presentation/providers/audio_flags_for_track_provider.dart';
import '../../../audio_flags/presentation/utils/audio_flag_time_format.dart';
import '../../../audio_flags/presentation/widgets/add_audio_flag_dialog.dart';
import '../../../audio_flags/presentation/widgets/audio_flag_list.dart';
import '../../../audio_flags/presentation/widgets/audio_flag_sync_error_row.dart';
import '../../../catalog/domain/utils/louvor_material_icons.dart';
import '../../../contributions/domain/entities/contribution_kind.dart';
import '../../../contributions/domain/entities/contribution_target.dart';
import '../../../contributions/presentation/utils/open_contribute.dart';
import '../../../offline/presentation/widgets/reader_offline_button.dart';
import '../../data/web_audio_environment.dart';
import '../../domain/entities/audio_track.dart';
import '../providers/audio_follow_reader_provider.dart';
import '../providers/audio_player_position_provider.dart';
import '../providers/audio_player_session_provider.dart';
import 'audio_seek_bar.dart';
import 'audio_web_platform_hint.dart';

/// Velocidades oferecidas no player de áudio (C12).
const List<double> kAudioSpeedOptions = [0.75, 1.0, 1.25, 1.5];

/// Formata a velocidade pro rótulo do menu — vírgula decimal, sem zero à
/// direita (`1.0` -> `1`, `1.25` -> `1,25`).
@visibleForTesting
String formatAudioSpeed(double speed) {
  if (speed == speed.roundToDouble()) return speed.toInt().toString();
  return speed.toString().replaceAll('.', ',');
}

/// Regra C12: marcador pode ser adicionado com o áudio tocando ou pausado.
@visibleForTesting
bool audioPlayerCanAddFlag(AudioTrack? track) => track != null;

/// Abre o reprodutor completo de áudio em um Bottom Sheet responsivo
/// (mobile, tablet e desktop), substituindo a antiga página cheia `/audio`.
Future<void> showAudioPlayerBottomSheet(BuildContext context) {
  final parentContext = context;
  final container = ProviderScope.containerOf(context, listen: false);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AudioPlayerBottomSheet(
      onOpenReading: (groupId) async {
        if (!parentContext.mounted) return;
        await openMaterialForGroupInReaderWithRead(
          read: container.read,
          context: parentContext,
          groupId: groupId,
        );
      },
    ),
  );
}

/// Bottom Sheet completo do reprodutor de áudio Coldigom.
///
/// Características:
/// - Superfície escura elevada ([AppColors.audioSurface]) com acento dourado.
/// - Barra de progresso (`AudioSeekBar`) em uma **linha exclusiva** de ponta a
///   ponta para facilitar o arraste em qualquer tela.
/// - Transporte com `-5s` (`Icons.replay_5`), Play/Pause e `+5s`
///   (`Icons.forward_5`), além de repetição e velocidade.
/// - Todos os botões possuem ícone próprio.
class AudioPlayerBottomSheet extends ConsumerStatefulWidget {
  const AudioPlayerBottomSheet({this.onOpenReading, super.key});

  /// Callback opcional fornecido por [showAudioPlayerBottomSheet] usando o
  /// contexto e o container do shell (seguro após fechar o sheet).
  final Future<void> Function(String groupId)? onOpenReading;

  @override
  ConsumerState<AudioPlayerBottomSheet> createState() =>
      _AudioPlayerBottomSheetState();
}

class _AudioPlayerBottomSheetState
    extends ConsumerState<AudioPlayerBottomSheet> {
  final SpotlightGuidePortalController _portalController =
      SpotlightGuidePortalController();
  TutorialController? _tutorialController;

  @override
  void initState() {
    super.initState();
    try {
      _tutorialController = ref.read(tutorialControllerProvider);
      _tutorialController?.pushPortalController(_portalController);
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      if (_portalController.isShowing) {
        _portalController.hide();
      }
      _tutorialController?.popPortalController(_portalController);
    } catch (_) {}
    super.dispose();
  }

  Future<void> _addFlag(
    BuildContext context,
    String audioId,
    Duration position,
  ) async {
    final label = await showAddAudioFlagDialog(context);
    if (label == null || !context.mounted) return;
    await ref
        .read(audioFlagActionsProvider)
        .add(
          audioId: audioId,
          positionMs: position.inMilliseconds,
          label: label,
        );
  }

  void _handleOpenReading(BuildContext context, String groupId) {
    final onOpenReading = widget.onOpenReading;
    if (onOpenReading != null) {
      Navigator.of(context).pop();
      unawaited(onOpenReading(groupId));
      return;
    }
    final container = ProviderScope.containerOf(context, listen: false);
    Navigator.of(context).pop();
    unawaited(
      openMaterialForGroupInReaderWithRead(
        read: container.read,
        context: context,
        groupId: groupId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ref.listen(audioFlagSyncProvider, (_, _) {});
    final session = ref.watch(audioPlayerSessionProvider);
    final track = session.currentTrack;
    final audioId = track?.audioId ?? '';
    final flagsAsync = ref.watch(audioFlagsForTrackProvider(audioId));
    final flags = flagsAsync.asData?.value ?? const [];

    final title = track == null
        ? l10n.audioPlayerTitle
        : (track.numero.isNotEmpty
              ? '#${track.numero} — ${track.nome}'
              : track.nome);
    final subtitleParts = <String>[
      if (track != null && track.categoria.isNotEmpty) track.categoria,
      if (track != null && track.author.isNotEmpty) track.author,
      if (track != null && track.classificacao.isNotEmpty) track.classificacao,
    ];

    final canAddFlag = audioPlayerCanAddFlag(track);
    final materialPdfId = track == null
        ? null
        : ref.watch(materialForGroupProvider(track.groupId));
    final followingAudio = ref.watch(audioFollowReaderProvider);

    final size = MediaQuery.sizeOf(context);
    final maxWidth = size.width >= kSidebarExpandedBreakpoint
        ? 780.0
        : (size.width >= kSidebarCompactBreakpoint ? 700.0 : double.infinity);
    final isCompact = size.width < kSidebarCompactBreakpoint;

    final darkChipButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.textLight,
      backgroundColor: Colors.white.withValues(alpha: 0.06),
      side: BorderSide(color: AppColors.gold.withValues(alpha: 0.42)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      visualDensity: VisualDensity.compact,
    );

    final seekButtonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.textLight,
      disabledForegroundColor: AppColors.textLight.withValues(alpha: 0.35),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    return SpotlightGuidePortal(
      controller: _portalController,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: size.height * 0.88,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.audioSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              border: Border.fromBorderSide(
                BorderSide(color: Color(0x73D4AF37), width: 1.5),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Cabeçalho da faixa + Abrir leitura + Info + Recolher
                  SpotlightGuideTarget(
                    id: 'audio-track-info',
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.5),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            LouvorMaterialIcons.audio,
                            color: AppColors.goldLight,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headline.copyWith(
                                  fontSize: 18,
                                  color: AppColors.textLight,
                                ),
                              ),
                              if (subtitleParts.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitleParts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body.copyWith(
                                    fontSize: 13,
                                    color: AppColors.placeholder.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (track != null && materialPdfId != null)
                          isCompact
                              ? IconButton(
                                  tooltip: l10n.audioOpenReading,
                                  onPressed: () =>
                                      _handleOpenReading(context, track.groupId),
                                  icon: const Icon(
                                    Icons.menu_book,
                                    color: AppColors.card,
                                  ),
                                )
                              : OutlinedButton.icon(
                                  style: darkChipButtonStyle,
                                  onPressed: () =>
                                      _handleOpenReading(context, track.groupId),
                                  icon: const Icon(Icons.menu_book, size: 18),
                                  label: Text(l10n.audioOpenReading),
                                ),
                        IconButton(
                          tooltip: l10n.tutorialHowToUseScreen,
                          onPressed: () {
                            try {
                              ref
                                  .read(tutorialControllerProvider)
                                  .startTutorialForRoute(
                                    context,
                                    RoutePaths.audio,
                                  );
                            } catch (_) {}
                          },
                          icon: const Icon(
                            Icons.info_outline,
                            color: AppColors.card,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.carouselListClose,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // LINHA EXCLUSIVA DO SEEKER (largura total, sem botões competindo)
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.24),
                      ),
                    ),
                    child: SpotlightGuideTarget(
                      id: 'audio-seek-bar',
                      child: _SheetAudioSeekBar(flags: flags),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Transporte: Repetir · Voltar 5s · Play/Pause · Avançar 5s · Velocidade
                  SpotlightGuideTarget(
                    id: 'audio-transport-controls',
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        IconButton(
                          tooltip: session.repeatCurrentTrack
                              ? l10n.audioStopRepeatingCurrentTrack
                              : l10n.audioRepeatCurrentTrack,
                          isSelected: session.repeatCurrentTrack,
                          onPressed: () => ref
                              .read(audioPlayerSessionProvider.notifier)
                              .setRepeatCurrentTrack(
                                !session.repeatCurrentTrack,
                              ),
                          icon: Icon(
                            session.repeatCurrentTrack
                                ? Icons.repeat_one
                                : Icons.repeat,
                            color: session.repeatCurrentTrack
                                ? AppColors.goldLight
                                : AppColors.textLight.withValues(alpha: 0.8),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: seekButtonStyle,
                          onPressed: track == null
                              ? null
                              : () => ref
                                    .read(audioPlayerSessionProvider.notifier)
                                    .seekBy(const Duration(seconds: -5)),
                          icon: const Icon(Icons.replay_5, size: 22),
                          label: Text(l10n.audioSeekBack5),
                        ),
                        IconButton.filled(
                          tooltip: session.playing
                              ? l10n.audioPause
                              : l10n.audioPlay,
                          onPressed: session.buffering
                              ? null
                              : () => ref
                                    .read(audioPlayerSessionProvider.notifier)
                                    .playPause(),
                          iconSize: 36,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.audioSurface,
                            disabledBackgroundColor: AppColors.gold.withValues(
                              alpha: 0.4,
                            ),
                            fixedSize: const Size(60, 60),
                          ),
                          icon: session.buffering
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.audioSurface,
                                  ),
                                )
                              : Icon(
                                  session.playing
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                ),
                        ),
                        OutlinedButton.icon(
                          style: seekButtonStyle,
                          onPressed: track == null
                              ? null
                              : () => ref
                                    .read(audioPlayerSessionProvider.notifier)
                                    .seekBy(const Duration(seconds: 5)),
                          icon: const Icon(Icons.forward_5, size: 22),
                          label: Text(l10n.audioSeekForward5),
                        ),
                        if (track != null)
                          PopupMenuButton<double>(
                            tooltip: l10n.audioSpeed,
                            initialValue: session.speed,
                            onSelected: (value) => ref
                                .read(audioPlayerSessionProvider.notifier)
                                .setSpeed(value),
                            itemBuilder: (context) => [
                              for (final option in kAudioSpeedOptions)
                                PopupMenuItem<double>(
                                  value: option,
                                  child: Text(
                                    l10n.audioSpeedValue(
                                      formatAudioSpeed(option),
                                    ),
                                  ),
                                ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.gold.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.speed,
                                    size: 16,
                                    color: AppColors.placeholder,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n.audioSpeedValue(
                                      formatAudioSpeed(session.speed),
                                    ),
                                    style: AppTypography.label.copyWith(
                                      color: AppColors.placeholder,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.gold.withValues(alpha: 0.24),
                  ),
                  const SizedBox(height: 12),
                  // Ações rápidas — todos os botões com ícone obrigatório
                  SpotlightGuideTarget(
                    id: 'audio-quick-actions',
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _MarkPointFlagButton(
                              style: darkChipButtonStyle,
                              canAddFlag: canAddFlag,
                              labelPrefix: l10n.audioMarkPoint,
                              onPressed: (position) =>
                                  _addFlag(context, audioId, position),
                            ),
                            OutlinedButton.icon(
                              style: darkChipButtonStyle.copyWith(
                                foregroundColor: WidgetStatePropertyAll(
                                  followingAudio
                                      ? AppColors.goldLight
                                      : AppColors.textLight,
                                ),
                              ),
                              onPressed: () => toggleAudioFollowReader(ref),
                              icon: Icon(
                                followingAudio ? Icons.link : Icons.link_off,
                                size: 16,
                              ),
                              label: Text(l10n.audioFollowReader),
                            ),
                            if (track != null && track.r2Key.isNotEmpty)
                              ReaderOfflineButton(
                                material: (
                                  kind: MaterialKind.audio,
                                  id: track.audioId,
                                  key: track.r2Key,
                                ),
                                color: AppColors.textLight,
                              ),
                            if (track != null)
                              IconButton(
                                tooltip: l10n.contributeReportTooltip,
                                onPressed: () => openContribute(
                                  context,
                                  target: ContributionTarget(
                                    source: ContributionSource.coldigom,
                                    praiseId: track.groupId,
                                    materialId: track.audioId,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.handshake_outlined,
                                  color: AppColors.textLight,
                                ),
                              ),
                          ],
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textLight,
                            side: BorderSide(
                              color: Colors.redAccent.withValues(alpha: 0.65),
                            ),
                            backgroundColor: Colors.redAccent.withValues(
                              alpha: 0.12,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () async {
                            await ref
                                .read(audioPlayerSessionProvider.notifier)
                                .close();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(
                            Icons.stop_circle_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.audioCloseSession),
                        ),
                      ],
                    ),
                  ),
                  const AudioFlagSyncErrorRow(),
                  if (track != null && flags.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SpotlightGuideTarget(
                      id: 'audio-flag-list',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.audioFlagListTitle,
                            style: AppTypography.label.copyWith(
                              color: AppColors.textLight.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 160),
                            child: flags.length <= 3
                                ? AudioFlagList(
                                    flags: flags,
                                    onSeek: (flag) {
                                      ref
                                          .read(
                                            audioPlayerSessionProvider.notifier,
                                          )
                                          .seek(flag.position);
                                    },
                                    onDelete: (flag) {
                                      ref
                                          .read(audioFlagActionsProvider)
                                          .remove(
                                            audioId: audioId,
                                            flagId: flag.flagId,
                                          );
                                    },
                                  )
                                : AudioFlagList(
                                    flags: flags,
                                    shrinkWrap: false,
                                    physics: const ClampingScrollPhysics(),
                                    onSeek: (flag) {
                                      ref
                                          .read(
                                            audioPlayerSessionProvider.notifier,
                                          )
                                          .seek(flag.position);
                                    },
                                    onDelete: (flag) {
                                      ref
                                          .read(audioFlagActionsProvider)
                                          .remove(
                                            audioId: audioId,
                                            flagId: flag.flagId,
                                          );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (session.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      session.notDownloaded
                          ? l10n.audioNotDownloaded
                          : l10n.audioPlaybackError,
                      textAlign: TextAlign.center,
                      style: AppTypography.label.copyWith(
                        color: AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => ref
                            .read(audioPlayerSessionProvider.notifier)
                            .retryCurrent(),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.retry),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.goldLight,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  ],
                  if (ref.watch(platformCapabilitiesProvider).isWeb) ...[
                    const SizedBox(height: 8),
                    AudioWebPlatformHint(
                      message: isIosWebStandalonePwa
                          ? l10n.audioWebIosPwaNotice
                          : l10n.audioWebBackgroundNotice,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAudioSeekBar extends ConsumerWidget {
  const _SheetAudioSeekBar({required this.flags});

  final List<SavedAudioFlag> flags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionState = ref.watch(audioPlayerPositionProvider);
    return RepaintBoundary(
      child: AudioSeekBar(
        position: positionState.position,
        duration: positionState.duration,
        flags: flags,
        onFlagTap: (flag) {
          ref.read(audioPlayerSessionProvider.notifier).seek(flag.position);
        },
        onSeek: (value) {
          ref.read(audioPlayerSessionProvider.notifier).seek(value);
        },
      ),
    );
  }
}

class _MarkPointFlagButton extends ConsumerWidget {
  const _MarkPointFlagButton({
    required this.style,
    required this.canAddFlag,
    required this.labelPrefix,
    required this.onPressed,
  });

  final ButtonStyle style;
  final bool canAddFlag;
  final String labelPrefix;
  final ValueChanged<Duration> onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seconds = ref.watch(
      audioPlayerPositionProvider.select((p) => p.position.inSeconds),
    );
    return OutlinedButton.icon(
      style: style,
      onPressed: !canAddFlag
          ? null
          : () => onPressed(ref.read(audioPlayerPositionProvider).position),
      icon: const Icon(Icons.flag, size: 16),
      label: Text(
        '$labelPrefix (${formatAudioFlagTime(Duration(seconds: seconds))})',
      ),
    );
  }
}
