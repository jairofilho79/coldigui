import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/platform/platform_capabilities_provider.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../data/models/pdf_reader_viewer_handle.dart';
import '../../domain/entities/pdf_reader_preferences.dart';
import '../providers/pdf_reader_view_settings_provider.dart';
import '../providers/reader_fullscreen_provider.dart';
import '../utils/pdf_horizontal_page_layout.dart';
import '../utils/pdf_page_edge_tap_policy.dart';
import '../utils/pdf_page_keyboard_policy.dart';
import '../utils/pdf_page_swipe_policy.dart';
import '../utils/pdf_render_scale_policy.dart';
import '../utils/pdf_spread_layout.dart';
import 'pdf_reader_page_key_handler.dart';

/// Callback para navegação programática com indicador estável (UC-11).
typedef PdfReaderNavigateToPage = Future<void> Function(int pageNumber);

/// Teto de bytes de imagem cacheados em memória na web — 64 MiB (spec A.13
/// dizia 32 MiB, calibrados para preview a 2,78×). Spread = duas páginas ~A5
/// (420×586 pt, medida dos scans do catálogo) a até 3× ≈ 1260×1758 px × 4 B ≈
/// 8,9 MB cada, mais os tiles do pinch; com 32 MiB o par visível era
/// evictado e re-renderizado ao voltar (diagnóstico pdfrx, Fase 1.3). Com a
/// preview no tamanho da tela ([pdfReaderPreviewScale]) uma A4 no iPhone
/// ocupa 9–12 MB em vez de 18 MB — cabem 5–7 páginas em vez de 3.
const kPdfWebMaxImageBytesCachedOnMemory = 64 << 20;

/// Provider de tamanho do pdfrx. `onePassRenderingScaleThreshold` só chega a
/// [pdfReaderPreviewScale] como `estimatedScale` (default do pacote:
/// 200/72 ≈ 2,78×); a escala real da preview vem da tela. Os tiles
/// «real size» entram sempre que `zoom × DPR` passa da escala da preview —
/// logo acima do zoom de repouso no pinch. Precisa ser `const`:
/// `PdfViewerParams.doChangesRequireReload` compara o provider por `==`.
/// Demais campos (maxScale 8, minScale 0.1, fit alternativo como mínimo) são
/// os defaults que o app já usava.
const kPdfReaderSizeDelegateProvider = PdfViewerSizeDelegateProviderLegacy(
  onePassRenderingScaleThreshold: PdfRenderScalePolicy.ceiling,
);

/// Escala de rasterização da preview de [page] (`getPageRenderingScale`).
///
/// Com o viewer pronto, [PdfRenderScalePolicy.resolveForFit]: pixels físicos
/// que a página ocupa no zoom de repouso («ajustar largura» ou «página
/// inteira», o maior). Na web cada preview custa, na
/// thread principal, tempo proporcional aos pixels (BMP + cópia byte a byte
/// no `createImage` do pdfrx) — a 3× fixo uma A4 no iPhone saía com o dobro
/// dos pixels exibidos. Sem layout ainda (o pdfrx só pinta com layout, mas o
/// callback é público), cai na política antiga: o pdfrx passa
/// `estimatedScale` fixo em `onePassRenderingScaleThreshold` (3.0).
@visibleForTesting
double pdfReaderPreviewScale(
  BuildContext context,
  PdfPage page,
  PdfViewerController controller,
  double estimatedScale,
) {
  final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
  final pageIndex = page.pageNumber - 1;
  if (!controller.isReady ||
      pageIndex < 0 ||
      pageIndex >= controller.layout.pageLayouts.length) {
    return PdfRenderScalePolicy.resolve(
      estimatedScale: estimatedScale,
      devicePixelRatio: devicePixelRatio,
    );
  }
  final viewSize = controller.viewSize;
  final pageRect = controller.layout.pageLayouts[pageIndex];
  return PdfRenderScalePolicy.resolveForFit(
    devicePixelRatio: devicePixelRatio,
    viewWidth: viewSize.width,
    viewHeight: viewSize.height,
    pageMargin: controller.params.margin,
    coverScale: controller.coverScale,
    pageLayoutWidth: pageRect.width,
    pageLayoutHeight: pageRect.height,
    pagePointWidth: page.width,
    pagePointHeight: page.height,
  );
}

