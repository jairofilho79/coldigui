import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/network/connectivity_stream_provider.dart';
import '../../../../core/providers/device_connectivity_provider.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/material_id_kind.dart';
import '../../../../core/utils/url_sync_params.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../app_shell/presentation/widgets/app_shortcuts.dart';
import '../../../autoscroll/domain/entities/autoscroll_adjustment.dart';
import '../../../autoscroll/presentation/providers/autoscroll_telemetry_providers.dart';
import '../../../autoscroll/presentation/widgets/autoscroll_speed_slider_bar.dart';
import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../../contributions/domain/entities/contribution_kind.dart';
import '../../../contributions/domain/entities/contribution_target.dart';
import '../../../contributions/presentation/utils/open_contribute.dart';
import '../../../offline/data/providers/reader_offline_exclusions_provider.dart';
import '../../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import '../../../pdf_reader/presentation/providers/reader_route_params_provider.dart';
import '../../../pdf_reader/presentation/widgets/go_to_page_dialog.dart';
import '../../../reader_shared/presentation/providers/reader_layout_preferences_provider.dart';
import '../../../reader_shared/presentation/utils/reader_column_paginator.dart';
import '../../../reader_shared/presentation/utils/reader_text_measure.dart';
import '../../../reader_shared/presentation/widgets/reader_layout_scaffold.dart';
import '../../../reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import '../../domain/entities/lyrics_reader_font_size.dart';
import '../providers/lyrics_autoscroll_provider.dart';
import '../providers/lyrics_reader_font_size_provider.dart';
import '../providers/lyrics_reader_mode_provider.dart';
import '../theme/lyrics_reader_theme.dart';

const Key lyricsReaderAutoscrollKey = Key('lyricsReaderAutoscroll');
const Key lyricsReaderSpeedKey = Key('lyricsReaderSpeed');
const Key lyricsReaderFullscreenKey = Key('lyricsReaderFullscreen');
const Key lyricsReaderThemeKey = Key('lyricsReaderTheme');

final _lyricsReaderConnectedProvider = FutureProvider.autoDispose<bool>((ref) {
  return ref.watch(connectivityStreamProvider).value ??
      ref.watch(deviceConnectivityProvider).hasConnection();
});

final _lyricsSectionRe = RegExp(
  r'^(coro(\s+\d+x)?|refr[aã]o(\s+\d+x)?|final|instrumentos|introdu[çc][aã]o|ponte)$',
  caseSensitive: false,
);

/// Leitor de letra Coldigom (`/letra?praiseId=`) — O6.
///
/// Adota [ReaderLayoutScaffold] + [ReaderBottomDock] (Proposta A), modo escuro
/// local, Iluminação Bíblica expansível e suporte a 1–4 colunas paginadas ou
/// 1 coluna em scroll infinito.
class LyricsReaderScreen extends ConsumerStatefulWidget {
  const LyricsReaderScreen({required this.queryParams, super.key});

  final Map<String, String> queryParams;

  @override
  ConsumerState<LyricsReaderScreen> createState() => _LyricsReaderScreenState();
}

