import 'dart:async';

import 'package:crisp_notation/crisp_notation.dart'
    hide Interval, Key, PageMetrics;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Interval;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/pdf_path_normalizer.dart';
import '../../../../core/utils/url_sync_params.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app_shell/presentation/widgets/app_shortcuts.dart';
import '../../../pdf_reader/domain/entities/carousel_reader_position.dart';
import '../../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import '../../../pdf_reader/presentation/providers/reader_route_params_provider.dart';
import '../../data/providers/score_providers.dart';
import '../../domain/entities/score_document.dart';
import '../../domain/entities/score_playback_diagnostic.dart';
import '../providers/score_music_font_provider.dart';
import '../providers/score_reader_controller.dart';
import '../theme/score_reader_theme.dart';
import '../widgets/score_mixer_sheet.dart';
import '../widgets/score_playback_diagnostic_notice.dart';
import '../widgets/score_sheet_view.dart';
import '../widgets/score_transport_bar.dart';

const Key scoreReaderRetryKey = ValueKey('score-reader-retry');

const double _minStaffSpace = 4;
const double _maxStaffSpace = 16;
const double _zoomStep = 1.25;

/// Leitor de partituras digitais (`.mscz`, `.mxl`, `.musicxml`) — rota
/// `/partitura`, filha do [ShellScaffold].
///
/// Adota o layout Estilo C (Palco & Culto Limpo): partitura em área máxima
/// sobre papel litúrgico (marfim, branco ou noturno) com cápsula flutuante
/// ancorada na base.
class ScoreReaderScreen extends ConsumerStatefulWidget {
  const ScoreReaderScreen({required this.queryParams, super.key});

  final Map<String, String> queryParams;

  @override
  ConsumerState<ScoreReaderScreen> createState() => _ScoreReaderScreenState();
}

class _ScoreReaderScreenState extends ConsumerState<ScoreReaderScreen> {
  late final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'scoreReaderKeys',
  );
  var _louvorNavigationInProgress = false;

  @override
  void initState() {
    super.initState();
    clearSnackbarsOnEnter(context);
    _schedulePublishRouteParams();
  }

  @override
  void didUpdateWidget(ScoreReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mapEquals(widget.queryParams, oldWidget.queryParams)) return;
    _schedulePublishRouteParams();
  }

  void _schedulePublishRouteParams() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readerRouteParamsProvider.notifier).update(widget.queryParams);
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  String get _r2Key {
    final id = widget.queryParams[UrlSyncParams.pdfId] ?? '';
    if (id.isEmpty) return '';
    try {
      return PdfPathNormalizer.getPdfRelPath(id);
    } on Object {
      return '';
    }
  }

  Future<void> _navigateLouvor(CarouselReaderDirection direction) async {
    if (_louvorNavigationInProgress) return;
    _louvorNavigationInProgress = true;
    try {
      await navigateReaderCarouselByKeyboard(
        ref: ref,
        context: context,
        currentPdfId: widget.queryParams[UrlSyncParams.pdfId],
        direction: direction,
      );
    } finally {
      _louvorNavigationInProgress = false;
    }
  }

  /// `Ctrl+←/→` troca de louvor; `Espaço` toca/pausa; `F` alterna tela cheia.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (key == LogicalKeyboardKey.arrowRight) {
        unawaited(_navigateLouvor(CarouselReaderDirection.next));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        unawaited(_navigateLouvor(CarouselReaderDirection.previous));
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (keyboardFocusIsInsideTextField()) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.space) {
      final document = ref.read(scoreDocumentProvider(_r2Key)).asData?.value;
      if (document == null) return KeyEventResult.ignored;
      unawaited(
        ref.read(scoreReaderControllerProvider(document).notifier).togglePlay(),
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF) {
      ref.read(toggleReaderFullscreenProvider).call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r2Key = _r2Key;
    final docAsync = ref.watch(scoreDocumentProvider(r2Key));
    final fontAsync = ref.watch(scoreMusicFontProvider);
    final isFullscreen = ref.watch(readerFullscreenProvider);

    Widget message(String text, {VoidCallback? onTap, Key? key}) => Center(
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.textLight),
          ),
        ),
      ),
    );

    final Widget body;
    if (docAsync.hasError || fontAsync.hasError) {
      body = message(
        l10n.scoreReaderUnavailable,
        key: scoreReaderRetryKey,
        onTap: () {
          ref.invalidate(scoreDocumentProvider(r2Key));
          if (fontAsync.hasError) ref.invalidate(scoreMusicFontProvider);
        },
      );
    } else if (docAsync.isLoading || fontAsync.isLoading) {
      body = const Center(
        child: CircularProgressIndicator(color: AppColors.gold),
      );
    } else {
      final document = docAsync.value;
      body = document == null
          ? message(l10n.scoreReaderEmpty)
          : _ScoreReaderBody(key: ValueKey(document), document: document);
    }

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Listener(
        onPointerDown: (_) => _keyboardFocusNode.requestFocus(),
        child: Material(
          color: AppColors.background,
          child: SafeArea(
            top: isFullscreen,
            bottom: false,
            child: body,
          ),
        ),
      ),
    );
  }
}