/// Monta os [PdfViewerParams] do leitor — função pura para os testes lerem
/// cada parâmetro sem montar um `PdfViewer` (diagnóstico pdfrx, Fase 1).
///
/// [scrollPhysics] vem de `PdfViewerParams.getScrollPhysics(context)` no
/// `build` (precisa de `BuildContext`); [layoutPages] é o spread ou `null`.
@visibleForTesting
PdfViewerParams buildPdfReaderViewerParams({
  required bool isWeb,
  required ScrollPhysics scrollPhysics,
  required PdfViewerReadyCallback onViewerReady,
  required PdfPageChangedCallback onPageChanged,
  PdfPageLayoutFunction? layoutPages,
  PanAxis panAxis = PanAxis.free,
  bool scrollHorizontallyByMouseWheel = false,
}) {
  return PdfViewerParams(
    backgroundColor: AppColors.pdfArea,
    onViewerReady: onViewerReady,
    onPageChanged: onPageChanged,
    layoutPages: layoutPages,
    panAxis: panAxis,
    scrollHorizontallyByMouseWheel: scrollHorizontallyByMouseWheel,
    // Fase 1.2 — partitura escaneada não tem texto selecionável nem
    // anotações. Com seleção ligada (default) o pdfrx carrega o texto
    // estruturado de toda página no cacheExtent, no mesmo worker que
    // renderiza, e instala o reconhecedor de long-press. Desligada, o menu
    // de contexto padrão fica vazio — long-press não abre nada.
    textSelectionParams: const PdfTextSelectionParams(enabled: false),
    // Sem FPDF_FFLDraw por página.
    annotationRenderingMode: PdfAnnotationRenderingMode.none,
    // A sombra default é um blur por página em todo frame do CustomPaint.
    pageDropShadow: null,
    // Deixa o PDFium manter o JPEG decodificado entre renders (scans).
    limitRenderingCache: false,
    // Fase 1.3 — uma política de escala para todas as plataformas (antes só
    // a web tinha teto, e sem o 3.0).
    sizeDelegateProvider: kPdfReaderSizeDelegateProvider,
    // Preview no tamanho que a tela mostra no zoom de repouso — ver
    // [pdfReaderPreviewScale].
    getPageRenderingScale: pdfReaderPreviewScale,
    maxImageBytesCachedOnMemory: isWeb
        ? kPdfWebMaxImageBytesCachedOnMemory
        : const PdfViewerParams().maxImageBytesCachedOnMemory,
    // Fase 1.4 — física da plataforma (bounce iOS / overscroll fixo Android;
    // #677 corrigido em 2.4.8) e roda/trackpad com inércia em vez de saltos
    // de 20% por tick.
    scrollPhysics: scrollPhysics,
    interactionDelegateProvider:
        const PdfViewerScrollInteractionDelegateProviderPhysics(),
    loadingBannerBuilder: (context, bytesDownloaded, totalBytes) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.gold),
      );
    },
    errorBannerBuilder: (context, error, stackTrace, reload) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            error.toString(),
            style: const TextStyle(color: AppColors.textLight),
            textAlign: TextAlign.center,
          ),
        ),
      );
    },
  );
}

/// Widget pdfrx encapsulado — pontos de import `pdfrx` na presentation
/// restritos a este arquivo ([buildPdfReaderViewerParams] concentra os
/// parâmetros do viewer — diagnóstico pdfrx, Fase 1) e a
/// [spreadPageLayout]/[defaultPdfPageLayout] (ADR-002; o layout de páginas em
/// spread, spec A.4, exige os tipos `PdfPage`/`PdfPageLayout`/`PdfViewerParams`
/// do pacote).
///
/// Scroll vertical contínuo (layout padrão pdfrx) ou duas páginas lado a lado
/// em viewport largo, automático via `pdfReaderEffectiveSpreadEnabledProvider`
/// (spec A.4 C8; onda 4.1 removeu a preferência do usuário).
/// `ValueKey(handle)` evita duas instâncias simultâneas do mesmo handle.
/// Handles reutilizados do cache LRU exigem `_scheduleReattachIfCached` via
/// [PdfReaderViewerHandle.reattachIfNeeded].
class PdfReaderPdfView extends ConsumerStatefulWidget {
  const PdfReaderPdfView({
    required this.handle,
    required this.navigateToPage,
    this.requiresReattach = false,
    this.onPageChanged,
    this.onViewerReady,
    super.key,
  });

