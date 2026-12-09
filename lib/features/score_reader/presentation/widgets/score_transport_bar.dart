import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/score_document.dart';
import '../providers/score_reader_controller.dart';
import '../theme/score_reader_theme.dart';
import 'score_mixer_sheet.dart';
import 'score_sheet_view.dart';

const Key scoreReaderPlayKey = ValueKey('score-reader-play');
const Key scoreReaderStopKey = ValueKey('score-reader-stop');
const Key scoreReaderTransposeUpKey = ValueKey('score-reader-transpose-up');
const Key scoreReaderTransposeDownKey = ValueKey('score-reader-transpose-down');
const Key scoreReaderTempoKey = ValueKey('score-reader-tempo');
const Key scoreReaderLoopKey = ValueKey('score-reader-loop');
const Key scoreReaderMixerKey = ValueKey('score-reader-mixer');
const Key scoreReaderSoundKey = ValueKey('score-reader-sound');
const Key scoreReaderModeKey = ValueKey('score-reader-mode');
const Key scoreReaderPaperToneKey = ValueKey('score-reader-paper-tone');
const Key scoreReaderFullscreenKey = ValueKey('score-reader-fullscreen');

ButtonStyle _buttonStyle(Color color) => IconButton.styleFrom(
  foregroundColor: color,
  disabledForegroundColor: color.withValues(alpha: 0.35),
  visualDensity: VisualDensity.compact,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  minimumSize: const Size(40, 40),
);

/// Cápsula de transporte estilo C (Palco & Culto Limpo):
/// execução, tom, andamento, loop A-B, mixer, zoom, papel e tela cheia.
class ScoreTransportBar extends ConsumerWidget {
  const ScoreTransportBar({
    required this.document,
    required this.mode,
    required this.onModeChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.showTempo,
    required this.onToggleTempo,
    this.paperTone,
    this.onCyclePaperTone,
    this.isFullscreen = false,
    this.onToggleFullscreen,
    this.showLoopEditor = false,
    this.onToggleLoopEditor,
    this.diagnosticCount = 0,
    this.onOpenDiagnostics,
    this.showProgress = false,
    super.key,
  });

  final ScoreDocument document;
  final ScoreViewMode mode;
  final ValueChanged<ScoreViewMode> onModeChanged;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final bool showTempo;
  final VoidCallback onToggleTempo;
  final ScorePaperTone? paperTone;
  final VoidCallback? onCyclePaperTone;
  final bool isFullscreen;
  final VoidCallback? onToggleFullscreen;
  final bool showLoopEditor;
  final VoidCallback? onToggleLoopEditor;
  final int diagnosticCount;
  final VoidCallback? onOpenDiagnostics;
  final bool showProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final provider = scoreReaderControllerProvider(document);
    final controller = ref.read(provider.notifier);
    final s = ref.watch(
      provider.select(
        (s) => (
          playing: s.playing,
          audio: s.audio,
          transpose: s.transpose,
          bpm: s.bpm.round(),
          loopStart: s.loopStart,
          loopEnd: s.loopEnd,
        ),
      ),
    );

    const fg = AppColors.textLight;
    final mutedFg = AppColors.textLight.withValues(alpha: 0.72);
    final style = _buttonStyle(fg);
    final audioReady = s.audio == ScoreAudioStatus.ready;
    final transposeLabel = s.transpose > 0
        ? '+${s.transpose}'
        : '${s.transpose}';

    final String loopTooltip;
    if (s.loopStart == null) {
      loopTooltip = '${l10n.scoreReaderLoopStart}\n${l10n.scoreReaderLoopHint}';
    } else if (s.loopEnd == null) {
      loopTooltip = l10n.scoreReaderLoopEnd;
    } else {
      loopTooltip =
          '${l10n.scoreReaderLoopRange(s.loopStart! + 1, s.loopEnd! + 1)}\n'
          '${l10n.scoreReaderLoopClear}';
    }

