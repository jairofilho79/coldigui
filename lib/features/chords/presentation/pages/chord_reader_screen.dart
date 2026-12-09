import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/material_id_kind.dart';
import '../../../../core/utils/pdf_id_codec.dart';
import '../../../../core/utils/pdf_path_normalizer.dart';
import '../../../../core/utils/url_sync_params.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app_shell/presentation/widgets/app_shortcuts.dart';
import '../../../autoscroll/domain/entities/autoscroll_adjustment.dart';
import '../../../autoscroll/presentation/providers/autoscroll_telemetry_providers.dart';
import '../../../autoscroll/presentation/widgets/autoscroll_speed_slider_bar.dart';
import '../../../catalog/presentation/providers/catalog_material_lookup_provider.dart';
import '../../../coldigom/data/providers/coldigom_catalog_source_provider.dart';
import '../../../contributions/domain/entities/contribution_kind.dart';
import '../../../contributions/domain/entities/contribution_target.dart';
import '../../../contributions/presentation/utils/open_contribute.dart';
import '../../../pdf_reader/domain/entities/carousel_reader_position.dart';
import '../../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import '../../../pdf_reader/presentation/providers/reader_route_params_provider.dart';
import '../../../pdf_reader/presentation/widgets/go_to_page_dialog.dart';
import '../../../reader_shared/presentation/providers/reader_layout_preferences_provider.dart';
import '../../../reader_shared/presentation/utils/reader_column_paginator.dart';
import '../../../reader_shared/presentation/widgets/reader_bottom_dock.dart';
import '../../../reader_shared/presentation/widgets/reader_layout_scaffold.dart';
import '../../../reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import '../../data/providers/chord_providers.dart';
import '../../domain/entities/chord_reader_font_size.dart';
import '../../domain/entities/chordpro_song.dart';
import '../../domain/usecases/transpose_chord.dart';
import '../providers/chord_autoscroll_provider.dart';
import '../providers/chord_reader_mode_provider.dart';
import '../theme/chord_reader_theme.dart';
import '../utils/transpose_label_memo.dart';
import '../widgets/chord_header.dart';
import '../widgets/chordpro_view.dart';

const Key chordReaderAutoscrollKey = Key('chordReaderAutoscroll');
const Key chordReaderSpeedKey = Key('chordReaderSpeed');
const Key chordReaderFullscreenKey = Key('chordReaderFullscreen');
const Key chordReaderThemeKey = Key('chordReaderTheme');

/// Leitor de cifras ChordPro — rota `/cifra`, filha do [ShellScaffold].
///
/// Usa [ReaderLayoutScaffold] + [ReaderBottomDock] (Proposta A) com faixas
/// estritas de `SafeArea`, tipografia alinhada ao PDF oficial e suporte a
/// 1–4 colunas paginadas (com paridade de navegação do leitor de PDF) ou
/// 1 coluna em scroll infinito.
class ChordReaderScreen extends ConsumerStatefulWidget {
  const ChordReaderScreen({required this.queryParams, super.key});

  final Map<String, String> queryParams;

  @override
  ConsumerState<ChordReaderScreen> createState() => _ChordReaderScreenState();
}

