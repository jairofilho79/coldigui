import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app_shell/presentation/widgets/app_shortcuts.dart';
import '../../../pdf_reader/domain/entities/pdf_reader_preferences.dart';
import '../../../pdf_reader/presentation/providers/pdf_reader_view_settings_provider.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_edge_tap_policy.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_keyboard_policy.dart';
import '../../../pdf_reader/presentation/utils/pdf_page_swipe_policy.dart';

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

/// Área paginada com a mesma navegação por toque nas bordas (25%/25% ou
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
    this.animateTransitions = false,
    this.transitionKey,
    this.transitionSlideDistance,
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
  /// cartões abaixo para que tocar nos 25% externos vire página em vez de abrir
  /// o cartão.
  final bool interceptEdgeTapsAboveChildren;

  final Widget child;

  /// Quando `true`, troca de [currentPage]/[transitionKey] anima um slide
  /// horizontal no espírito do swipe do leitor de PDF (direção segue o
  /// avanço/retrocesso). Desligado mantém a troca instantânea histórica.
  final bool animateTransitions;

  /// Identidade da unidade exibida; mudou, o conteúdo desliza. Se `null`,
  /// a mudança de [currentPage] é o sinal.
  final Key? transitionKey;

  /// Distância do slide em px (ex.: um passo de coluna no modo coluna do
  /// leitor de cifras). `null` desliza a largura inteira da área.
  final double? transitionSlideDistance;

  @override
  ConsumerState<ReaderPaginatedCanvas> createState() =>
      _ReaderPaginatedCanvasState();
}

