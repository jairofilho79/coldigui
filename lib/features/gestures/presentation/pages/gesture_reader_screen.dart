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
import '../../../offline/presentation/providers/reader_offline_provider.dart';
import '../../../pdf_reader/domain/entities/carousel_reader_position.dart';
import '../../../pdf_reader/presentation/providers/reader_route_params_provider.dart';
import '../../../pdf_reader/presentation/widgets/go_to_page_dialog.dart';
import '../../../reader_shared/presentation/providers/reader_layout_preferences_provider.dart';
import '../../../reader_shared/presentation/utils/reader_column_paginator.dart';
import '../../../reader_shared/presentation/widgets/reader_bottom_dock.dart';
import '../../../reader_shared/presentation/widgets/reader_layout_scaffold.dart';
import '../../../reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import '../../data/providers/gesture_providers.dart';
import '../../domain/entities/flat_gesture_card.dart';
import '../../domain/entities/gesture_autoscroll_speed.dart';
import '../../domain/entities/gesture_dictionary.dart';
import '../../domain/entities/gesture_document.dart';
import '../../domain/entities/gesture_reader_font_size.dart';
import '../../domain/usecases/linearize_gesture_document.dart';
import '../../domain/utils/flatten_gesture_cards.dart';
import '../providers/gesture_autoscroll_provider.dart';
import '../providers/gesture_reader_font_size_provider.dart';
import '../providers/gesture_reader_linear_provider.dart';
import '../providers/gesture_reader_mode_provider.dart';
import '../theme/gesture_reader_palette.dart';
import '../theme/gesture_reader_theme.dart';
import '../widgets/gesture_document_view.dart';
import '../widgets/gesture_focus_view.dart';
import '../widgets/newer_schema_banner.dart';

const Key gestureReaderRetryKey = ValueKey('gesture-reader-retry');
const Key gestureReaderThemeKey = ValueKey('gesture-reader-theme');
const Key gestureReaderLinearKey = ValueKey('gesture-reader-linear');
const Key gestureReaderAutoscrollKey = ValueKey('gesture-reader-autoscroll');
const Key gestureReaderSpeedKey = ValueKey('gesture-reader-speed');
const Key gestureReaderFullscreenKey = ValueKey('gesture-reader-fullscreen');

/// Quanto esperar depois que o dedo solta a página antes de voltar a rolar.
const Duration kGestureAutoscrollResumeDelay = Duration(seconds: 1);

/// Leitor de gestos CIAs — rota `/gestos`, filha do [ShellScaffold].
///
/// Usa [ReaderLayoutScaffold] + [ReaderBottomDock] (Proposta A), mantendo a
/// paleta contratual, o modo foco ao tocar no cartão e suporte a 1–4 colunas
/// paginadas ou 1 coluna em scroll infinito.
class GestureReaderScreen extends ConsumerStatefulWidget {
  const GestureReaderScreen({required this.queryParams, super.key});

  final Map<String, String> queryParams;

  @override
  ConsumerState<GestureReaderScreen> createState() =>
      _GestureReaderScreenState();
}