    Widget divider() => Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: AppColors.gold.withValues(alpha: 0.28),
    );

    final row = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: scoreReaderPlayKey,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.audioSurface,
              disabledBackgroundColor: AppColors.gold.withValues(alpha: 0.35),
              disabledForegroundColor: AppColors.audioSurface.withValues(
                alpha: 0.5,
              ),
              fixedSize: const Size(38, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            tooltip: s.playing ? l10n.scoreReaderPause : l10n.scoreReaderPlay,
            onPressed: audioReady ? controller.togglePlay : null,
            icon: Icon(s.playing ? Icons.pause : Icons.play_arrow, size: 22),
          ),
          const SizedBox(width: 2),
          IconButton(
            key: scoreReaderStopKey,
            style: style,
            tooltip: l10n.scoreReaderStop,
            onPressed: audioReady ? controller.stop : null,
            icon: const Icon(Icons.skip_previous),
          ),
          divider(),
          IconButton(
            key: scoreReaderTransposeDownKey,
            style: style,
            tooltip: l10n.scoreReaderTransposeDown,
            onPressed: s.transpose > -kScoreMaxTranspose
                ? () => controller.setTranspose(s.transpose - 1)
                : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Tooltip(
            message: l10n.scoreReaderTransposeReset,
            child: InkWell(
              onTap: s.transpose == 0 ? null : () => controller.setTranspose(0),
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 34,
                height: 38,
                child: Center(
                  child: Text(
                    transposeLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: s.transpose == 0 ? fg : AppColors.goldLight,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: scoreReaderTransposeUpKey,
            style: style,
            tooltip: l10n.scoreReaderTransposeUp,
            onPressed: s.transpose < kScoreMaxTranspose
                ? () => controller.setTranspose(s.transpose + 1)
                : null,
            icon: const Icon(Icons.add, size: 18),
          ),
          divider(),
          TextButton.icon(
            key: scoreReaderTempoKey,
            onPressed: onToggleTempo,
            style: TextButton.styleFrom(
              foregroundColor: showTempo ? AppColors.goldLight : fg,
              minimumSize: const Size(44, 40),
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.speed, size: 18),
            label: Text(
              l10n.scoreReaderBpm(s.bpm),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            key: scoreReaderLoopKey,
            style: style,
            tooltip: loopTooltip,
            isSelected: s.loopStart != null,
            color: s.loopStart != null ? AppColors.goldLight : fg,
            onPressed: controller.cycleLoop,
            icon: Text(
              s.loopStart == null
                  ? 'A-B'
                  : s.loopEnd == null
                  ? 'A…'
                  : '${s.loopStart! + 1}-${s.loopEnd! + 1}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: s.loopStart != null ? AppColors.goldLight : fg,
              ),
            ),
          ),
          if (onToggleLoopEditor != null)
            IconButton(
              style: style,
              tooltip: isPt ? 'Ajustar loop A-B' : 'Edit A-B loop',
              isSelected: showLoopEditor,
              color: showLoopEditor ? AppColors.goldLight : mutedFg,
              onPressed: onToggleLoopEditor,
              icon: const Icon(Icons.tune_rounded, size: 17),
            ),
          IconButton(
            key: scoreReaderMixerKey,
            style: style,
            tooltip: l10n.scoreReaderMixer,
            onPressed: () => showScoreMixerSheet(context, document),
            icon: const Icon(Icons.tune),
          ),
          divider(),
          IconButton(
            style: style,
            tooltip: l10n.scoreReaderZoomOut,
            onPressed: onZoomOut,
            icon: const Icon(Icons.zoom_out),
          ),
          IconButton(
            style: style,
            tooltip: l10n.scoreReaderZoomIn,
            onPressed: onZoomIn,
            icon: const Icon(Icons.zoom_in),
          ),
          IconButton(
            key: scoreReaderModeKey,
            style: style,
            tooltip: mode == ScoreViewMode.continuous
                ? l10n.scoreReaderModePages
                : l10n.scoreReaderModeContinuous,
            onPressed: () => onModeChanged(
              mode == ScoreViewMode.continuous
                  ? ScoreViewMode.pages
                  : ScoreViewMode.continuous,
            ),
            icon: Icon(
              mode == ScoreViewMode.continuous
                  ? Icons.auto_stories_outlined
                  : Icons.view_day_outlined,
            ),
          ),
          if (paperTone != null && onCyclePaperTone != null)
            IconButton(
              key: scoreReaderPaperToneKey,
              style: style,
              tooltip:
                  '${isPt ? "Papel" : "Paper"}: ${paperTone!.label(isPortuguese: isPt)}',
              onPressed: onCyclePaperTone,
              icon: Icon(
                paperTone == ScorePaperTone.night
                    ? Icons.dark_mode_outlined
                    : paperTone == ScorePaperTone.white
                    ? Icons.description_outlined
                    : Icons.wb_sunny_outlined,
                color: paperTone == ScorePaperTone.night
                    ? AppColors.goldLight
                    : fg,
              ),
            ),
          if (onToggleFullscreen != null)
            IconButton(
              key: scoreReaderFullscreenKey,
              style: style,
              tooltip: isFullscreen
                  ? l10n.readerExitFullscreenTooltip
                  : l10n.readerFullscreenTooltip,
              onPressed: onToggleFullscreen,
              icon: Icon(
                isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
              ),
            ),
          divider(),
          _SoundFontButton(document: document, style: style),
          if (diagnosticCount > 0 && onOpenDiagnostics != null)
            IconButton(
              style: style,
              tooltip: l10n.scoreReaderDiagnosticsTitle,
              onPressed: onOpenDiagnostics,
              icon: Badge.count(
                count: diagnosticCount,
                backgroundColor: AppColors.gold,
                textColor: AppColors.audioSurface,
                child: Icon(Icons.info_outline, color: mutedFg),
              ),
            ),
        ],
      ),
    );

    if (!showProgress) {
      return Material(
        color: AppColors.audioSurface,
        child: row,
      );
    }

    return Material(
      color: AppColors.audioSurface,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.gold.withValues(alpha: 0.42)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScoreProgressBar(
            document: document,
            measureCount: document.measureCount,
          ),
          Divider(
            height: 1,
            color: AppColors.gold.withValues(alpha: 0.2),
          ),
          row,
        ],
      ),
    );
  }
}

