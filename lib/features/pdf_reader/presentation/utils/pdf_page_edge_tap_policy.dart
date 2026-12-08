import 'package:flutter/material.dart';

import '../../domain/entities/pdf_reader_preferences.dart';
import 'pdf_page_swipe_policy.dart';

/// Fração lateral de troca de página no modo [PdfPageTapMode.quarters] (25%).
const kPdfPageEdgeTapQuartersFraction = 0.25;

/// Fração lateral de troca de página no modo [PdfPageTapMode.halves] (50%).
const kPdfPageEdgeTapHalvesFraction = 0.50;

/// Início horizontal da região central (2/4) que alterna fullscreen no toque.
const kPdfCenterFullscreenStartFraction = 0.25;

/// Fim horizontal da região central (3/4) que alterna fullscreen no toque.
const kPdfCenterFullscreenEndFraction = 0.75;

/// Distância máxima (px) para considerar um toque estrito (sem pan/scroll).
const kPdfPageEdgeTapMaxMovement = 8.0;

/// Ação resultante de um toque estrito no canvas do leitor PDF.
enum PdfTapAction { previousPage, nextPage, toggleFullscreen }

/// Política de navegação por toque simples no canvas do leitor PDF (UC-11).
///
/// Suporta os 3 modos configuráveis de [PdfPageTapMode]:
/// - [PdfPageTapMode.disabled]: bordas livres; região central (2/4 e 3/4)
///   alterna modo fullscreen.
/// - [PdfPageTapMode.quarters]: 25% esquerda volta, região central (2/4 e 3/4)
///   alterna fullscreen, 25% direita avança.
/// - [PdfPageTapMode.halves]: 50% esquerda volta, 50% direita avança (não
///   alterna fullscreen ao toque).
///
/// Diferente do swipe, **não** aplica [PdfPageSwipePolicy.canGoToNextPage] /
/// [canGoToPreviousPage] — toque na zona ativa sempre troca de página, mesmo
/// com zoom/pan.
abstract final class PdfPageEdgeTapPolicy {
  /// Retorna a direção de troca para [localX] no canvas conforme [mode],
  /// ou `null` se desativado ou na faixa central.
  static PdfPageSwipeDirection? directionForDownPosition({
    required double localX,
    required double canvasWidth,
    required PdfPageTapMode mode,
  }) {
    if (canvasWidth <= 0) return null;

    switch (mode) {
      case PdfPageTapMode.disabled:
        return null;
      case PdfPageTapMode.quarters:
        final edgeWidth = canvasWidth * kPdfPageEdgeTapQuartersFraction;
        if (localX < edgeWidth) return PdfPageSwipeDirection.previous;
        if (localX > canvasWidth - edgeWidth) return PdfPageSwipeDirection.next;
        return null;
      case PdfPageTapMode.halves:
        final halfWidth = canvasWidth * kPdfPageEdgeTapHalvesFraction;
        return localX < halfWidth
            ? PdfPageSwipeDirection.previous
            : PdfPageSwipeDirection.next;
    }
  }

  /// Resolve a ação completa de toque simples em [localX] considerando o [mode].
  static PdfTapAction? actionForDownPosition({
    required double localX,
    required double canvasWidth,
    required PdfPageTapMode mode,
  }) {
    if (canvasWidth <= 0) return null;

    switch (mode) {
      case PdfPageTapMode.halves:
        final halfWidth = canvasWidth * kPdfPageEdgeTapHalvesFraction;
        return localX < halfWidth
            ? PdfTapAction.previousPage
            : PdfTapAction.nextPage;
      case PdfPageTapMode.quarters:
        final edgeWidth = canvasWidth * kPdfPageEdgeTapQuartersFraction;
        if (localX < edgeWidth) return PdfTapAction.previousPage;
        if (localX > canvasWidth - edgeWidth) return PdfTapAction.nextPage;
        return PdfTapAction.toggleFullscreen;
      case PdfPageTapMode.disabled:
        final centerStart = canvasWidth * kPdfCenterFullscreenStartFraction;
        final centerEnd = canvasWidth * kPdfCenterFullscreenEndFraction;
        if (localX >= centerStart && localX <= centerEnd) {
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