class _ScoreReaderBody extends ConsumerStatefulWidget {
  const _ScoreReaderBody({required this.document, super.key});

  final ScoreDocument document;

  @override
  ConsumerState<_ScoreReaderBody> createState() => _ScoreReaderBodyState();
}

class _ScoreReaderBodyState extends ConsumerState<_ScoreReaderBody> {
  ScoreViewMode _mode = ScoreViewMode.continuous;
  ScorePaperTone _paperTone = ScorePaperTone.ivory;
  double? _staffSpace;
  var _showTempo = false;
  var _showLoopEditor = false;

  /// Zoom inicial: ~7 px por espaço no celular, mais na tela grande.
  double _defaultStaffSpace(double width) =>
      (width / 90).clamp(6.0, 10.0).toDouble();

  void _zoom(double factor, double current) {
    setState(() {
      _staffSpace = (current * factor)
          .clamp(_minStaffSpace, _maxStaffSpace)
          .toDouble();
    });
  }

  String _keyLabel(MultiPartScore displayed) {
    const byFifths = {
      -7: 'Cb / Abm',
      -6: 'Gb / Ebm',
      -5: 'Db / Bbm',
      -4: 'Ab / Fm',
      -3: 'Eb / Cm',
      -2: 'Bb / Gm',
      -1: 'F / Dm',
      0: 'C / Am',
      1: 'G / Em',
      2: 'D / Bm',
      3: 'A / F#m',
      4: 'E / C#m',
      5: 'B / G#m',
      6: 'F# / D#m',
      7: 'C# / A#m',
    };
    final fifths = displayed.parts.first.keySignature.fifths;
    return byFifths[fifths] ?? 'C / Am';
  }