/// Estado dos timbres: som mínimo → baixando → banco General MIDI completo.
class _SoundFontButton extends ConsumerWidget {
  const _SoundFontButton({required this.document, required this.style});

  final ScoreDocument document;
  final ButtonStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final provider = scoreReaderControllerProvider(document);
    final s = ref.watch(
      provider.select(
        (s) =>
            (audio: s.audio, sound: s.soundFont, progress: s.soundFontProgress),
      ),
    );
    final controller = ref.read(provider.notifier);

    if (s.audio == ScoreAudioStatus.failed) {
      return IconButton(
        key: scoreReaderSoundKey,
        style: style,
        tooltip: l10n.scoreReaderAudioUnavailable,
        onPressed: null,
        icon: const Icon(Icons.volume_off_outlined),
      );
    }
    switch (s.sound) {
      case ScoreSoundFontStatus.downloading:
        final progress = s.progress;
        return Tooltip(
          key: scoreReaderSoundKey,
          message: progress == null
              ? l10n.scoreReaderSoundDownloading
              : l10n.scoreReaderSoundDownloadingPercent(
                  (progress * 100).round(),
                ),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.gold,
                  value: progress,
                ),
              ),
            ),
          ),
        );
      case ScoreSoundFontStatus.full:
        return IconButton(
          key: scoreReaderSoundKey,
          style: style,
          tooltip: l10n.scoreReaderSoundFull,
          onPressed: null,
          icon: const Icon(Icons.piano, color: AppColors.goldLight),
        );
      case ScoreSoundFontStatus.failed:
        return IconButton(
          key: scoreReaderSoundKey,
          style: style,
          tooltip: l10n.scoreReaderSoundFailed,
          onPressed: s.audio == ScoreAudioStatus.ready
              ? controller.downloadFullSoundFont
              : null,
          icon: const Icon(Icons.sync_problem, color: AppColors.offlineMissing),
        );
      case ScoreSoundFontStatus.minimal:
        return IconButton(
          key: scoreReaderSoundKey,
          style: style,
          tooltip: l10n.scoreReaderSoundMinimal,
          onPressed: s.audio == ScoreAudioStatus.ready
              ? controller.downloadFullSoundFont
              : null,
          icon: const Icon(Icons.download_for_offline_outlined),
        );
    }
  }
}

/// Andamento em bpm (semínima), de ¼ ao dobro do original.
class ScoreTempoBar extends ConsumerWidget {
  const ScoreTempoBar({required this.document, super.key});

