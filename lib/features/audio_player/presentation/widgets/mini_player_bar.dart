import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../audio_flags/domain/entities/saved_audio_flag.dart';
import '../../../audio_flags/presentation/providers/audio_flag_sync_provider.dart';
import '../../../audio_flags/presentation/providers/audio_flags_for_track_provider.dart';
import '../../../audio_flags/presentation/utils/audio_flag_time_format.dart';
import '../providers/audio_player_position_provider.dart';
import '../providers/audio_player_session_provider.dart';
import 'audio_player_bottom_sheet.dart';
import 'audio_seek_bar.dart';
import 'mini_player_bar_metrics.dart';

/// Mini-player persistente ancorado na base do shell em superfície escura
/// ([AppColors.audioSurface]).
///
/// Sem faixa tocando ([AudioPlayerSessionState.currentTrack] nulo), retorna
/// [SizedBox.shrink].
///
/// - Mobile (`< 700 px`): barra fina de progresso + marcadores no topo, título,
///   tempo, Play/Pause e botão para expandir [AudioPlayerBottomSheet].
/// - Tablet / Desktop (`>= 700 px`): título, seek arrastável com marcadores,
///   `-5s` (`Icons.replay_5`), Play/Pause, `+5s` (`Icons.forward_5`),
///   expandir Bottom Sheet e fechar.
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({this.overlay = false, super.key});

  /// Mantido por compatibilidade de assinatura com testes; em fullscreen o shell
  /// não exibe mais barras sobrepostas.
  final bool overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(
      audioPlayerSessionProvider.select((s) => s.currentTrack),
    );
    if (track == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final playing = ref.watch(
      audioPlayerSessionProvider.select((s) => s.playing),
    );
    final buffering = ref.watch(
      audioPlayerSessionProvider.select((s) => s.buffering),
    );
    final errorMessage = ref.watch(
      audioPlayerSessionProvider.select((s) => s.errorMessage),
    );
    final notDownloaded = ref.watch(
      audioPlayerSessionProvider.select((s) => s.notDownloaded),
    );
    ref.listen(audioFlagSyncProvider, (_, _) {});
    final flags =
        ref.watch(audioFlagsForTrackProvider(track.audioId)).asData?.value ??
        const <SavedAudioFlag>[];

    final title = track.numero.isNotEmpty
        ? '${track.numero} — ${track.nome}'
        : track.nome;

    final fg = AppColors.textLight;
    final iconButtonStyle = IconButton.styleFrom(
      foregroundColor: fg,
      disabledForegroundColor: fg.withValues(alpha: 0.35),
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final playButton = IconButton.filled(
      tooltip: playing ? l10n.audioPause : l10n.audioPlay,
      iconSize: 22,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.audioSurface,
        disabledBackgroundColor: AppColors.gold.withValues(alpha: 0.4),
        fixedSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: buffering
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.audioSurface,
              ),
            )
          : Icon(playing ? Icons.pause : Icons.play_arrow),
      onPressed: buffering
          ? null
          : () => ref.read(audioPlayerSessionProvider.notifier).playPause(),
    );

    return Material(
      color: AppColors.audioSurface,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: AppColors.gold.withValues(alpha: 0.42),
                width: 1,
              ),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact =
                  constraints.maxWidth < kSidebarCompactBreakpoint;

              if (isCompact) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CompactProgressStripWatcher(flags: flags),
                    SizedBox(
                      height: 50,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => unawaited(
                                  showAudioPlayerBottomSheet(context),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: AppColors.gold.withValues(
                                            alpha: 0.16,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.gold.withValues(
                                              alpha: 0.35,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.music_note,
                                          color: AppColors.goldLight,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.label
                                                  .copyWith(
                                                    color: fg,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    height: 1.15,
                                                  ),
                                            ),
                                            const _CompactPositionLabel(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (errorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Tooltip(
                                  message: notDownloaded
                                      ? l10n.audioNotDownloaded
                                      : l10n.audioPlaybackError,
                                  child: Icon(
                                    Icons.error_outline,
                                    color: fg,
                                    size: 18,
                                  ),
                                ),
                              ),
                            playButton,
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: l10n.miniPlayerOpenScreen,
                              iconSize: 22,
                              style: iconButtonStyle,
                              icon: const Icon(Icons.keyboard_arrow_up),
                              onPressed: () => unawaited(
                                showAudioPlayerBottomSheet(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }

              return SizedBox(
                height: kMiniPlayerBarHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        flex: 2,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              unawaited(showAudioPlayerBottomSheet(context)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.music_note,
                                  size: 18,
                                  color: AppColors.goldLight,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.label.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _DesktopSeekBarWatcher(flags: flags),
                      ),
                      const SizedBox(width: 8),
                      if (errorMessage != null)
                        Tooltip(
                          message: notDownloaded
                              ? l10n.audioNotDownloaded
                              : l10n.audioPlaybackError,
                          child: Icon(
                            Icons.error_outline,
                            color: fg,
                            size: 18,
                          ),
                        ),
                      IconButton(
                        tooltip: l10n.audioSeekBack5,
                        iconSize: 22,
                        style: iconButtonStyle,
                        icon: const Icon(Icons.replay_5),
                        onPressed: () => ref
                            .read(audioPlayerSessionProvider.notifier)
                            .seekBy(const Duration(seconds: -5)),
                      ),
                      playButton,
                      IconButton(
                        tooltip: l10n.audioSeekForward5,
                        iconSize: 22,
                        style: iconButtonStyle,
                        icon: const Icon(Icons.forward_5),
                        onPressed: () => ref
                            .read(audioPlayerSessionProvider.notifier)
                            .seekBy(const Duration(seconds: 5)),
                      ),
                      IconButton(
                        tooltip: l10n.miniPlayerOpenScreen,
                        iconSize: 22,
                        style: iconButtonStyle,
                        icon: const Icon(Icons.keyboard_arrow_up),
                        onPressed: () =>
                            unawaited(showAudioPlayerBottomSheet(context)),
                      ),
                      IconButton(
                        tooltip: l10n.miniPlayerClose,
                        iconSize: 20,
                        style: iconButtonStyle,
                        icon: const Icon(Icons.close),
                        onPressed: () => ref
                            .read(audioPlayerSessionProvider.notifier)
                            .close(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CompactPositionLabel extends ConsumerWidget {
  const _CompactPositionLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (posSec, durSec) = ref.watch(
      audioPlayerPositionProvider.select(
        (p) => (p.position.inSeconds, p.duration.inSeconds),
      ),
    );
    return Text(
      '${formatAudioFlagTime(Duration(seconds: posSec))} / ${formatAudioFlagTime(Duration(seconds: durSec))}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.body.copyWith(
        color: AppColors.placeholder,
        fontSize: 11.5,
        height: 1.15,
      ),
    );
  }
}

class _CompactProgressStripWatcher extends ConsumerWidget {
  const _CompactProgressStripWatcher({required this.flags});

  final List<SavedAudioFlag> flags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionState = ref.watch(audioPlayerPositionProvider);
    return RepaintBoundary(
      child: _CompactProgressStrip(
        position: positionState.position,
        duration: positionState.duration,
        flags: flags,
      ),
    );
  }
}

class _DesktopSeekBarWatcher extends ConsumerWidget {
  const _DesktopSeekBarWatcher({required this.flags});

  final List<SavedAudioFlag> flags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final positionState = ref.watch(audioPlayerPositionProvider);
    return RepaintBoundary(
      child: AudioSeekBar(
        position: positionState.position,
        duration: positionState.duration,
        onLightBackground: false,
        compact: true,
        flags: flags,
        onFlagTap: (flag) =>
            ref.read(audioPlayerSessionProvider.notifier).seek(flag.position),
        onSeek: (value) =>
            ref.read(audioPlayerSessionProvider.notifier).seek(value),
      ),
    );
  }
}

class _CompactProgressStrip extends StatelessWidget {
  const _CompactProgressStrip({
    required this.position,
    required this.duration,
    required this.flags,
  });

  final Duration position;
  final Duration duration;
  final List<SavedAudioFlag> flags;

  @override
  Widget build(BuildContext context) {
    final totalMs = duration.inMilliseconds;
    final fraction = totalMs > 0
        ? (position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return SizedBox(
      height: 3,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width * fraction,
                child: const ColoredBox(color: AppColors.gold),
              ),
              if (totalMs > 0)
                for (final flag in flags)
                  Positioned(
                    left: ((flag.positionMs.clamp(0, totalMs) / totalMs) *
                                width -
                            2.5)
                        .clamp(0.0, (width - 5).clamp(0.0, width)),
                    top: -1,
                    width: 5,
                    height: 5,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.goldLight,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