class _GestureReaderScreenState extends ConsumerState<GestureReaderScreen>
    with SingleTickerProviderStateMixin {
  late final FocusNode _keyboardFocusNode = FocusNode(
    debugLabel: 'gestureReaderKeys',
  );
  final _documentViewKey = GlobalKey<GestureDocumentViewState>();
  final ScrollController _scrollController = ScrollController();
  var _louvorNavigationInProgress = false;
  var _prefetched = false;

  Ticker? _autoscrollTicker;
  Duration? _autoscrollLastTick;
  Timer? _telemetryTimer;
  var _showSpeedSlider = false;

  int _currentPage = 1;
  int _totalPages = 1;
  bool _currentIsPaginated = false;

  GestureDocument? _cachedDocSource;
  bool? _cachedLinearFlag;
  GestureDocument? _cachedShownDoc;
  List<FlatGestureCard>? _cachedFlatCards;
  Object? _paginationCacheKey;
  List<PaginatedPage<Widget>>? _cachedPages;

  /// Rolagem manual em curso (ou dentro do 1 s de espera).
  var _pausedByUser = false;
  Timer? _resumeTimer;

  String get _currentPraiseId {
    final rawPdfId = widget.queryParams[UrlSyncParams.pdfId] ?? '';
    final fromLookup =
        ref.read(catalogMaterialLookupProvider).gesture(rawPdfId)?.groupId;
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
    final fontSize = ref.read(gestureReaderFontSizeProvider);
    final rec = ref
        .read(autoscrollTelemetryDatasourceProvider)
        .getRecommendedSpeed(
          praiseId: praiseId,
          currentFontSize: fontSize,
          materialKind: 'gesture',
        );
    if (rec != null) {
      ref.read(gestureAutoscrollProvider.notifier).setSpeed(rec);
    }
  }

  void _onSpeedChanged(int speed) {
    ref.read(gestureAutoscrollProvider.notifier).setSpeed(speed);
    final praiseId = _currentPraiseId;
    if (praiseId.isEmpty) return;
    final fontSize = ref.read(gestureReaderFontSizeProvider);
    _telemetryTimer?.cancel();
    _telemetryTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      ref.read(autoscrollTelemetryDatasourceProvider).recordAdjustment(
            AutoscrollAdjustment(
              praiseId: praiseId,
              materialKind: 'gesture',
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
  void didUpdateWidget(GestureReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mapEquals(widget.queryParams, oldWidget.queryParams)) return;
    _schedulePublishRouteParams();
    if (_r2Key != _r2KeyOf(oldWidget.queryParams)) {
      _prefetched = false;
      _stopAutoscroll();
      _showSpeedSlider = false;
      _currentPage = 1;
      _totalPages = 1;
      _cachedDocSource = null;
      _cachedShownDoc = null;
      _cachedFlatCards = null;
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
    _resumeTimer?.cancel();
    _autoscrollTicker?.dispose();
    _scrollController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  String get _r2Key => _r2KeyOf(widget.queryParams);

  static String _r2KeyOf(Map<String, String> queryParams) {
    final id = queryParams[UrlSyncParams.pdfId] ?? '';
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
    final key = event.logicalKey;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (key == LogicalKeyboardKey.arrowUp) {
        ref.read(gestureReaderFontSizeProvider.notifier).increase();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        ref.read(gestureReaderFontSizeProvider.notifier).decrease();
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
        ref.read(gestureAutoscrollProvider.notifier).toggle();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketRight) {
        final speed = ref.read(gestureAutoscrollProvider).speed;
        _onSpeedChanged(speed + 1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.bracketLeft) {
        final speed = ref.read(gestureAutoscrollProvider).speed;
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

  void _maybePrefetch(GestureDocument document, GestureDictionary dictionary) {
    if (_prefetched) return;
    _prefetched = true;
    unawaited(_prefetchAndRefreshAvailability(document, dictionary, _r2Key));
  }

  Future<void> _prefetchAndRefreshAvailability(
    GestureDocument document,
    GestureDictionary dictionary,
    String key,
  ) async {
    try {
      await prefetchGestureFigures(
        ref.read(gestureFigureRepositoryProvider),
        document,
        dictionary,
      );
    } on Exception catch (error) {
      debugPrint('[gestos] prefetch de figuras para $key falhou: $error');
    }
    if (!mounted || key != _r2Key || key.isEmpty) return;
    ref.invalidate(
      readerOfflineAvailableProvider((
        kind: MaterialKind.gesture,
        id: encodePdfId(key),
        key: key,
      )),
    );
  }

  Future<void> _openFocus(
    List<FlatGestureCard> cards,
    GestureDictionary dictionary,
    int index,
    double fontSize,
    GestureReaderPalette palette,
  ) async {
    ref.read(gestureAutoscrollProvider.notifier).stop();
    final result = await showGestureFocus(
      context,
      cards: cards,
      dictionary: dictionary,
      initialIndex: index,
      fontSize: fontSize,
      palette: palette,
    );
    if (!mounted || result == null) return;
    if (!_currentIsPaginated) {
      await _documentViewKey.currentState?.scrollToCard(result);
    }
    if (!mounted) return;
    _keyboardFocusNode.requestFocus();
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

    final state = ref.read(gestureAutoscrollProvider);
    if (!state.running || _currentIsPaginated) {
      _autoscrollTicker?.stop();
      return;
    }
    if (_pausedByUser || !_scrollController.hasClients) return;

    final dtSeconds =
        (elapsed - lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    if (dtSeconds <= 0) return;

    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) {
      ref.read(gestureAutoscrollProvider.notifier).stop();
      return;
    }
    final delta =
        state.speed * GestureAutoscrollSpeed.pxPerSecondPerLevel * dtSeconds;
    final next = (position.pixels + delta).clamp(0.0, position.maxScrollExtent);
    _scrollController.jumpTo(next);
    if (next >= position.maxScrollExtent) {
      ref.read(gestureAutoscrollProvider.notifier).stop();
    }
  }

  void _stopAutoscroll() {
    _autoscrollTicker?.stop();
    _resumeTimer?.cancel();
    _resumeTimer = null;
    _pausedByUser = false;
    if (!ref.read(gestureAutoscrollProvider).running) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(gestureAutoscrollProvider.notifier).stop();
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    final fingerDown =
        notification is ScrollStartNotification &&
        notification.dragDetails != null;
    final userDirection =
        notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle;
    if (fingerDown || userDirection) {
      _pausedByUser = true;
      _resumeTimer?.cancel();
      _resumeTimer = null;
    } else if (notification is ScrollEndNotification &&
        _pausedByUser &&
        _resumeTimer == null) {
      _resumeTimer = Timer(kGestureAutoscrollResumeDelay, () {
        _resumeTimer = null;
        if (!mounted) return;
        _pausedByUser = false;
      });
    }
    return false;
  }

  void _openReport() {
    final gestureId = widget.queryParams[UrlSyncParams.pdfId] ?? '';
    final lookupPraiseId = ref
        .read(catalogMaterialLookupProvider)
        .gesture(gestureId)
        ?.groupId;
    final sourcePraiseId = ref
        .read(coldigomCatalogSourceProvider)
        .findGroupForMaterial(gestureId)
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
        materialId: gestureId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mode = ref.watch(gestureReaderModeProvider);
    final palette = mode.palette;
    final linear = ref.watch(gestureReaderLinearProvider);
    final autoscrollRunning = ref.watch(
      gestureAutoscrollProvider.select((s) => s.running),
    );
    final fontSize = ref.watch(gestureReaderFontSizeProvider);
    final docAsync = ref.watch(gestureDocumentProvider(_r2Key));
    final dictionary =
        ref.watch(gestureDictionaryProvider).asData?.value ??
        GestureDictionary.empty;

    final layoutSettings = ref.watch(readerLayoutPreferencesProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final isPaginated = layoutSettings.isPaginatedFor(screenSize);
    _currentIsPaginated = isPaginated;

    if (isPaginated && autoscrollRunning) {
      _stopAutoscroll();
    }

    ref.listen<bool>(
      gestureAutoscrollProvider.select((s) => s.running),
      (previous, next) {
        if (next && !_currentIsPaginated) {
          _ensureAutoscrollTicker();
        } else {
          _autoscrollTicker?.stop();
          _resumeTimer?.cancel();
          _resumeTimer = null;
          _pausedByUser = false;
        }
      },
    );

    ref.listen<double>(gestureReaderFontSizeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      final praiseId = _currentPraiseId;
      if (praiseId.isEmpty) return;
      final rec = ref
          .read(autoscrollTelemetryDatasourceProvider)
          .getRecommendedSpeed(
            praiseId: praiseId,
            currentFontSize: next,
            materialKind: 'gesture',
          );
      if (rec != null) {
        ref.read(gestureAutoscrollProvider.notifier).setSpeed(rec);
      }
    });

    final sizeNotifier = ref.read(gestureReaderFontSizeProvider.notifier);
    final autoscrollNotifier = ref.read(gestureAutoscrollProvider.notifier);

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
        child: Material(
          type: MaterialType.transparency,
          child: ReaderLayoutScaffold(
            backgroundColor: palette.paper,
            dockPalette: mode.dockPalette,
            fontSize: fontSize,
            isDark: mode == GestureReaderMode.dark,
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
                  gestureAutoscrollProvider.select((s) => s.speed),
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
            onDecreaseFont: GestureReaderFontSize.canDecrease(fontSize)
                ? sizeNotifier.decrease
                : null,
            onIncreaseFont: GestureReaderFontSize.canIncrease(fontSize)
                ? sizeNotifier.increase
                : null,
            onToggleTheme: () =>
                ref.read(gestureReaderModeProvider.notifier).toggle(),
            decreaseFontTooltip: l10n.gesturesReaderDecreaseFont,
            increaseFontTooltip: l10n.gesturesReaderIncreaseFont,
            toggleThemeTooltip: l10n.gesturesReaderToggleTheme,
            autoscrollKey: gestureReaderAutoscrollKey,
            speedKey: gestureReaderSpeedKey,
            fullscreenKey: gestureReaderFullscreenKey,
            themeKey: gestureReaderThemeKey,
            autoscrollSpotlightId: 'gestures-autoscroll-controls',
            fontSizeSpotlightId: 'gestures-font-size-controls',
            fullscreenSpotlightId: 'gestures-mode-controls',
            gestureMode: ReaderGestureModeConfig(
              isLinear: linear,
              onToggle: () {
                setState(() => _currentPage = 1);
                ref.read(gestureReaderLinearProvider.notifier).toggle();
              },
              buttonKey: gestureReaderLinearKey,
              spotlightId: 'gestures-view-mode-button',
            ),
            offlineMaterial: _r2Key.isEmpty
                ? null
                : (
                    kind: MaterialKind.gesture,
                    id: encodePdfId(_r2Key),
                    key: _r2Key,
                  ),
            onReport: _openReport,
            bodyBuilder: (context, constraints, cols, paginated) {
              return SpotlightGuideTarget(
                id: 'gestures-content-view',
                child: docAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(
                      color: palette.toolbarIcon,
                    ),
                  ),
                  error: (_, _) => _Message(
                    message: l10n.gesturesReaderUnavailable,
                    color: palette.sectionLabel,
                    onTap: () {
                      ref.invalidate(gestureDocumentProvider(_r2Key));
                      ref.invalidate(gestureDictionaryProvider);
                    },
                    key: gestureReaderRetryKey,
                  ),
                  data: (document) {
                    if (document == null) {
                      return _Message(
                        message: l10n.gesturesReaderEmpty,
                        color: palette.sectionLabel,
                      );
                    }
                    if (dictionary.byId.isNotEmpty) {
                      _maybePrefetch(document, dictionary);
                    }
                    final GestureDocument shown;
                    final List<FlatGestureCard> flat;
                    if (identical(_cachedDocSource, document) &&
                        _cachedLinearFlag == linear &&
                        _cachedShownDoc != null &&
                        _cachedFlatCards != null) {
                      shown = _cachedShownDoc!;
                      flat = _cachedFlatCards!;
                    } else {
                      shown = linear
                          ? linearizeGestureDocument(document)
                          : document;
                      flat = flattenGestureCards(shown);
                      _cachedDocSource = document;
                      _cachedLinearFlag = linear;
                      _cachedShownDoc = shown;
                      _cachedFlatCards = flat;
                    }
                    final onTapCard = flat.isEmpty
                        ? null
                        : (int index) => _openFocus(
                            flat,
                            dictionary,
                            index,
                            fontSize,
                            palette,
                          );

                    if (!paginated) {
                      return Column(
                        children: [
                          if (document.isNewerSchema) const NewerSchemaBanner(),
                          Expanded(
                            child: NotificationListener<ScrollNotification>(
                              onNotification: _onScrollNotification,
                              child: GestureDocumentView(
                                key: _documentViewKey,
                                document: shown,
                                dictionary: dictionary,
                                fontSize: fontSize,
                                palette: palette,
                                scrollController: _scrollController,
                                onCardTap: onTapCard,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return _buildPaginatedBody(
                      context: context,
                      document: shown,
                      dictionary: dictionary,
                      fontSize: fontSize,
                      palette: palette,
                      constraints: constraints,
                      columns: cols,
                      onCardTap: onTapCard,
                      isNewerSchema: document.isNewerSchema,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPaginatedBody({
    required BuildContext context,
    required GestureDocument document,
    required GestureDictionary dictionary,
    required double fontSize,
    required GestureReaderPalette palette,
    required BoxConstraints constraints,
    required int columns,
    required ValueChanged<int>? onCardTap,
    required bool isNewerSchema,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final hPad = constraints.maxWidth >= 700 ? 20.0 : 12.0;
    const topPad = 8.0;
    const bottomPad = 6.0;
    final colGap = columns >= 4 ? 12.0 : (columns == 3 ? 16.0 : 20.0);
    final dividerPad = columns > 1 ? colGap * 0.5 : 0.0;

    final usableW = math.max(120.0, constraints.maxWidth - hPad * 2);
    final trackW = (usableW - (columns - 1) * colGap) / columns;
    final colW = math.max(80.0, trackW - dividerPad);

    final schemaH = isNewerSchema ? 36.0 : 0.0;
    final usableH = math.max(
      120.0,
      constraints.maxHeight - topPad - bottomPad - schemaH,
    );
    final page1HeaderH = 34.0;
    const pageNHeaderH = 24.0;
    final p1ColH = math.max(80.0, usableH - page1HeaderH);
    final pnColH = math.max(90.0, usableH - pageNHeaderH);

    final cacheKey = (
      document,
      dictionary,
      fontSize,
      colW,
      p1ColH,
      pnColH,
      columns,
      textScaler,
      palette,
      onCardTap != null,
    );
    final List<PaginatedPage<Widget>> pages;
    if (_paginationCacheKey == cacheKey && _cachedPages != null) {
      pages = _cachedPages!;
    } else {
      final blocks = buildGesturePaginatedBlocks(
        document: document,
        dictionary: dictionary,
        fontSize: fontSize,
        palette: palette,
        columnWidth: colW,
        maxColumnHeight: pnColH,
        textScaler: textScaler,
        onCardTap: onCardTap,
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
    final sepColor = palette.divider.withValues(alpha: 0.35);

    return ReaderPaginatedCanvas(
      currentPage: safePage,
      totalPages: totalPages,
      onNavigateToPage: _goToPage,
      allowCenterFullscreenTap: false,
      interceptEdgeTapsAboveChildren: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isNewerSchema) const NewerSchemaBanner(),
            if (document.title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        document.title.toUpperCase(),
                        key: safePage == 1 ? gestureDocumentTitleKey : null,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(
                          color: palette.lyric,
                          fontSize: safePage == 1 ? 15 : 12,
                        ),
                      ),
                    ),
                    if (safePage > 1)
                      Text(
                        '$safePage/$totalPages',
                        style: AppTypography.label.copyWith(
                          color: palette.sectionLabel,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) SizedBox(width: colGap * 0.5),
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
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
}

class _Message extends StatelessWidget {
  const _Message({
    required this.message,
    required this.color,
    this.onTap,
    super.key,
  });

  final String message;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: color),
          ),
        ),
      ),
    );
  }
}
