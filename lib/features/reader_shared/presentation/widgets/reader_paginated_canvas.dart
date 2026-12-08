import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app_shell/presentation/widgets/app_shortcuts.dart';
import '../../../pdf_reader/presentation/providers/pdf_reader_view_settings_provider.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_edge_tap_policy.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_keyboard_policy.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_swipe_policy.dart';
import '../../../pdf_reader/presentation/widgets/pdf_reader_pdf_view.dart';

/// Mapeia eventos de teclado/pedaleira Bluetooth em modo paginado usando a
/// mesma política do leitor de PDF ([PdfPageKeyboardPolicy]).
KeyEventResult handleReaderPaginatedKeyEvent({
  required KeyEvent event,
  required int currentPage,
  required int totalPages,
  required ValueChanged<int> onNavigateToPage,
  required VoidCallback onPreviousLouvor,
  required VoidCallback onNextLouvor,
  required VoidCallback onOpenGoToPage,
}) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;

  final keyboard = HardwareKeyboard.instance;
  final action = PdfPageKeyboardPolicy.actionForKey(
    key: event.logicalKey,
    isFirstPage: currentPage <= 1,
    isLastPage: totalPages >= 1 && currentPage >= totalPages,
    isControlPressed: keyboard.isControlPressed,
    isMetaPressed: keyboard.isMetaPressed,
    isShiftPressed: keyboard.isShiftPressed,
  );

  switch (action) {
    case PdfKeyAction.none:
    case PdfKeyAction.toggleFit:
      return KeyEventResult.ignored;
    case PdfKeyAction.nextPage:
      if (currentPage < totalPages) onNavigateToPage(currentPage + 1);
      return KeyEventResult.handled;
    case PdfKeyAction.previousPage:
      if (currentPage > 1) onNavigateToPage(currentPage - 1);
      return KeyEventResult.handled;
    case PdfKeyAction.firstPage:
      if (totalPages >= 1) onNavigateToPage(1);
      return KeyEventResult.handled;
    case PdfKeyAction.lastPage:
      if (totalPages >= 1) onNavigateToPage(totalPages);
      return KeyEventResult.handled;
    case PdfKeyAction.nextLouvor:
      onNextLouvor();
      return KeyEventResult.handled;
    case PdfKeyAction.previousLouvor:
      onPreviousLouvor();
      return KeyEventResult.handled;
    case PdfKeyAction.goToPage:
      if (keyboardFocusIsInsideTextField()) return KeyEventResult.ignored;
      if (totalPages > 1) onOpenGoToPage();
      return KeyEventResult.handled;
  }
}

