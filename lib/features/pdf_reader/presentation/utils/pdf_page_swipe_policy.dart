import 'package:flutter/material.dart';

import '../../data/models/pdf_reader_viewer_handle.dart';

/// Fração da largura do viewport usada como limiar de distância para troca de
/// página por swipe horizontal (20% — estilo leitores modernos).
const kPdfPageSwipeDistanceFraction = 0.20;

/// Limiar mínimo absoluto (px) de distância horizontal para troca por distância.
const kPdfPageSwipeMinDistance = 48.0;

/// Teto (px) do limiar de distância horizontal para telas largas/tablets.
const kPdfPageSwipeMaxDistance = 140.0;

/// Velocidade horizontal mínima (px/s) para trocar de página por flick rápido
/// ("com pressa"), mesmo sem atingir o limiar completo de distância.
const kPdfPageSwipeMinVelocity = 320.0;

/// Deslocamento horizontal mínimo (px) na mesma direção da velocidade para
/// confirmar um flick rápido sem disparar em micro-movimentos acidentais.
const kPdfPageSwipeMinVelocityDistance = 16.0;

/// Deslocamento mínimo (px) para travar o eixo do gesto (horizontal vs vertical).
const kPdfPageSwipeAxisLockSlop = 10.0;

/// Fator mínimo horizontal/vertical para distinguir swipe de scroll vertical
/// quando o scroll vertical contínuo também está ativo.
const kPdfPageSwipeHorizontalDominanceFactor = 1.2;

/// Fator horizontal/vertical mais permissivo quando apenas o swipe horizontal
/// está ativo (permite gestos levemente diagonais com uma mão).
const kPdfPageSwipeRelaxedHorizontalDominanceFactor = 0.85;

/// Tolerância em pixels para considerar o viewport encostado na borda da página.
const kPdfPageSwipeEdgeTolerance = 12.0;

/// Direção de troca de página reconhecida durante um swipe horizontal.
enum PdfPageSwipeDirection {
  /// Swipe direita→esquerda — avança para a próxima página.
  next,

  /// Swipe esquerda→direita — volta para a página anterior.
  previous,
}

/// Política inteligente de swipe horizontal com sensibilidade de velocidade e
/// trava de página inteira (avança ou volta no máximo 1 página por gesto, ou
/// retorna suavemente para a página atual).
abstract final class PdfPageSwipePolicy {
  /// Limiar de distância horizontal para [viewportWidth], clampado entre
  /// [kPdfPageSwipeMinDistance] e [kPdfPageSwipeMaxDistance].
  static double distanceThreshold(double viewportWidth) {
    if (viewportWidth <= 0) return kPdfPageSwipeMinDistance;
    return (viewportWidth * kPdfPageSwipeDistanceFraction).clamp(
      kPdfPageSwipeMinDistance,
      kPdfPageSwipeMaxDistance,
    );
  }

  /// Retorna `true` se um swipe direita→esquerda pode avançar para a próxima página.
  static bool canGoToNextPage(PdfViewportSnapshot snapshot) {
    return _canTurnPage(snapshot, trailingEdge: true);
  }

  /// Retorna `true` se um swipe esquerda→direita pode voltar à página anterior.
  static bool canGoToPreviousPage(PdfViewportSnapshot snapshot) {
    return _canTurnPage(snapshot, trailingEdge: false);
  }

  static bool _canTurnPage(
    PdfViewportSnapshot snapshot, {
    required bool trailingEdge,
  }) {
    final pageRect = snapshot.pageRect;

    final viewWidth = snapshot.viewWidth;
    if (!hasHorizontalPanRoom(
      pageRect: pageRect,
      zoomRatio: snapshot.zoomRatio,
      viewWidth: viewWidth,
    )) {
      return true;
    }

    return isAtHorizontalEdge(
      transform: snapshot.transform,
      pageRect: pageRect,
      viewWidth: viewWidth,
      trailingEdge: trailingEdge,
    );
  }

  /// Indica se a página atual é mais larga que o viewport (pan horizontal possível).
  static bool hasHorizontalPanRoom({
    required Rect pageRect,
    required double zoomRatio,
    required double viewWidth,
  }) {
    return pageRect.width * zoomRatio > viewWidth + kPdfPageSwipeEdgeTolerance;
  }

  /// Verifica se o viewport está encostado na borda esquerda ou direita da página.
  @visibleForTesting
  static bool isAtHorizontalEdge({
    required Matrix4 transform,
    required Rect pageRect,
    required double viewWidth,
    required bool trailingEdge,
  }) {
    final zoomRatio = transform.row0[0];
    final viewLeft = -transform.row0[3];
    final viewRight = viewLeft + viewWidth;

    final pageLeft = pageRect.left * zoomRatio;
    final pageRight = pageRect.right * zoomRatio;

    if (trailingEdge) {
      return viewRight >= pageRight - kPdfPageSwipeEdgeTolerance;
    }
    return viewLeft <= pageLeft + kPdfPageSwipeEdgeTolerance;
  }

  /// Indica se [delta] é predominantemente horizontal considerando
  /// [strictHorizontalDominance] (`true` quando scroll vertical está ativo).
  static bool isPredominantlyHorizontal(
    Offset delta, {
    bool strictHorizontalDominance = true,
  }) {
    final factor = strictHorizontalDominance
        ? kPdfPageSwipeHorizontalDominanceFactor
        : kPdfPageSwipeRelaxedHorizontalDominanceFactor;
    return delta.dx.abs() > delta.dy.abs() * factor;
  }

  /// Avalia se o swipe encerrado deve avançar, voltar ou retornar à página atual.
  ///
  /// - **Distância**: `|dx| >= distanceThreshold(viewportWidth)`.
  /// - **Velocidade (flick rápido)**: `|velocityX| >= kPdfPageSwipeMinVelocity`,
  ///   mesmo sinal de `dx`, e `|dx| >= kPdfPageSwipeMinVelocityDistance`.
  /// - Caso contrário retorna `null` (snap back para a página atual).
  static PdfPageSwipeDirection? resolveSwipe({
    required Offset totalDelta,
    required double velocityX,
    required double viewportWidth,
    bool strictHorizontalDominance = true,
  }) {
    final dx = totalDelta.dx;
    if (dx.abs() < kPdfPageSwipeMinVelocityDistance) return null;
    if (!isPredominantlyHorizontal(
      totalDelta,
      strictHorizontalDominance: strictHorizontalDominance,
    )) {
      return null;
    }

    final direction = dx < 0
        ? PdfPageSwipeDirection.next
        : PdfPageSwipeDirection.previous;

    final threshold = distanceThreshold(viewportWidth);
    if (dx.abs() >= threshold) return direction;

    final sameDirectionVelocity =
        velocityX != 0 && (velocityX < 0) == (dx < 0);
    if (sameDirectionVelocity &&
        velocityX.abs() >= kPdfPageSwipeMinVelocity) {
      return direction;
    }

    return null;
  }

  /// Calcula a página destino com **trava de página inteira**: sempre no máximo
  /// ±1 página a partir de [originPage] (nunca pula múltiplas páginas em um
  /// único swipe). Retorna `null` fora do intervalo `1..pagesCount`.
  static int? targetPageForSwipe({
    required int originPage,
    required int pagesCount,
    required PdfPageSwipeDirection direction,
  }) {
    if (pagesCount < 1) return null;
    final clampedOrigin = originPage.clamp(1, pagesCount);
    final target = direction == PdfPageSwipeDirection.next
        ? clampedOrigin + 1
        : clampedOrigin - 1;
    if (target < 1 || target > pagesCount) return null;
    return target;
  }
}