class _LyricsReaderScreenState extends ConsumerState<LyricsReaderScreen>
    with SingleTickerProviderStateMixin {
  late final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'lyricsReaderKeys',
  );
  final ScrollController _scrollController = ScrollController();

  Ticker? _autoscrollTicker;
  Duration? _autoscrollLastTick;
  Timer? _telemetryTimer;
  var _showSpeedSlider = false;
  var _biblicalExpanded = false;

  int _currentPage = 1;
  int _totalPages = 1;
  bool _currentIsPaginated = false;

  Object? _paginationCacheKey;
  List<PaginatedPage<Widget>>? _cachedPages;

  String get _praiseId => widget.queryParams[UrlSyncParams.praiseId] ?? '';

  void _schedulePublishRouteParams() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(readerRouteParamsProvider.notifier).update(widget.queryParams);
    });
  }

  void _applySpeedRecommendation() {
    final praiseId = _praiseId;
    if (praiseId.isEmpty) return;
    final fontSize = ref.read(lyricsReaderFontSizeProvider);
    final rec = ref
        .read(autoscrollTelemetryDatasourceProvider)
        .getRecommendedSpeed(
          praiseId: praiseId,
          currentFontSize: fontSize,
          materialKind: 'lyrics',
        );
    if (rec != null) {
      ref.read(lyricsAutoscrollProvider.notifier).setSpeed(rec);
    }
  }

  void _onSpeedChanged(int speed) {
    ref.read(lyricsAutoscrollProvider.notifier).setSpeed(speed);
    final praiseId = _praiseId;
    if (praiseId.isEmpty) return;
    final fontSize = ref.read(lyricsReaderFontSizeProvider);
    _telemetryTimer?.cancel();
    _telemetryTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      ref.read(autoscrollTelemetryDatasourceProvider).recordAdjustment(
            AutoscrollAdjustment(
              praiseId: praiseId,
              materialKind: 'lyrics',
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
  void didUpdateWidget(covariant LyricsReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.queryParams, widget.queryParams)) {
      _schedulePublishRouteParams();
    }
    final oldId = oldWidget.queryParams[UrlSyncParams.praiseId];
    final newId = widget.queryParams[UrlSyncParams.praiseId];
    if (oldId != newId) {
      _stopAutoscroll();
      _showSpeedSlider = false;
      _biblicalExpanded = false;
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

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    _autoscrollTicker?.dispose();
    _scrollController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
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

    if (!ref.read(lyricsAutoscrollProvider).running || _currentIsPaginated) {
      _autoscrollTicker?.stop();
      return;
    }
    if (!_scrollController.hasClients) return;

    final dtSeconds =
        (elapsed - lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    if (dtSeconds <= 0) return;

    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) {
      ref.read(lyricsAutoscrollProvider.notifier).stop();
      return;
    }

    final speed = ref.read(lyricsAutoscrollProvider).speed;
    final delta = speed * kLyricsAutoscrollPxPerSecondPerSpeed * dtSeconds;
    final next = (position.pixels + delta).clamp(0.0, position.maxScrollExtent);
    _scrollController.jumpTo(next);

    if (next >= position.maxScrollExtent) {
      ref.read(lyricsAutoscrollProvider.notifier).stop();
    }
  }

  void _stopAutoscroll() {
    _autoscrollTicker?.stop();
    if (!ref.read(lyricsAutoscrollProvider).running) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(lyricsAutoscrollProvider.notifier).stop();
    });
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
        ref.read(lyricsReaderFontSizeProvider.notifier).increase();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        ref.read(lyricsReaderFontSizeProvider.notifier).decrease();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_currentIsPaginated) {
      final paginatedResult = handleReaderPaginatedKeyEvent(
        event: event,
        currentPage: _currentPage,
        totalPages: _totalPages,
        onNavigateToPage: _goToPage,
        onPreviousLouvor: () {},
        onNextLouvor: () {},
        onOpenGoToPage: () => unawaited(_openGoToPageDialog()),
      );
      if (paginatedResult == KeyEventResult.handled) {
        return KeyEventResult.handled;
      }
    }

    if (!keyboardFocusIsInsideTextField() && !_currentIsPaginated) {
      if (key == LogicalKeyboardKey.keyS) {
        ref.read(lyricsAutoscrollProvider.notifier).toggle();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketRight) {
        final speed = ref.read(lyricsAutoscrollProvider).speed;
        _onSpeedChanged(speed + 1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketLeft) {
        final speed = ref.read(lyricsAutoscrollProvider).speed;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mode = ref.watch(lyricsReaderModeProvider);
    final palette = mode.palette;
    final fontSize = ref.watch(lyricsReaderFontSizeProvider);
    final autoscrollRunning = ref.watch(
      lyricsAutoscrollProvider.select((s) => s.running),
    );
    final row = ref.watch(coldigomCatalogRowProvider(_praiseId));
    final title = widget.queryParams[UrlSyncParams.titulo] ?? row?.name ?? '';
    final text = row?.lyrics.trim() ?? '';
    final biblicalSummary = row?.biblicalSummary?.trim() ?? '';
    final excluded =
        text.isNotEmpty &&
        ref.watch(
          readerOfflineExclusionsProvider.select(
            (keys) => keys.contains(
              readerOfflineExclusion(MaterialKind.lyrics, _praiseId),
            ),
          ),
        );
    final hiddenOffline =
        excluded && ref.watch(_lyricsReaderConnectedProvider).value != true;

    final layoutSettings = ref.watch(readerLayoutPreferencesProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final isPaginated = layoutSettings.isPaginatedFor(screenSize);
    _currentIsPaginated = isPaginated;

    if (isPaginated && autoscrollRunning) {
      _stopAutoscroll();
    }

    ref.listen<bool>(
      lyricsAutoscrollProvider.select((s) => s.running),
      (previous, next) {
        if (next && !_currentIsPaginated) {
          _ensureAutoscrollTicker();
        } else {
          _autoscrollTicker?.stop();
        }
      },
    );

    ref.listen<double>(lyricsReaderFontSizeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      final praiseId = _praiseId;
      if (praiseId.isEmpty) return;
      final rec = ref
          .read(autoscrollTelemetryDatasourceProvider)
          .getRecommendedSpeed(
            praiseId: praiseId,
            currentFontSize: next,
            materialKind: 'lyrics',
          );
      if (rec != null) {
        ref.read(lyricsAutoscrollProvider.notifier).setSpeed(rec);
      }
    });

    final sizeNotifier = ref.read(lyricsReaderFontSizeProvider.notifier);
    final autoscrollNotifier = ref.read(lyricsAutoscrollProvider.notifier);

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
          isDark: mode == LyricsReaderMode.dark,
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
                lyricsAutoscrollProvider.select((s) => s.speed),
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
          onDecreaseFont: LyricsReaderFontSize.canDecrease(fontSize)
              ? sizeNotifier.decrease
              : null,
          onIncreaseFont: LyricsReaderFontSize.canIncrease(fontSize)
              ? sizeNotifier.increase
              : null,
          onToggleTheme: () =>
              ref.read(lyricsReaderModeProvider.notifier).toggle(),
          decreaseFontTooltip: l10n.lyricsReaderDecreaseFont,
          increaseFontTooltip: l10n.lyricsReaderIncreaseFont,
          toggleThemeTooltip: l10n.lyricsReaderToggleTheme,
          autoscrollKey: lyricsReaderAutoscrollKey,
          speedKey: lyricsReaderSpeedKey,
          fullscreenKey: lyricsReaderFullscreenKey,
          themeKey: lyricsReaderThemeKey,
          autoscrollSpotlightId: 'lyrics-autoscroll-controls',
          fontSizeSpotlightId: 'lyrics-font-size-controls',
          fullscreenSpotlightId: 'lyrics-fullscreen-button',
          offlineMaterial: text.isNotEmpty && _praiseId.isNotEmpty
              ? (kind: MaterialKind.lyrics, id: _praiseId, key: _praiseId)
              : null,
          onReport: _praiseId.isEmpty
              ? null
              : () => openContribute(
                  context,
                  target: ContributionTarget(
                    source: ContributionSource.coldigom,
                    praiseId: _praiseId,
                    materialId: 'lyrics:$_praiseId',
                  ),
                ),
          bodyBuilder: (context, constraints, cols, paginated) {
            return SpotlightGuideTarget(
              id: 'lyrics-content-view',
              child: text.isEmpty || hiddenOffline
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          hiddenOffline
                              ? l10n.lyricsReaderOfflineExcluded
                              : l10n.lyricsReaderEmpty,
                          textAlign: TextAlign.center,
                          style: AppTypography.body.copyWith(
                            color: palette.lyric.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    )
                  : (!paginated
                      ? _buildScrollBody(
                          l10n: l10n,
                          title: title,
                          text: text,
                          biblicalSummary: biblicalSummary,
                          fontSize: fontSize,
                          palette: palette,
                          constraints: constraints,
                        )
                      : _buildPaginatedBody(
                          context: context,
                          l10n: l10n,
                          title: title,
                          text: text,
                          biblicalSummary: biblicalSummary,
                          fontSize: fontSize,
                          palette: palette,
                          constraints: constraints,
                          columns: cols,
                        )),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader({
    required String title,
    required AppLocalizations l10n,
    required LyricsReaderPalette palette,
    String? pageIndicator,
  }) {
    final displayTitle = title.isEmpty ? l10n.lyricsTitle : title;
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: palette.title.withValues(alpha: 0.22)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headline.copyWith(
                color: palette.title,
                fontSize: pageIndicator != null ? 13 : 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (pageIndicator != null)
            Text(
              pageIndicator,
              style: AppTypography.label.copyWith(
                color: palette.comment,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScrollBody({
    required AppLocalizations l10n,
    required String title,
    required String text,
    required String biblicalSummary,
    required double fontSize,
    required LyricsReaderPalette palette,
    required BoxConstraints constraints,
  }) {
    final horizontalPad = constraints.maxWidth > 680
        ? math.max(20.0, (constraints.maxWidth - 620.0) / 2)
        : 20.0;

    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        if (notification.direction != ScrollDirection.idle) {
          ref.read(lyricsAutoscrollProvider.notifier).stop();
        }
        return false;
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(title: title, l10n: l10n, palette: palette),
            const SizedBox(height: 12),
            if (biblicalSummary.isNotEmpty) ...[
              _BiblicalSummaryBanner(
                summary: biblicalSummary,
                expanded: _biblicalExpanded,
                onToggle: () =>
                    setState(() => _biblicalExpanded = !_biblicalExpanded),
                palette: palette,
                l10n: l10n,
              ),
              const SizedBox(height: 14),
            ],
            SelectableText(
              text,
              style: AppTypography.body.copyWith(
                color: palette.lyric,
                fontSize: fontSize,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginatedBody({
    required BuildContext context,
    required AppLocalizations l10n,
    required String title,
    required String text,
    required String biblicalSummary,
    required double fontSize,
    required LyricsReaderPalette palette,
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
      text,
      biblicalSummary,
      _biblicalExpanded,
      fontSize,
      colW,
      p1ColH,
      pnColH,
      columns,
      textScaler,
      palette,
      l10n.localeName,
    );
    final List<PaginatedPage<Widget>> pages;
    if (_paginationCacheKey == cacheKey && _cachedPages != null) {
      pages = _cachedPages!;
    } else {
      final blocks = _buildLyricsBlocks(
        l10n: l10n,
        text: text,
        biblicalSummary: biblicalSummary,
        fontSize: fontSize,
        palette: palette,
        columnWidth: colW,
        textScaler: textScaler,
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
    if (totalPages != _totalPages) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_totalPages != totalPages || _currentPage > totalPages) {
          setState(() {
            _totalPages = totalPages;
            if (_currentPage > _totalPages) _currentPage = _totalPages;
          });
        }
      });
    }

    final safePage = _currentPage.clamp(1, totalPages);
    final pageCols = pages[safePage - 1].columns;
    final sepColor = palette.comment.withValues(alpha: 0.18);

    return ReaderPaginatedCanvas(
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
            _buildHeader(
              title: title,
              l10n: l10n,
              palette: palette,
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
    );
  }

  List<PaginatedBlock<Widget>> _buildLyricsBlocks({
    required AppLocalizations l10n,
    required String text,
    required String biblicalSummary,
    required double fontSize,
    required LyricsReaderPalette palette,
    required double columnWidth,
    required TextScaler textScaler,
  }) {
    final blocks = <PaginatedBlock<Widget>>[];

    if (biblicalSummary.isNotEmpty) {
      final bannerWidget = Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _BiblicalSummaryBanner(
          summary: biblicalSummary,
          expanded: _biblicalExpanded,
          onToggle: () =>
              setState(() => _biblicalExpanded = !_biblicalExpanded),
          palette: palette,
          l10n: l10n,
        ),
      );
      final bannerH = measureTextHeight(
        TextSpan(
          text: _biblicalExpanded
              ? '${l10n.readerBiblicalSummaryLabel}\n$biblicalSummary'
              : '${l10n.readerBiblicalSummaryLabel} · ${l10n.readerExpandLabel}',
          style: AppTypography.body.copyWith(fontSize: 12, height: 1.4),
        ),
        maxWidth: math.max(60.0, columnWidth - 24.0),
        textScaler: textScaler,
      );
      blocks.add(
        PaginatedBlock(
          item: bannerWidget,
          height: bannerH + 28.0,
        ),
      );
    }

    final lineStyle = AppTypography.body.copyWith(
      color: palette.lyric,
      fontSize: fontSize,
      height: 1.45,
    );
    final sectionStyle = AppTypography.body.copyWith(
      color: palette.title,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      fontStyle: FontStyle.italic,
      height: 1.4,
    );

    final rawLines = text.split('\n');
    for (final raw in rawLines) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        final gap = fontSize * 0.7;
        blocks.add(PaginatedBlock(item: SizedBox(height: gap), height: gap));
        continue;
      }

      final isSection = _lyricsSectionRe.hasMatch(
        trimmed.replaceAll(':', '').trim(),
      );
      final style = isSection ? sectionStyle : lineStyle;
      final vPad = isSection ? 4.0 : 2.0;

      final lineH = measureTextHeight(
        TextSpan(text: trimmed, style: style),
        maxWidth: math.max(40.0, columnWidth),
        textScaler: textScaler,
      );

      blocks.add(
        PaginatedBlock(
          item: Padding(
            padding: EdgeInsets.only(bottom: vPad),
            child: Text(trimmed, style: style),
          ),
          height: lineH + vPad + 2.0,
          keepWithNext: isSection,
        ),
      );
    }

    return blocks;
  }
}

class _BiblicalSummaryBanner extends StatelessWidget {
  const _BiblicalSummaryBanner({
    required this.summary,
    required this.expanded,
    required this.onToggle,
    required this.palette,
    required this.l10n,
  });

  final String summary;
  final bool expanded;
  final VoidCallback onToggle;
  final LyricsReaderPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: palette.bibliaBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.bibliaBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.readerBiblicalSummaryLabel,
                    style: AppTypography.label.copyWith(
                      color: palette.bibliaText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  expanded ? l10n.readerCollapseLabel : l10n.readerExpandLabel,
                  style: AppTypography.label.copyWith(
                    color: palette.bibliaText.withValues(alpha: 0.8),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 4),
              Text(
                summary,
                style: AppTypography.body.copyWith(
                  color: palette.bibliaText,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