/// Área paginada com a mesma navegação por toque nas bordas (20%/20% ou
/// 50%/50%) e swipe horizontal do leitor de PDF.
class ReaderPaginatedCanvas extends ConsumerStatefulWidget {
  const ReaderPaginatedCanvas({
    required this.currentPage,
    required this.totalPages,
    required this.onNavigateToPage,
    required this.child,
    this.onToggleFullscreen,
    this.allowCenterFullscreenTap = true,
    this.interceptEdgeTapsAboveChildren = false,
    super.key,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onNavigateToPage;
  final VoidCallback? onToggleFullscreen;

  /// Em Gestos, os cartões centrais abrem o Modo Foco, então o toque no centro
  /// não alterna tela cheia por cima dos cartões.
  final bool allowCenterFullscreenTap;

  /// Quando `true` (ex.: Gestos), as faixas laterais bloqueiam `InkWell` dos
  /// cartões abaixo para que tocar nos 20% externos vire página em vez de abrir
  /// o cartão.
  final bool interceptEdgeTapsAboveChildren;

  final Widget child;

  @override
  ConsumerState<ReaderPaginatedCanvas> createState() =>
      _ReaderPaginatedCanvasState();
}

class _ReaderPaginatedCanvasState extends ConsumerState<ReaderPaginatedCanvas> {
  int _activePointers = 0;
  int? _trackingPointer;
  int? _pageAtPointerDown;
  Offset? _pointerDownLocalPosition;
  Offset _accumulatedDelta = Offset.zero;
  PdfPageSwipeDirection? _swipeFeedbackDirection;
  bool _hapticTriggeredForSwipe = false;

  void _resetTracking() {
    final hadFeedback = _swipeFeedbackDirection != null;
    _trackingPointer = null;
    _pageAtPointerDown = null;
    _pointerDownLocalPosition = null;
    _accumulatedDelta = Offset.zero;
    _swipeFeedbackDirection = null;
    _hapticTriggeredForSwipe = false;
    if (hadFeedback && mounted) {
      setState(() {});
    }
  }

  void _updateSwipeFeedback() {
    if (_trackingPointer == null) return;
    final direction = PdfPageSwipePolicy.activeHorizontalSwipe(
      _accumulatedDelta,
    );
    final filtered = switch (direction) {
      PdfPageSwipeDirection.next =>
        widget.currentPage < widget.totalPages ? direction : null,
      PdfPageSwipeDirection.previous => widget.currentPage > 1 ? direction : null,
      null => null,
    };
    if (filtered == _swipeFeedbackDirection) return;

    final shouldHaptic = filtered != null && !_hapticTriggeredForSwipe;
    setState(() {
      _swipeFeedbackDirection = filtered;
      if (shouldHaptic) _hapticTriggeredForSwipe = true;
    });
    if (shouldHaptic) {
      HapticFeedback.lightImpact();
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    _activePointers++;
    if (_activePointers == 1) {
      _trackingPointer = event.pointer;
      _pageAtPointerDown = widget.currentPage;
      _pointerDownLocalPosition = event.localPosition;
      _accumulatedDelta = Offset.zero;
      _swipeFeedbackDirection = null;
      _hapticTriggeredForSwipe = false;
    } else {
      _resetTracking();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_trackingPointer != event.pointer) return;
    _accumulatedDelta += event.delta;
    _updateSwipeFeedback();
  }

  void _onPointerUp(PointerUpEvent event, double canvasWidth) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_trackingPointer != event.pointer) return;

    final pageAtDown = _pageAtPointerDown;
    final downPos = _pointerDownLocalPosition;
    final totalDelta = _accumulatedDelta;
    _resetTracking();

    if (pageAtDown != null && PdfPageSwipePolicy.isHorizontalSwipe(totalDelta)) {
      final target = totalDelta.dx < 0 ? pageAtDown + 1 : pageAtDown - 1;
      if (target >= 1 && target <= widget.totalPages) {
        widget.onNavigateToPage(target);
      }
      return;
    }

    if (widget.interceptEdgeTapsAboveChildren) return;
    if (downPos == null || !PdfPageEdgeTapPolicy.isStrictTap(totalDelta)) {
      return;
    }
    _triggerTapAction(downPos.dx, canvasWidth);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_trackingPointer == event.pointer) {
      _resetTracking();
    }
  }

  void _triggerTapAction(double localX, double canvasWidth) {
    final action = PdfPageEdgeTapPolicy.actionForDownPosition(
      localX: localX,
      canvasWidth: canvasWidth,
      mode: ref.read(pdfTapZoneModeProvider),
    );
    if (action == null) return;
    switch (action) {
      case PdfTapAction.previousPage:
        if (widget.currentPage > 1) {
          widget.onNavigateToPage(widget.currentPage - 1);
        }
      case PdfTapAction.nextPage:
        if (widget.currentPage < widget.totalPages) {
          widget.onNavigateToPage(widget.currentPage + 1);
        }
      case PdfTapAction.toggleFullscreen:
        if (widget.allowCenterFullscreenTap) {
          widget.onToggleFullscreen?.call();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tapMode = ref.watch(pdfTapZoneModeProvider);
    final edgeFraction = tapMode == PdfTapZoneMode.split50
        ? 0.5
        : kPdfPageEdgeTapZoneFraction;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final edgeWidth = width * edgeFraction;

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: (e) => _onPointerUp(e, width),
          onPointerCancel: _onPointerCancel,
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              if (widget.interceptEdgeTapsAboveChildren && edgeWidth > 0) ...[
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: edgeWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.currentPage > 1
                        ? () => widget.onNavigateToPage(widget.currentPage - 1)
                        : null,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: edgeWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.currentPage < widget.totalPages
                        ? () => widget.onNavigateToPage(widget.currentPage + 1)
                        : null,
                  ),
                ),
              ],
              if (_swipeFeedbackDirection != null)
                IgnorePointer(
                  child: PdfHorizontalSwipeIndicator(
                    direction: _swipeFeedbackDirection!,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