  final PdfReaderViewerHandle handle;

  /// Reattach via `invalidate` só para handles do cache LRU.
  final bool requiresReattach;

  /// Navegação animada via [PdfReaderViewerHandle.animateToPage].
  final PdfReaderNavigateToPage navigateToPage;

  /// Callback opcional quando a página visível muda (scroll).
  final ValueChanged<int>? onPageChanged;

  /// Notifica (uma vez por [handle], pós-frame) quando `handle.loadingState`
  /// atinge [PdfReaderLoadingState.success] — dispara no momento real em que
  /// o viewer pdfrx anexa o controller, não num post-frame "cego" agendado
  /// antes disso (Important 2, onda 4: restauração da última página e fit
  /// inicial dependiam de um post-frame que corria cedo demais).
  final VoidCallback? onViewerReady;

  @override
  ConsumerState<PdfReaderPdfView> createState() => _PdfReaderPdfViewState();
}

class _PdfReaderPdfViewState extends ConsumerState<PdfReaderPdfView> {
  static const _horizontalSnapDuration = Duration(milliseconds: 240);
  static const _horizontalReturnDuration = Duration(milliseconds: 200);

  var _activePointers = 0;
  var _hadMultiTouch = false;
  int? _trackingPointer;
  int? _pageAtPointerDown;
  Offset? _pointerDownLocalPosition;
  Offset _accumulatedDelta = Offset.zero;
  VelocityTracker? _velocityTracker;
  var _canSwipeNextAtDown = false;
  var _canSwipePreviousAtDown = false;
  var _hadHorizontalPanRoomAtDown = false;
  final ValueNotifier<bool> _pageTurnInProgress = ValueNotifier(false);

  PdfReaderViewerHandle? _listeningHandle;
  VoidCallback? _loadingStateListener;
  final _reattachGuard = PdfReattachGuard();
  PdfReaderViewerHandle? _readyNotifiedForHandle;
  double? _canvasWidth;
  ScrollPhysics? _cachedScrollPhysics;
  var _relayoutGeneration = 0;

  @override
  void initState() {
    super.initState();
    _attachLoadingStateListener(widget.handle);
    if (widget.requiresReattach) {
      _scheduleReattachIfCached();
    }
    _notifyReadyIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedScrollPhysics = PdfViewerParams.getScrollPhysics(context);
  }