class _ChordReaderScreenState extends ConsumerState<ChordReaderScreen>
    with SingleTickerProviderStateMixin {
  late final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'chordReaderKeys',
  );
  final ScrollController _scrollController = ScrollController();
  final TransposeLabelMemo _transposeMemo = TransposeLabelMemo();
  var _louvorNavigationInProgress = false;

  Ticker? _autoscrollTicker;
  Duration? _autoscrollLastTick;
  Timer? _telemetryTimer;
  var _showSpeedSlider = false;

  int _currentPage = 1;
  int _totalPages = 1;
  bool _currentIsPaginated = false;

  Object? _paginationCacheKey;
  List<PaginatedPage<Widget>>? _cachedPages;

  String get _currentPraiseId {
    final rawPdfId = widget.queryParams[UrlSyncParams.pdfId] ?? '';
    final fromLookup =
        ref.read(catalogMaterialLookupProvider).chord(rawPdfId)?.groupId;
    if (fromLookup != null && fromLookup.isNotEmpty) return fromLookup;
    final fromSource = ref
        .read(coldigomCatalogSourceProvider)
        .findGroupForMaterial(rawPdfId)
        ?.groupId;
    if (fromSource != null && fromSource.isNotEmpty) return fromSource;
    return widget.queryParams[UrlSyncParams.praiseId] ?? '';
  }

  void _applySpeedRecommendation() {
    final praiseId = _currentPraiseId;
    if (praiseId.isEmpty) return;
    final fontSize = ref.read(chordReaderFontSizeProvider);
    final rec = ref
        .read(autoscrollTelemetryDatasourceProvider)
        .getRecommendedSpeed(
          praiseId: praiseId,
          currentFontSize: fontSize,
          materialKind: 'chord',
        );
    if (rec != null) {
      ref.read(chordAutoscrollProvider.notifier).setSpeed(rec);
    }
  }

  void _onSpeedChanged(int speed) {
    ref.read(chordAutoscrollProvider.notifier).setSpeed(speed);
    final praiseId = _currentPraiseId;
    if (praiseId.isEmpty) return;
    final fontSize = ref.read(chordReaderFontSizeProvider);
    _telemetryTimer?.cancel();
    _telemetryTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      ref.read(autoscrollTelemetryDatasourceProvider).recordAdjustment(
            AutoscrollAdjustment(
              praiseId: praiseId,
              materialKind: 'chord',
              speed: speed,
              fontSize: fontSize,
              timestamp: DateTime.now(),
            ),
          );
    });
  }

  @override
  void initState() {
    super.initState();
    clearSnackbarsOnEnter(context);
    _schedulePublishRouteParams();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applySpeedRecommendation();
    });
  }

  @override
  void didUpdateWidget(covariant ChordReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.queryParams, widget.queryParams)) {
      _schedulePublishRouteParams();
    }
    final oldId = oldWidget.queryParams[UrlSyncParams.pdfId];
    final newId = widget.queryParams[UrlSyncParams.pdfId];
    if (oldId != newId) {
      _stopAutoscroll();
      _showSpeedSlider = false;
      _currentPage = 1;
      _totalPages = 1;
      _paginationCacheKey = null;
      _cachedPages = null;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applySpeedRecommendation();
      });
    }
  }

  void _schedulePublishRouteParams() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readerRouteParamsProvider.notifier).update(widget.queryParams);
    });
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    _autoscrollTicker?.dispose();
    _scrollController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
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

  void _goToPage(int page) {
    final maxPage = math.max<int>(1, _totalPages);
    final clamped = page.clamp(1, maxPage);
    if (clamped == _currentPage) return;
    setState(() => _currentPage = clamped);
  }

  Future<void> _openGoToPageDialog() async {
    if (_totalPages <= 1) return;
    final target = await GoToPageDialog.show(
      context,
      pageCount: _totalPages,
      initialPage: _currentPage,
    );
    if (target != null && mounted) {
      _goToPage(target);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardFocusNode.requestFocus();
    });
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final keyboard = HardwareKeyboard.instance;
    final commandModifier = keyboard.isControlPressed || keyboard.isMetaPressed;
    final key = event.logicalKey;

    if (commandModifier) {
      if (key == LogicalKeyboardKey.arrowUp) {
        ref.read(chordReaderFontSizeProvider.notifier).increase();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        ref.read(chordReaderFontSizeProvider.notifier).decrease();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        _navigateLouvor(CarouselReaderDirection.next);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        _navigateLouvor(CarouselReaderDirection.previous);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_isTransposeUpKey(key, event.character)) {
      ref.read(chordReaderTransposeProvider(_r2Key).notifier).up();
      return KeyEventResult.handled;
    }
    if (_isTransposeDownKey(key, event.character)) {
      ref.read(chordReaderTransposeProvider(_r2Key).notifier).down();
      return KeyEventResult.handled;
    }

    if (_currentIsPaginated) {
      final paginatedResult = handleReaderPaginatedKeyEvent(
        event: event,
        currentPage: _currentPage,
        totalPages: _totalPages,
        onNavigateToPage: _goToPage,
        onPreviousLouvor: () =>
            _navigateLouvor(CarouselReaderDirection.previous),
        onNextLouvor: () => _navigateLouvor(CarouselReaderDirection.next),
        onOpenGoToPage: () => unawaited(_openGoToPageDialog()),
      );
      if (paginatedResult == KeyEventResult.handled) {
        return KeyEventResult.handled;
      }
    }

    if (!keyboardFocusIsInsideTextField() && !_currentIsPaginated) {
      if (key == LogicalKeyboardKey.keyS) {
        ref.read(chordAutoscrollProvider.notifier).toggle();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketRight) {
        final speed = ref.read(chordAutoscrollProvider).speed;
        _onSpeedChanged(speed + 1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketLeft) {
        final speed = ref.read(chordAutoscrollProvider).speed;
        _onSpeedChanged(speed - 1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape && _showSpeedSlider) {
        setState(() => _showSpeedSlider = false);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  static bool _isTransposeUpKey(LogicalKeyboardKey key, String? character) {
    return key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd ||
        character == '+' ||
        character == '=';
  }

  static bool _isTransposeDownKey(LogicalKeyboardKey key, String? character) {
    return key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract ||
        character == '-';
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

  void _ensureAutoscrollTicker() {
    _autoscrollTicker ??= createTicker(_onAutoscrollTick);
    if (!_autoscrollTicker!.isActive) {
      _autoscrollLastTick = null;
      _autoscrollTicker!.start();
    }
  }

  void _onAutoscrollTick(Duration elapsed) {
    final lastTick = _autoscrollLastTick;
    _autoscrollLastTick = elapsed;
    if (lastTick == null) return;

    if (!ref.read(chordAutoscrollProvider).running || _currentIsPaginated) {
      _autoscrollTicker?.stop();
      return;
    }
    if (!_scrollController.hasClients) return;

    final dtSeconds =
        (elapsed - lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    if (dtSeconds <= 0) return;

    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) {
      ref.read(chordAutoscrollProvider.notifier).stop();
      return;
    }

    final speed = ref.read(chordAutoscrollProvider).speed;
    final delta = speed * kChordAutoscrollPxPerSecondPerSpeed * dtSeconds;
    final next = (position.pixels + delta).clamp(0.0, position.maxScrollExtent);
    _scrollController.jumpTo(next);

    if (next >= position.maxScrollExtent) {
      ref.read(chordAutoscrollProvider.notifier).stop();
    }
  }

  void _stopAutoscroll() {
    _autoscrollTicker?.stop();
    if (!ref.read(chordAutoscrollProvider).running) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chordAutoscrollProvider.notifier).stop();
    });
  }

  void _openReport() {
    final rawPdfId = widget.queryParams[UrlSyncParams.pdfId] ?? '';
    final r2Key = _r2Key;
    final effectiveMaterialId = rawPdfId.isNotEmpty ? rawPdfId : r2Key;
    final lookupPraiseId = ref
        .read(catalogMaterialLookupProvider)
        .chord(effectiveMaterialId)
        ?.groupId;
    final sourcePraiseId = ref
        .read(coldigomCatalogSourceProvider)
        .findGroupForMaterial(effectiveMaterialId)
        ?.groupId;
    final effectivePraiseId =
        (lookupPraiseId != null && lookupPraiseId.isNotEmpty)
            ? lookupPraiseId
            : ((sourcePraiseId != null && sourcePraiseId.isNotEmpty)
                ? sourcePraiseId
                : _currentPraiseId);
    openContribute(
      context,
      target: ContributionTarget(
        source: ContributionSource.coldigom,
        praiseId: effectivePraiseId,
        materialId: effectiveMaterialId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mode = ref.watch(chordReaderModeProvider);
    final palette = mode.palette;
    final fontSize = ref.watch(chordReaderFontSizeProvider);
    final r2Key = _r2Key;
    final semitones = ref.watch(chordReaderTransposeProvider(r2Key));
    final songAsync = ref.watch(chordSongProvider(r2Key));
    final autoscrollRunning = ref.watch(
      chordAutoscrollProvider.select((s) => s.running),
    );

    final layoutSettings = ref.watch(readerLayoutPreferencesProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final isPaginated = layoutSettings.isPaginatedFor(screenSize);
    _currentIsPaginated = isPaginated;

    if (isPaginated && autoscrollRunning) {
      _stopAutoscroll();
    }

    ref.listen<bool>(
      chordAutoscrollProvider.select((s) => s.running),
      (previous, next) {
        if (next && !_currentIsPaginated) {
          _ensureAutoscrollTicker();
        } else {
          _autoscrollTicker?.stop();
        }
      },
    );

    ref.listen<double>(chordReaderFontSizeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      final praiseId = _currentPraiseId;
      if (praiseId.isEmpty) return;
      final rec = ref
          .read(autoscrollTelemetryDatasourceProvider)
          .getRecommendedSpeed(
            praiseId: praiseId,
            currentFontSize: next,
            materialKind: 'chord',
          );
      if (rec != null) {
        ref.read(chordAutoscrollProvider.notifier).setSpeed(rec);
      }
    });

    final songData = songAsync.asData?.value;
    final originalKey = songData?.key ?? '';
    final activeKeyLabel = originalKey.trim().isNotEmpty
        ? transposeKeyLabel(originalKey, semitones)
        : '';

    final transposeNotifier = ref.read(
      chordReaderTransposeProvider(r2Key).notifier,
    );
    final sizeNotifier = ref.read(chordReaderFontSizeProvider.notifier);
    final autoscrollNotifier = ref.read(chordAutoscrollProvider.notifier);

    var computedTotalPages = 1;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Listener(
        onPointerDown: (_) {
          if (!_keyboardFocusNode.hasFocus) {
            _keyboardFocusNode.requestFocus();
          }
        },
        child: ReaderLayoutScaffold(
          backgroundColor: palette.background,
          dockPalette: mode.dockPalette,
          fontSize: fontSize,
          isDark: mode == ChordReaderMode.dark,
          currentPage: _currentPage.clamp(1, math.max(1, _totalPages)),
          totalPages: _totalPages,
          autoscrollRunning: autoscrollRunning,
          showSpeedSlider: _showSpeedSlider,
          autoscrollSpeed: 0,
          onSpeedChanged: _onSpeedChanged,
          onCloseSpeedSlider: () => setState(() => _showSpeedSlider = false),
          speedSliderBuilder: (context, pal) => Consumer(
            builder: (context, ref, _) {
              final speed = ref.watch(
                chordAutoscrollProvider.select((s) => s.speed),
              );
              return AutoscrollSpeedSliderBar(
                speed: speed,
                onSpeedChanged: _onSpeedChanged,
                onClose: () => setState(() => _showSpeedSlider = false),
                backgroundColor: pal.trayBackground,
                foregroundColor: pal.foreground,
                activeColor: pal.accent,
                inactiveColor: pal.muted.withValues(alpha: 0.35),
                dividerColor: pal.border,
              );
            },
          ),
          onToggleAutoscroll: autoscrollNotifier.toggle,
          onToggleSpeedSlider: () =>
              setState(() => _showSpeedSlider = !_showSpeedSlider),
          onPreviousPage: () => _goToPage(_currentPage - 1),
          onNextPage: () => _goToPage(_currentPage + 1),
          onOpenGoToPage: () => unawaited(_openGoToPageDialog()),
          onJumpToFirstPage: () => _goToPage(1),
          onDecreaseFont: ChordReaderFontSize.canDecrease(fontSize)
              ? sizeNotifier.decrease
              : null,
          onIncreaseFont: ChordReaderFontSize.canIncrease(fontSize)
              ? sizeNotifier.increase
              : null,
          onToggleTheme: () =>
              ref.read(chordReaderModeProvider.notifier).toggle(),
          decreaseFontTooltip: l10n.chordReaderDecreaseFont,
          increaseFontTooltip: l10n.chordReaderIncreaseFont,
          toggleThemeTooltip: l10n.chordReaderToggleTheme,
          autoscrollKey: chordReaderAutoscrollKey,
          speedKey: chordReaderSpeedKey,
          fullscreenKey: chordReaderFullscreenKey,
          themeKey: chordReaderThemeKey,
          autoscrollSpotlightId: 'chords-autoscroll-controls',
          fontSizeSpotlightId: 'chords-font-size-controls',
          fullscreenSpotlightId: 'chords-mode-controls',
          transpose: ReaderTransposeConfig(
            semitones: semitones,
            keyLabel: activeKeyLabel,
            originalKeyLabel: originalKey,
            canTransposeDown: semitones > -ChordReaderTransposeNotifier.limit,
            canTransposeUp: semitones < ChordReaderTransposeNotifier.limit,
            onTransposeDown: transposeNotifier.down,
            onTransposeUp: transposeNotifier.up,
            onReset: transposeNotifier.reset,
            onSelectSemitones: transposeNotifier.setSemitones,
            spotlightId: 'chords-transpose-controls',
          ),
          offlineMaterial: r2Key.isEmpty
              ? null
              : (
                  kind: MaterialKind.chord,
                  id: encodePdfId(r2Key),
                  key: r2Key,
                ),
          onReport: _openReport,
          bodyBuilder: (context, constraints, cols, paginated) {
            return SpotlightGuideTarget(
              id: 'chords-content-view',
              child: songAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (_, _) => _Unavailable(
                  message: l10n.chordReaderUnavailable,
                  palette: palette,
                ),
                data: (song) {
                  if (song == null) {
                    return _Unavailable(
                      message: l10n.chordReaderUnavailable,
                      palette: palette,
                    );
                  }

                  if (!paginated) {
                    return _buildScrollBody(
                      song: song,
                      palette: palette,
                      fontSize: fontSize,
                      semitones: semitones,
                      constraints: constraints,
                    );
                  }

                  final result = _buildPaginatedBody(
                    context: context,
                    song: song,
                    palette: palette,
                    fontSize: fontSize,
                    semitones: semitones,
                    constraints: constraints,
                    columns: cols,
                  );
                  computedTotalPages = result.totalPages;
                  if (computedTotalPages != _totalPages) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      if (_totalPages != computedTotalPages ||
                          _currentPage > computedTotalPages) {
                        setState(() {
                          _totalPages = computedTotalPages;
                          if (_currentPage > _totalPages) {
                            _currentPage = _totalPages;
                          }
                        });
                      }
                    });
                  }
                  return result.child;
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildScrollBody({
    required ChordProSong song,
    required ChordReaderPalette palette,
    required double fontSize,
    required int semitones,
    required BoxConstraints constraints,
  }) {
    final horizontalPad = constraints.maxWidth > 700
        ? math.max(16.0, (constraints.maxWidth - 660.0) / 2)
        : 16.0;

    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        if (notification.direction != ScrollDirection.idle) {
          ref.read(chordAutoscrollProvider.notifier).stop();
        }
        return false;
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              12,
              horizontalPad,
              10,
            ),
            sliver: SliverToBoxAdapter(
              child: ChordHeader(
                song: song,
                semitones: semitones,
                palette: palette,
                compact: true,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              0,
              horizontalPad,
              24,
            ),
            sliver: ChordProView(
              song: song,
              palette: palette,
              fontSize: fontSize,
              semitones: semitones,
              memo: _transposeMemo,
              columns: 1,
            ),
          ),
        ],
      ),
    );
  }

  ({int totalPages, Widget child}) _buildPaginatedBody({
    required BuildContext context,
    required ChordProSong song,
    required ChordReaderPalette palette,
    required double fontSize,
    required int semitones,
    required BoxConstraints constraints,
    required int columns,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final hPad = constraints.maxWidth >= 700 ? 20.0 : 14.0;
    const topPad = 8.0;
    const bottomPad = 6.0;
    final colGap = columns >= 4 ? 14.0 : (columns == 3 ? 18.0 : 22.0);
    final dividerPad = columns > 1 ? colGap * 0.55 : 0.0;

    final usableW = math.max(120.0, constraints.maxWidth - hPad * 2);
    final trackW = (usableW - (columns - 1) * colGap) / columns;
    final colW = math.max(80.0, trackW - dividerPad);

    final usableH = math.max(120.0, constraints.maxHeight - topPad - bottomPad);
    const page1HeaderH = 38.0;
    const pageNHeaderH = 26.0;
    final p1ColH = math.max(80.0, usableH - page1HeaderH);
    final pnColH = math.max(90.0, usableH - pageNHeaderH);

    final cacheKey = (
      song,
      fontSize,
      semitones,
      colW,
      p1ColH,
      pnColH,
      columns,
      textScaler,
      palette,
    );
    final List<PaginatedPage<Widget>> pages;
    if (_paginationCacheKey == cacheKey && _cachedPages != null) {
      pages = _cachedPages!;
    } else {
      final blocks = buildChordPaginatedBlocks(
        song: song,
        palette: palette,
        fontSize: fontSize,
        semitones: semitones,
        columnWidth: colW,
        textScaler: textScaler,
        memo: _transposeMemo,
      );

      pages = paginateBlocksIntoColumns<Widget>(
        blocks: blocks,
        columnCount: columns,
        firstPageColumnHeight: p1ColH,
        otherPageColumnHeight: pnColH,
      );
      _paginationCacheKey = cacheKey;
      _cachedPages = pages;
    }

    final totalPages = pages.length;
    final safePage = _currentPage.clamp(1, totalPages);
    final pageCols = pages[safePage - 1].columns;
    final sepColor = palette.comment.withValues(alpha: 0.18);

    return (
      totalPages: totalPages,
      child: ReaderPaginatedCanvas(
        currentPage: safePage,
        totalPages: totalPages,
        onNavigateToPage: _goToPage,
        onToggleFullscreen: () =>
            ref.read(toggleReaderFullscreenProvider).call(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, bottomPad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChordHeader(
                song: song,
                semitones: semitones,
                palette: palette,
                compact: true,
                pageIndicator: safePage > 1 ? '$safePage/$totalPages' : null,
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0) SizedBox(width: colGap * 0.45),
                      Expanded(
                        child: Container(
                          padding: c > 0
                              ? EdgeInsets.only(left: dividerPad)
                              : EdgeInsets.zero,
                          decoration: c > 0
                              ? BoxDecoration(
                                  border: Border(
                                    left: BorderSide(color: sepColor),
                                  ),
                                )
                              : null,
                          child: UnconstrainedBox(
                            constrainedAxis: Axis.horizontal,
                            alignment: Alignment.topLeft,
                            clipBehavior: Clip.hardEdge,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: pageCols[c],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message, required this.palette});

  final String message;
  final ChordReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(color: palette.lyric),
        ),
      ),
    );
  }
}