  Future<void> _showDiagnosticsSheet(
    BuildContext context,
    ScoreDocument document,
    List<ScorePlaybackDiagnostic> diagnostics,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: ScorePlaybackDiagnosticNotice(
            document: document,
            diagnostics: diagnostics,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final document = widget.document;
    final provider = scoreReaderControllerProvider(document);
    final controller = ref.read(provider.notifier);
    final isFullscreen = ref.watch(readerFullscreenProvider);
    final view = ref.watch(
      provider.select(
        (s) => (
          displayed: s.displayed,
          activeIds: s.activeIds,
          activeMeasure: s.activeMeasure,
          playing: s.playing,
          bpm: s.bpm,
          loopStart: s.loopStart,
          loopEnd: s.loopEnd,
          selectedStaves: s.selectedStaffIndices,
          maximumStaves: s.maximumPlayableStaffCount,
          capacityExceeded: s.exceedsPlaybackCapacity,
          diagnostics: s.diagnostics,
        ),
      ),
    );
    final loop = view.loopStart == null
        ? null
        : (first: view.loopStart!, last: view.loopEnd ?? view.loopStart!);
    final blockingDiagnostics = view.diagnostics
        .where((item) => item.blocksPlayback)
        .toList();
    final nonBlockingDiagnostics = view.diagnostics
        .where((item) => !item.blocksPlayback)
        .toList();
    final timeSig = view.displayed.parts.first.timeSignature;
    final displayTitle = document.title ?? l10n.scoreReaderTitle;

    return LayoutBuilder(
      builder: (context, constraints) {
        final staffSpace =
            _staffSpace ?? _defaultStaffSpace(constraints.maxWidth);
        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (document.staves.length > 14)
                  _ScoreCapacityNotice(
                    selected: view.selectedStaves.length,
                    total: document.staves.length,
                    maximum: view.maximumStaves,
                    exceeded: view.capacityExceeded,
                    onChooseStaves: () =>
                        showScoreMixerSheet(context, document),
                  ),
                if (blockingDiagnostics.isNotEmpty)
                  ScorePlaybackDiagnosticNotice(
                    document: document,
                    diagnostics: blockingDiagnostics,
                  ),
                Expanded(
                  child: ScoreSheetView(
                    score: view.displayed,
                    staffSpace: staffSpace,
                    onStaffSpaceChanged: (value) => setState(() {
                      _staffSpace = value
                          .clamp(_minStaffSpace, _maxStaffSpace)
                          .toDouble();
                    }),
                    mode: _mode,
                    paperTone: _paperTone,
                    title: displayTitle,
                    composer: document.composer,
                    keyLabel: _keyLabel(view.displayed),
                    bpm: view.bpm.round(),
                    timeSignatureLabel: timeSig == null
                        ? null
                        : '${timeSig.beats}/${timeSig.beatUnit}',
                    contentPadding: EdgeInsets.only(
                      bottom: isFullscreen ? 24 : 138,
                    ),
                    highlightedIds: view.activeIds,
                    activeMeasure: view.activeMeasure,
                    follow: view.playing,
                    loopMeasures: loop,
                    onElementTap: controller.onElementTap,
                    onMeasureLongPress: (measure) async {
                      await controller.seekToMeasure(measure);
                      controller.cycleLoop();
                    },
                  ),
                ),
              ],
            ),
            if (!isFullscreen)
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_showTempo)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ScoreTempoBar(document: document),
                            ),
                          if (_showLoopEditor)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _ScoreLoopPopover(
                                document: document,
                                onClose: () =>
                                    setState(() => _showLoopEditor = false),
                              ),
                            ),
                          ScoreTransportBar(
                            document: document,
                            mode: _mode,
                            onModeChanged: (mode) =>
                                setState(() => _mode = mode),
                            onZoomIn: staffSpace < _maxStaffSpace
                                ? () => _zoom(_zoomStep, staffSpace)
                                : null,
                            onZoomOut: staffSpace > _minStaffSpace
                                ? () => _zoom(1 / _zoomStep, staffSpace)
                                : null,
                            showTempo: _showTempo,
                            onToggleTempo: () => setState(() {
                              _showTempo = !_showTempo;
                              if (_showTempo) _showLoopEditor = false;
                            }),
                            paperTone: _paperTone,
                            onCyclePaperTone: () => setState(
                              () => _paperTone = _paperTone.next,
                            ),
                            isFullscreen: isFullscreen,
                            onToggleFullscreen: () =>
                                ref.read(toggleReaderFullscreenProvider).call(),
                            showLoopEditor: _showLoopEditor,
                            onToggleLoopEditor: () => setState(() {
                              _showLoopEditor = !_showLoopEditor;
                              if (_showLoopEditor) _showTempo = false;
                            }),
                            diagnosticCount: nonBlockingDiagnostics.length,
                            onOpenDiagnostics: nonBlockingDiagnostics.isEmpty
                                ? null
                                : () => _showDiagnosticsSheet(
                                    context,
                                    document,
                                    nonBlockingDiagnostics,
                                  ),
                            showProgress: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (isFullscreen)
              Positioned(
                right: 16,
                bottom: 16,
                child: SafeArea(
                  top: false,
                  child: Opacity(
                    opacity: 0.30,
                    child: FloatingActionButton(
                      tooltip: l10n.readerExitFullscreenTooltip,
                      elevation: 0,
                      highlightElevation: 0,
                      backgroundColor: AppColors.audioSurface,
                      foregroundColor: AppColors.goldLight,
                      onPressed: () =>
                          ref.read(toggleReaderFullscreenProvider).call(),
                      child: const Icon(Icons.fullscreen_exit),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ScoreLoopPopover extends ConsumerWidget {
  const _ScoreLoopPopover({
    required this.document,
    required this.onClose,
  });

  final ScoreDocument document;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final provider = scoreReaderControllerProvider(document);
    final controller = ref.read(provider.notifier);
    final s = ref.watch(
      provider.select(
        (s) => (
          loopStart: s.loopStart,
          loopEnd: s.loopEnd,
          activeMeasure: s.activeMeasure ?? 0,
        ),
      ),
    );
    final total = document.measureCount;
    final start = s.loopStart ?? s.activeMeasure;
    final end = s.loopEnd ?? start;

    void setBounds(int nextStart, int nextEnd) {
      final a = nextStart.clamp(0, total - 1);
      final b = nextEnd.clamp(a, total - 1);
      controller.setLoop(a, b);
    }

    return Material(
      color: AppColors.audioSurface,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.gold.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.repeat, size: 18, color: AppColors.goldLight),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isPt ? 'Repetição (Loop A–B)' : 'Repeat Loop (A–B)',
                    style: const TextStyle(
                      color: AppColors.textLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: s.loopStart == null
                      ? null
                      : () => controller.setLoop(null, null),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.goldLight,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(isPt ? 'Limpar' : 'Clear'),
                ),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 18),
                  color: AppColors.textLight,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                _LoopMeasureStepper(
                  label: 'A',
                  measure: s.loopStart == null ? null : start + 1,
                  onDecrease: start > 0 ? () => setBounds(start - 1, end) : null,
                  onIncrease: start + 1 < total
                      ? () => setBounds(start + 1, end < start + 1 ? start + 1 : end)
                      : null,
                ),
                _LoopMeasureStepper(
                  label: 'B',
                  measure: s.loopEnd == null ? null : end + 1,
                  onDecrease: end > start ? () => setBounds(start, end - 1) : null,
                  onIncrease: end + 1 < total
                      ? () => setBounds(start, end + 1)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoopMeasureStepper extends StatelessWidget {
  const _LoopMeasureStepper({
    required this.label,
    required this.measure,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final int? measure;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.sidebarSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: ValueKey('score-loop-$label-dec'),
            onPressed: onDecrease,
            color: AppColors.textLight,
            disabledColor: AppColors.textLight.withValues(alpha: 0.3),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              measure == null ? '$label: —' : '$label: C.$measure',
              style: const TextStyle(
                color: AppColors.goldLight,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            key: ValueKey('score-loop-$label-inc'),
            onPressed: onIncrease,
            color: AppColors.textLight,
            disabledColor: AppColors.textLight.withValues(alpha: 0.3),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

class _ScoreCapacityNotice extends StatelessWidget {
  const _ScoreCapacityNotice({
    required this.selected,
    required this.total,
    required this.maximum,
    required this.exceeded,
    required this.onChooseStaves,
  });

  final int selected;
  final int total;
  final int maximum;
  final bool exceeded;
  final VoidCallback onChooseStaves;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = [
      l10n.scoreReaderStaffCapacityWarning,
      l10n.scoreReaderStaffCapacityLimit(maximum),
      l10n.scoreReaderSelectedStaffCount(selected, total),
    ].join(' ');
    return Semantics(
      key: const ValueKey('score-reader-capacity-notice'),
      container: true,
      liveRegion: true,
      label: message,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: exceeded ? const Color(0xFF5A1D1D) : AppColors.audioSurface,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            SizedBox(
              width: 280,
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textLight),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onChooseStaves,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.goldLight,
                side: const BorderSide(color: AppColors.gold),
              ),
              icon: const Icon(Icons.tune),
              label: Text(l10n.scoreReaderChooseStaves),
            ),
          ],
        ),
      ),
    );
  }
}
