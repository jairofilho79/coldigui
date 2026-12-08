import 'package:flutter/material.dart';

import 'pdf_page_swipe_policy.dart';

/// Fração da largura do canvas reservada para toque de troca de página (1/5).
const kPdfPageEdgeTapZoneFraction = 0.2;

/// Limites da região central (`2/4` e `3/4` da largura) que alternam tela cheia
/// no modo padrão de toque do leitor PDF.
const kPdfCenterFullscreenStartFraction = 0.25;
const kPdfCenterFullscreenEndFraction = 0.75;

/// Distância máxima (px) para considerar um toque estrito nas bordas/centro.
const kPdfPageEdgeTapMaxMovement = 8.0;

/// Modo das zonas de toque horizontal no leitor PDF.
enum PdfTapZoneMode {
  /// Bordas (20% cada) navegam página; região central (`2/4` e `3/4`) alterna
  /// tela cheia.
  edgeAndCenterFullscreen,

  /// Modo dividido 50%-50%: metade esquerda volta página, metade direita avança.
  /// Neste modo o toque central não alterna tela cheia.
  split50,
}

/// Ação resolvida para um toque estrito no canvas do leitor PDF.
enum PdfTapAction { previousPage, nextPage, toggleFullscreen }

/// Política de navegação e fullscreen por toque no canvas do leitor PDF (UC-11).
abstract final class PdfPageEdgeTapPolicy {
  /// Retorna a direção de troca para [localX] no canvas, ou `null` se no centro.
  static PdfPageSwipeDirection? directionForDownPosition({
    required double localX,
    required double canvasWidth,
  }) {
    if (canvasWidth <= 0) return null;

    final edgeWidth = canvasWidth * kPdfPageEdgeTapZoneFraction;
    if (localX < edgeWidth) return PdfPageSwipeDirection.previous;
    if (localX > canvasWidth - edgeWidth) return PdfPageSwipeDirection.next;
    return null;
  }

  /// Resolve a ação de toque para [localX] considerando [mode].
  static PdfTapAction? actionForDownPosition({
    required double localX,
    required double canvasWidth,
    PdfTapZoneMode mode = PdfTapZoneMode.edgeAndCenterFullscreen,
  }) {
    if (canvasWidth <= 0) return null;

    final ratio = localX / canvasWidth;
    switch (mode) {
      case PdfTapZoneMode.split50:
        return ratio < 0.5
            ? PdfTapAction.previousPage
            : PdfTapAction.nextPage;
      case PdfTapZoneMode.edgeAndCenterFullscreen:
        if (ratio < kPdfPageEdgeTapZoneFraction) {
          return PdfTapAction.previousPage;
        }
        if (ratio > 1.0 - kPdfPageEdgeTapZoneFraction) {
          return PdfTapAction.nextPage;
        }
        if (ratio >= kPdfCenterFullscreenStartFraction &&
            ratio <= kPdfCenterFullscreenEndFraction) {
          return PdfTapAction.toggleFullscreen;
        }
        return null;
    }
  }

  /// Retorna `true` se [totalDelta] configura um toque estrito (sem pan/scroll).
  static bool isStrictTap(Offset totalDelta) {
    return totalDelta.distance < kPdfPageEdgeTapMaxMovement;
  }
}