  final ScoreDocument document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final provider = scoreReaderControllerProvider(document);
    final speed = ref.watch(provider.select((s) => s.speed));
    final controller = ref.read(provider.notifier);
    final base = document.quarterBpm;
    final bpmText = l10n.scoreReaderBpm((base * speed).round());

    return Material(
      color: AppColors.audioSurface,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.gold.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.speed, size: 18, color: AppColors.goldLight),
                const SizedBox(width: 6),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.gold,
                      inactiveTrackColor: AppColors.gold.withValues(alpha: 0.25),
                      thumbColor: AppColors.goldLight,
                      overlayColor: AppColors.gold.withValues(alpha: 0.16),
                    ),
                    child: Slider(
                      min: kScoreMinSpeed,
                      max: kScoreMaxSpeed,
                      value: speed,
                      label: bpmText,
                      divisions:
                          ((kScoreMaxSpeed - kScoreMinSpeed) / 0.05).round(),
                      onChanged: controller.setSpeed,
                    ),
                  ),
                ),
                SizedBox(
                  width: 68,
                  child: Text(
                    bpmText,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.textLight,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.scoreReaderTempoReset,
                  color: AppColors.goldLight,
                  disabledColor: AppColors.textLight.withValues(alpha: 0.3),
                  onPressed: speed == 1 ? null : () => controller.setSpeed(1),
                  icon: const Icon(Icons.restart_alt, size: 20),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final preset in [0.5, 0.75, 1.0, 1.25])
                  ChoiceChip(
                    label: Text(
                      '${preset == 1.0 ? '1' : preset}×',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: (speed - preset).abs() < 0.02
                            ? AppColors.audioSurface
                            : AppColors.textLight,
                      ),
                    ),
                    selected: (speed - preset).abs() < 0.02,
                    selectedColor: AppColors.gold,
                    backgroundColor: AppColors.sidebarSurface,
                    side: BorderSide(
                      color: AppColors.gold.withValues(alpha: 0.35),
                    ),
                    onSelected: (_) => controller.setSpeed(preset),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra de progresso compacta com busca, integrada à cápsula ou avulsa.
class ScoreProgressBar extends ConsumerStatefulWidget {
  const ScoreProgressBar({
    required this.document,
    this.measureIndex,
    this.measureCount,
    super.key,
  });

  final ScoreDocument document;
  final int? measureIndex;
  final int? measureCount;

  @override
  ConsumerState<ScoreProgressBar> createState() => _ScoreProgressBarState();
}

class _ScoreProgressBarState extends ConsumerState<ScoreProgressBar> {
  double? _dragging;

  static String _format(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final provider = scoreReaderControllerProvider(widget.document);
    final s = ref.watch(
      provider.select(
        (s) => (
          position: s.position,
          duration: s.duration,
          activeMeasure: widget.measureIndex ?? s.activeMeasure,
        ),
      ),
    );
    final total = s.duration.inMilliseconds;
    if (total <= 0) return const SizedBox.shrink();
    final value =
        _dragging ?? (s.position.inMilliseconds / total).clamp(0.0, 1.0);
    const textStyle = TextStyle(
      color: AppColors.textLight,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    final measureText = widget.measureCount != null
        ? 'C.${(s.activeMeasure ?? 0) + 1}/${widget.measureCount}'
        : null;

    return Material(
      color: AppColors.audioSurface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
        child: Row(
          children: [
            Text(_format(s.position), style: textStyle),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                  activeTrackColor: AppColors.gold,
                  inactiveTrackColor: AppColors.gold.withValues(alpha: 0.25),
                  thumbColor: AppColors.goldLight,
                ),
                child: Slider(
                  value: value,
                  onChanged: (v) => setState(() => _dragging = v),
                  onChangeEnd: (v) {
                    setState(() => _dragging = null);
                    ref
                        .read(provider.notifier)
                        .seek(Duration(milliseconds: (v * total).round()));
                  },
                ),
              ),
            ),
            Text(_format(s.duration), style: textStyle),
            if (measureText != null) ...[
              const SizedBox(width: 8),
              Text(
                measureText,
                style: textStyle.copyWith(color: AppColors.goldLight),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