class _ReaderPaginatedCanvasState extends ConsumerState<ReaderPaginatedCanvas>
    with SingleTickerProviderStateMixin {
  int _activePointers = 0;
  int? _trackingPointer;
  int? _pageAtPointerDown;
  Offset _accumulatedDelta = Offset.zero;
  VelocityTracker? _velocityTracker;
  PdfPageSwipeDirection? _swipeFeedbackDirection;
  bool _hapticTriggeredForSwipe = false;

  late final AnimationController _transitionController;
  Widget? _outgoingChild;
  Widget? _incomingChild;
  int _transitionDirection = 1;

  @override
  void initState() {
    super.initState();
    _transitionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 280),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _outgoingChild != null) {
            setState(() => _outgoingChild = null);
          }
        });
    _incomingChild = _wrapTransitionChild(widget.child, widget.transitionKey);
  }

  @override
  void dispose() {
    _transitionController.dispose();
    super.dispose();
  }

  Widget _wrapTransitionChild(Widget child, Key? key) =>
      KeyedSubtree(key: key, child: child);

  @override
  void didUpdateWidget(covariant ReaderPaginatedCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animateTransitions) {
      _incomingChild = _wrapTransitionChild(widget.child, widget.transitionKey);
      _outgoingChild = null;
      return;
    }
    final changed = widget.transitionKey != null
        ? widget.transitionKey != oldWidget.transitionKey
        : widget.currentPage != oldWidget.currentPage;
    if (!changed) {
      // Mesma unidade: só atualiza o conteúdo que está em tela.
      _incomingChild = _wrapTransitionChild(widget.child, widget.transitionKey);
      return;
    }
    final target = _wrapTransitionChild(widget.child, widget.transitionKey);
    if (MediaQuery.disableAnimationsOf(context)) {
      _incomingChild = target;
      _outgoingChild = null;
      _transitionController.stop();
      _transitionController.value = 0;
      return;
    }
    // Toques repetidos no meio da animação redirecionam para a nova unidade
    // alvo (a que vinha entrando vira a que sai) — nada entra em fila.
    _transitionDirection = widget.currentPage >= oldWidget.currentPage ? 1 : -1;
    _outgoingChild =
        _incomingChild ??
        _wrapTransitionChild(oldWidget.child, oldWidget.transitionKey);
    _incomingChild = target;
    _transitionController.forward(from: 0);
  }

  void _resetTracking() {
    final hadFeedback = _swipeFeedbackDirection != null;
    _trackingPointer = null;
    _pageAtPointerDown = null;
    _accumulatedDelta = Offset.zero;
    _velocityTracker = null;
    _swipeFeedbackDirection = null;
    _hapticTriggeredForSwipe = false;
    if (hadFeedback && mounted) {
      setState(() {});
    }
  }

  void _updateSwipeFeedback() {
    if (_trackingPointer == null) return;
    PdfPageSwipeDirection? direction;
    if (_accumulatedDelta.dx.abs() >= kPdfPageSwipeMinDistance &&
        PdfPageSwipePolicy.isPredominantlyHorizontal(
          _accumulatedDelta,
          strictHorizontalDominance: false,
        )) {
      direction = _accumulatedDelta.dx < 0
          ? PdfPageSwipeDirection.next
          : PdfPageSwipeDirection.previous;
    }
    final filtered = switch (direction) {
      PdfPageSwipeDirection.next =>
        widget.currentPage < widget.totalPages ? direction : null,
      PdfPageSwipeDirection.previous =>
        widget.currentPage > 1 ? direction : null,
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
      _accumulatedDelta = Offset.zero;
      _velocityTracker = VelocityTracker.withKind(event.kind)
        ..addPosition(event.timeStamp, event.position);
      _swipeFeedbackDirection = null;
      _hapticTriggeredForSwipe = false;
    } else {
      _resetTracking();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_trackingPointer != event.pointer) return;
    _accumulatedDelta += event.delta;
    _velocityTracker?.addPosition(event.timeStamp, event.position);
    _updateSwipeFeedback();
  }

  void _onPointerUp(PointerUpEvent event, double canvasWidth) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_trackingPointer != event.pointer) return;

    final pageAtDown = _pageAtPointerDown;
    final totalDelta = _accumulatedDelta;
    final velocityX = _velocityTracker?.getVelocity().pixelsPerSecond.dx ?? 0.0;
    _resetTracking();

    if (pageAtDown != null) {
      final swipeDirection = PdfPageSwipePolicy.resolveSwipe(
        totalDelta: totalDelta,
        velocityX: velocityX,
        viewportWidth: canvasWidth,
        strictHorizontalDominance: false,
      );
      if (swipeDirection != null) {
        final target = PdfPageSwipePolicy.targetPageForSwipe(
          originPage: pageAtDown,
          pagesCount: widget.totalPages,
          direction: swipeDirection,
        );
        if (target != null) {
          widget.onNavigateToPage(target);
        }
        return;
      }
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _activePointers = (_activePointers - 1).clamp(0, 10);
    if (_trackingPointer == event.pointer) {
      _resetTracking();
    }
  }

  void _triggerTapAction(double localX, double canvasWidth) {
    final tapMode = ref.read(pdfReaderViewSettingsProvider).tapNavigationMode;
    final effectiveMode = tapMode == PdfPageTapMode.halves
        ? PdfPageTapMode.halves
        : PdfPageTapMode.quarters;
    final direction = PdfPageEdgeTapPolicy.directionForDownPosition(
      localX: localX,
      canvasWidth: canvasWidth,
      mode: effectiveMode,
    );
    switch (direction) {
      case PdfPageSwipeDirection.previous:
        if (widget.currentPage > 1) {
          widget.onNavigateToPage(widget.currentPage - 1);
        }
      case PdfPageSwipeDirection.next:
        if (widget.currentPage < widget.totalPages) {
          widget.onNavigateToPage(widget.currentPage + 1);
        }
      case null:
        if (widget.allowCenterFullscreenTap) {
          widget.onToggleFullscreen?.call();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tapMode = ref.watch(
      pdfReaderViewSettingsProvider.select((s) => s.tapNavigationMode),
    );
    final edgeFraction = tapMode == PdfPageTapMode.halves
        ? 0.5
        : kPdfPageEdgeTapQuartersFraction;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final edgeWidth = width * edgeFraction;

        Widget buildBody(Widget content) {
          final childWithRepaint = RepaintBoundary(child: content);
          return widget.interceptEdgeTapsAboveChildren
              ? childWithRepaint
              : GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (details) =>
                      _triggerTapAction(details.localPosition.dx, width),
                  child: childWithRepaint,
                );
        }

        final incoming = widget.animateTransitions
            ? (_incomingChild ??
                  _wrapTransitionChild(widget.child, widget.transitionKey))
            : widget.child;
        final outgoing = _outgoingChild;
        final Widget body;
        if (widget.animateTransitions && outgoing != null) {
          body = AnimatedBuilder(
            animation: _transitionController,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_transitionController.value);
              final distance = widget.transitionSlideDistance ?? width;
              final dir = _transitionDirection.toDouble();
              return IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(-dir * distance * t, 0),
                        child: buildBody(outgoing),
                      ),
                    ),
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(dir * distance * (1 - t), 0),
                        child: buildBody(incoming),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        } else {
          body = buildBody(incoming);
        }

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: (e) => _onPointerUp(e, width),
          onPointerCancel: _onPointerCancel,
          child: Stack(
            fit: StackFit.expand,
            children: [
              body,
              if (widget.interceptEdgeTapsAboveChildren && edgeWidth > 0) ...[
                if (widget.currentPage > 1)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: edgeWidth,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          widget.onNavigateToPage(widget.currentPage - 1),
                    ),
                  ),
                if (widget.currentPage < widget.totalPages)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: edgeWidth,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          widget.onNavigateToPage(widget.currentPage + 1),
                    ),
                  ),
              ],
              if (_swipeFeedbackDirection != null)
                IgnorePointer(
                  child: _SwipeDirectionBadge(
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

class _SwipeDirectionBadge extends StatelessWidget {
  const _SwipeDirectionBadge({required this.direction});

  final PdfPageSwipeDirection direction;

  @override
  Widget build(BuildContext context) {
    final isNext = direction == PdfPageSwipeDirection.next;
    return Align(
      alignment: isNext ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              isNext ? Icons.chevron_right : Icons.chevron_left,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