  @override
  void didUpdateWidget(covariant PdfReaderPdfView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.handle, widget.handle)) {
      _detachLoadingStateListener();
      _reattachGuard.complete();
      _readyNotifiedForHandle = null;
      _activePointers = 0;
      _hadMultiTouch = false;
      _resetTracking();
      _pageTurnInProgress.value = false;
      _relayoutGeneration++;
      _attachLoadingStateListener(widget.handle);
      if (widget.requiresReattach) {
        _scheduleReattachIfCached();
      }
      _notifyReadyIfNeeded();
    } else if (oldWidget.requiresReattach != widget.requiresReattach &&
        widget.requiresReattach) {
      _scheduleReattachIfCached();
    }
  }

  @override
  void dispose() {
    _detachLoadingStateListener();
    _pageTurnInProgress.dispose();
    super.dispose();
  }

  void _attachLoadingStateListener(PdfReaderViewerHandle handle) {
    _listeningHandle = handle;
    _loadingStateListener = () {
      if (handle.loadingState.value == PdfReaderLoadingState.success) {
        _scheduleReattachIfCached();
        _notifyReadyIfNeeded();
      }
    };
    handle.loadingState.addListener(_loadingStateListener!);
  }

  void _detachLoadingStateListener() {
    final handle = _listeningHandle;
    final listener = _loadingStateListener;
    if (handle != null && listener != null) {
      handle.loadingState.removeListener(listener);
    }
    _listeningHandle = null;
    _loadingStateListener = null;
  }

  /// Notifica [PdfReaderPdfView.onViewerReady] uma única vez por [handle],
  /// pós-frame — cobre tanto a transição ao vivo (listener acima) quanto o
  /// caso de um handle já pronto ao montar (reattach do cache LRU).
  void _notifyReadyIfNeeded() {
    final handle = widget.handle;
    if (identical(_readyNotifiedForHandle, handle)) return;
    if (handle.loadingState.value != PdfReaderLoadingState.success) return;

    _readyNotifiedForHandle = handle;
    final callback = widget.onViewerReady;
    if (callback == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!identical(widget.handle, handle)) return;
      callback();
    });
  }

  void _scheduleReattachIfCached() {
    if (!widget.requiresReattach) return;

    final handle = widget.handle;
    if (handle.loadingState.value != PdfReaderLoadingState.success) {
      return;
    }
    if (!_reattachGuard.trySchedule()) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _reattachGuard.complete();
      if (!mounted) return;
      if (!identical(widget.handle, handle)) return;
      if (handle.loadingState.value != PdfReaderLoadingState.success) return;

      try {
        await handle.reattachIfNeeded();
      } on Object catch (error, stackTrace) {
        if (kDebugMode) {
          debugPrint(
            '[PdfReaderPdfView._scheduleReattachIfCached] $error\n$stackTrace',
          );
        }
      }
    });
  }

  void _scheduleRelayoutKeepingPage() {
    final handle = widget.handle;
    if (!handle.isViewerReady) return;
    final generation = ++_relayoutGeneration;
    final savedPage = handle.page;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _relayoutGeneration ||
          !identical(widget.handle, handle)) {
        return;
      }
      if (!handle.isViewerReady) return;
      handle.viewerController.invalidate();

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted ||
            generation != _relayoutGeneration ||
            !identical(widget.handle, handle)) {
          return;
        }
        if (!handle.isViewerReady) return;
        await ref
            .read(pdfReaderViewSettingsProvider.notifier)
            .applyInitialFit();
        if (!mounted ||
            generation != _relayoutGeneration ||
            !identical(widget.handle, handle) ||
            !handle.isViewerReady) {
          return;
        }
        final fitMode = ref.read(pdfReaderEffectiveFitModeProvider);
        final anchor =
            !ref.read(pdfReaderViewSettingsProvider).verticalScrollEnabled &&
                fitMode == PdfFitMode.pageFit
            ? PdfPageAnchor.center
            : PdfPageAnchor.top;
        await handle.viewerController.goToPage(
          pageNumber: savedPage,
          anchor: anchor,
          duration: Duration.zero,
        );
        if (!mounted ||
            generation != _relayoutGeneration ||
            !identical(widget.handle, handle)) {
          return;
        }
        handle.onPageChanged(savedPage);
      });
    });
  }

  void _handleVisiblePageChanged(int? pageNumber) {
    if (pageNumber == null) return;
    widget.handle.onPageChanged(pageNumber);
    widget.onPageChanged?.call(pageNumber);
  }

  void _resetTracking() {
    _trackingPointer = null;
    _pageAtPointerDown = null;
    _pointerDownLocalPosition = null;
    _accumulatedDelta = Offset.zero;
    _velocityTracker = null;
    _canSwipeNextAtDown = false;
    _canSwipePreviousAtDown = false;
    _hadHorizontalPanRoomAtDown = false;
  }

  void _onPointerDown(PointerDownEvent event) {
    _activePointers++;
    if (_activePointers == 1) {
      _hadMultiTouch = false;
      if (_pageTurnInProgress.value) return;
      _trackingPointer = event.pointer;
      _pageAtPointerDown = widget.handle.page;
      _pointerDownLocalPosition = event.localPosition;
      _accumulatedDelta = Offset.zero;
      _velocityTracker = VelocityTracker.withKind(event.kind)
        ..addPosition(event.timeStamp, event.position);

      final snapshot = widget.handle.viewportSnapshot();
      _canSwipeNextAtDown =
          snapshot != null && PdfPageSwipePolicy.canGoToNextPage(snapshot);
      _canSwipePreviousAtDown =
          snapshot != null && PdfPageSwipePolicy.canGoToPreviousPage(snapshot);
      _hadHorizontalPanRoomAtDown =
          snapshot != null &&
          PdfPageSwipePolicy.hasHorizontalPanRoom(
            pageRect: snapshot.pageRect,
            zoomRatio: snapshot.zoomRatio,
            viewWidth: snapshot.viewWidth,
          );
    } else {
      _hadMultiTouch = true;
      _resetTracking();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_trackingPointer != event.pointer || _pageTurnInProgress.value) return;
    _accumulatedDelta += event.delta;
    _velocityTracker?.addPosition(event.timeStamp, event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_trackingPointer != event.pointer) {
      if (_activePointers == 0) {
        _hadMultiTouch = false;
      }
      return;
    }

    final pageAtDown = _pageAtPointerDown;
    final pointerDownLocalPosition = _pointerDownLocalPosition;
    final totalDelta = _accumulatedDelta;
    final velocityX = _velocityTracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
    final canNextAtDown = _canSwipeNextAtDown;
    final canPrevAtDown = _canSwipePreviousAtDown;
    final hadPanRoomAtDown = _hadHorizontalPanRoomAtDown;
    final wasMultiTouch = _hadMultiTouch;

    _resetTracking();
    if (_activePointers == 0) {
      _hadMultiTouch = false;
    }

    if (wasMultiTouch) return;

    final settings = ref.read(pdfReaderViewSettingsProvider);
    final canvasWidth = _canvasWidth;

    if (PdfPageEdgeTapPolicy.isStrictTap(totalDelta) &&
        pointerDownLocalPosition != null &&
        canvasWidth != null &&
        canvasWidth > 0) {
      final action = PdfPageEdgeTapPolicy.actionForDownPosition(
        localX: pointerDownLocalPosition.dx,
        canvasWidth: canvasWidth,
        mode: settings.tapNavigationMode,
      );
      if (action != null) {
        _handleTapAction(action);
        return;
      }
    }

    // Deslize horizontal e rolagem vertical são excludentes entre si: quando a
    // rolagem vertical contínua está ativa, não há interceptação de swipe.
    if (!settings.verticalScrollEnabled) {
      // Microtask roda após InteractiveViewer._onScaleEnd agendar sua
      // simulação balística e antes do próximo frame — permite cancelar a
      // inércia livre e aplicar trava de página inteira sem jitter.
      Future.microtask(
        () => _handleHorizontalLayoutGestureEnd(
          pageAtDown: pageAtDown,
          totalDelta: totalDelta,
          velocityX: velocityX,
          horizontalSwipeEnabled: settings.horizontalSwipeEnabled,
          canNextAtDown: canNextAtDown,
          canPrevAtDown: canPrevAtDown,
          hadPanRoomAtDown: hadPanRoomAtDown,
        ),
      );
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_activePointers == 0) {
      _hadMultiTouch = false;
    }
    if (_trackingPointer == event.pointer) {
      _resetTracking();
    }
  }

  Future<void> _handleHorizontalLayoutGestureEnd({
    required int? pageAtDown,
    required Offset totalDelta,
    required double velocityX,
    required bool horizontalSwipeEnabled,
    required bool canNextAtDown,
    required bool canPrevAtDown,
    required bool hadPanRoomAtDown,
  }) async {
    if (!mounted || pageAtDown == null || _pageTurnInProgress.value) return;
    if (!widget.handle.isViewerReady) return;

    final pagesCount = widget.handle.pagesCount;
    if (pagesCount == null || pagesCount < 1) return;

    // Movimento puramente vertical ou toque mínimo: deixa pan interno (quando
    // a página é mais alta que o viewport, ex: pageWidth) trabalhar livremente.
    if (totalDelta.dx.abs() < 4.0 && widget.handle.page == pageAtDown) {
      return;
    }

    if (!horizontalSwipeEnabled) {
      if (!hadPanRoomAtDown || widget.handle.page != pageAtDown) {
        widget.handle.viewerController.stopInteractiveViewerAnimation();
        await _snapHorizontalToPage(
          pageAtDown,
          duration: _horizontalReturnDuration,
        );
      }
      return;
    }

    final movingNext = totalDelta.dx < 0;
    final startedAtEdgeInDirection = movingNext ? canNextAtDown : canPrevAtDown;

    // Com zoom horizontal (page mais larga que o viewport), se o gesto começou
    // no meio da página e não atravessou para a página vizinha, preserva o pan
    // dentro da página ampliada.
    if (hadPanRoomAtDown && !startedAtEdgeInDirection) {
      final snapshot = widget.handle.viewportSnapshot();
      final stillInsideSamePage =
          widget.handle.page == pageAtDown &&
          snapshot != null &&
          !(movingNext
              ? PdfPageSwipePolicy.canGoToNextPage(snapshot)
              : PdfPageSwipePolicy.canGoToPreviousPage(snapshot));
      if (stillInsideSamePage) return;
    }

    widget.handle.viewerController.stopInteractiveViewerAnimation();

    final direction = PdfPageSwipePolicy.resolveSwipe(
      totalDelta: totalDelta,
      velocityX: velocityX,
      viewportWidth: _canvasWidth ?? 0,
      strictHorizontalDominance: false,
    );

    if (direction == null) {
      await _snapHorizontalToPage(
        pageAtDown,
        duration: _horizontalReturnDuration,
      );
      return;
    }

    final targetPage = PdfPageSwipePolicy.targetPageForSwipe(
      originPage: pageAtDown,
      pagesCount: pagesCount,
      direction: direction,
    );

    if (targetPage == null) {
      await _snapHorizontalToPage(
        pageAtDown,
        duration: _horizontalReturnDuration,
      );
      return;
    }

    await _snapHorizontalToPage(targetPage, duration: _horizontalSnapDuration);
  }

  Future<void> _snapHorizontalToPage(
    int targetPage, {
    required Duration duration,
  }) async {
    final handle = widget.handle;
    if (!mounted || _pageTurnInProgress.value || !handle.isViewerReady) return;
    _pageTurnInProgress.value = true;
    try {
      final fitMode = ref.read(pdfReaderEffectiveFitModeProvider);
      final anchor = fitMode == PdfFitMode.pageFit
          ? PdfPageAnchor.center
          : PdfPageAnchor.top;
      await handle.viewerController.goToPage(
        pageNumber: targetPage,
        anchor: anchor,
        duration: duration,
      );
      if (!mounted || !identical(widget.handle, handle) || !handle.isViewerReady) {
        return;
      }
      handle.onPageChanged(targetPage);
      widget.onPageChanged?.call(targetPage);
    } finally {
      if (mounted) {
        _pageTurnInProgress.value = false;
      }
    }
  }

  Future<void> _handleTapAction(PdfTapAction action) async {
    if (action == PdfTapAction.toggleFullscreen) {
      ref.read(toggleReaderFullscreenProvider)();
      return;
    }
    if (_pageTurnInProgress.value) return;
    if (!widget.handle.isViewerReady) return;

    final direction = action == PdfTapAction.previousPage
        ? PdfPageSwipeDirection.previous
        : PdfPageSwipeDirection.next;

    final pagesCount = widget.handle.pagesCount;
    if (pagesCount == null || pagesCount < 1) return;

    final targetPage = PdfPageKeyboardPolicy.targetPage(
      currentPage: widget.handle.page,
      pagesCount: pagesCount,
      direction: direction,
    );
    if (targetPage == null) return;

    if (!ref.read(pdfReaderViewSettingsProvider).verticalScrollEnabled) {
      await _snapHorizontalToPage(
        targetPage,
        duration: _horizontalSnapDuration,
      );
      return;
    }

    await _navigateToPageWithLock(targetPage);
  }

  Future<void> _navigateToPageWithLock(int targetPage) async {
    if (_pageTurnInProgress.value) return;
    _pageTurnInProgress.value = true;
    try {
      // Só navega. Reaplicar o fit aqui (comportamento antigo) produzia dois
      // saltos por virada e, na última página, o `goTo` do fit era clampado
      // contra a borda do documento e deixava a viewport no rodapé
      // (auditoria P3/P6). O fit é aplicado na abertura e no toggle de
      // fullscreen, pela tela.
      await widget.navigateToPage(targetPage);
    } finally {
      if (mounted) {
        _pageTurnInProgress.value = false;
      }
    }
  }

  Widget _buildPdfContent() {
    final handle = widget.handle;
    final (verticalScrollEnabled, horizontalSwipeEnabled) = ref.watch(
      pdfReaderViewSettingsProvider.select(
        (s) => (s.verticalScrollEnabled, s.horizontalSwipeEnabled),
      ),
    );
    final effectiveFitMode = ref.watch(pdfReaderEffectiveFitModeProvider);
    // Important 1 (onda 4): spread só atua em rolagem vertical contínua
    // enquanto o fit efetivo não é `pageWidth`.
    final spreadActive = ref.watch(pdfReaderEffectiveSpreadEnabledProvider);
    final isWeb = ref.watch(platformCapabilitiesProvider).isWeb;

    final panAxis = !verticalScrollEnabled && !horizontalSwipeEnabled
        ? PanAxis.vertical
        : PanAxis.free;

    return LayoutBuilder(
      builder: (context, constraints) {
        _canvasWidth = constraints.maxWidth;
        final viewportAspect = constraints.maxHeight > 0
            ? constraints.maxWidth / constraints.maxHeight
            : 0.0;

        final PdfPageLayoutFunction? layoutPages;
        if (!verticalScrollEnabled) {
          layoutPages = (pages, params) => horizontalPdfPageLayout(
            pages,
            params,
            viewportWidth: constraints.maxWidth,
            viewportHeight: constraints.maxHeight,
            fitMode: effectiveFitMode,
          );
        } else if (spreadActive) {
          layoutPages = (pages, params) => spreadPageLayout(
            pages,
            params,
            viewportAspect: viewportAspect,
            fallback: defaultPdfPageLayout,
          );
        } else {
          layoutPages = null;
        }

        return Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: PdfViewer(
            handle.documentRef,
            key: ValueKey(handle),
            controller: handle.viewerController,
            params: buildPdfReaderViewerParams(
              isWeb: isWeb,
              scrollPhysics:
                  _cachedScrollPhysics ??
                  PdfViewerParams.getScrollPhysics(context),
              onViewerReady: (_, _) => handle.markViewerReady(),
              onPageChanged: _handleVisiblePageChanged,
              layoutPages: layoutPages,
              panAxis: panAxis,
              scrollHorizontallyByMouseWheel:
                  !verticalScrollEnabled && horizontalSwipeEnabled,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      pdfReaderViewSettingsProvider.select((s) => s.verticalScrollEnabled),
      (previous, next) {
        if (previous == null || previous == next) return;
        _scheduleRelayoutKeepingPage();
      },
    );
    ref.listen<PdfFitMode>(pdfReaderEffectiveFitModeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      if (!ref.read(pdfReaderViewSettingsProvider).verticalScrollEnabled) {
        _scheduleRelayoutKeepingPage();
      }
    });

    final handle = widget.handle;
    final pdfContent = _buildPdfContent();

    return ValueListenableBuilder<PdfReaderLoadingState>(
      valueListenable: handle.loadingState,
      child: pdfContent,
      builder: (context, loadingState, child) {
        return ValueListenableBuilder<int>(
          valueListenable: handle.pageListenable,
          child: child,
          builder: (context, currentPage, child) {
            return ValueListenableBuilder<bool>(
              valueListenable: _pageTurnInProgress,
              child: child,
              builder: (context, pageTurnInProgress, child) {
                return PdfReaderPageKeyHandler(
                  currentPage: currentPage,
                  pagesCount: handle.pagesCount ?? 0,
                  enabled: loadingState == PdfReaderLoadingState.success,
                  pageTurnInProgress: pageTurnInProgress,
                  onNavigateToPage: _navigateToPageWithLock,
                  child: child!,
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Evita agendar múltiplos reattach simultâneos.
@visibleForTesting
class PdfReattachGuard {
  var _scheduled = false;

  bool trySchedule() {
    if (_scheduled) return false;
    _scheduled = true;
    return true;
  }

  void complete() => _scheduled = false;
}
