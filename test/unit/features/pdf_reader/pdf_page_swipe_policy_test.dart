import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_page_swipe_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PdfPageSwipePolicy.hasHorizontalPanRoom', () {
    test('sem pan quando página cabe na largura do viewport', () {
      expect(
        PdfPageSwipePolicy.hasHorizontalPanRoom(
          pageRect: const Rect.fromLTWH(10, 0, 200, 800),
          zoomRatio: 1.0,
          viewWidth: 400,
        ),
        isFalse,
      );
    });

    test('com pan quando página zoomada é mais larga que o viewport', () {
      expect(
        PdfPageSwipePolicy.hasHorizontalPanRoom(
          pageRect: const Rect.fromLTWH(10, 0, 500, 800),
          zoomRatio: 2.0,
          viewWidth: 400,
        ),
        isTrue,
      );
    });
  });

  group('PdfPageSwipePolicy.isAtHorizontalEdge', () {
    test('borda direita quando viewport encosta no fim da página', () {
      final transform = Matrix4.diagonal3Values(2, 2, 1)
        ..setTranslationRaw(-620, 0, 0);

      expect(
        PdfPageSwipePolicy.isAtHorizontalEdge(
          transform: transform,
          pageRect: const Rect.fromLTWH(10, 0, 500, 800),
          viewWidth: 400,
          trailingEdge: true,
        ),
        isTrue,
      );
    });

    test('não está na borda direita quando ainda há pan horizontal', () {
      final transform = Matrix4.diagonal3Values(2, 2, 1)
        ..setTranslationRaw(-100, 0, 0);

      expect(
        PdfPageSwipePolicy.isAtHorizontalEdge(
          transform: transform,
          pageRect: const Rect.fromLTWH(10, 0, 500, 800),
          viewWidth: 400,
          trailingEdge: true,
        ),
        isFalse,
      );
    });

    test('borda esquerda quando viewport encosta no início da página', () {
      final transform = Matrix4.diagonal3Values(2, 2, 1)
        ..setTranslationRaw(-20, 0, 0);

      expect(
        PdfPageSwipePolicy.isAtHorizontalEdge(
          transform: transform,
          pageRect: const Rect.fromLTWH(10, 0, 500, 800),
          viewWidth: 400,
          trailingEdge: false,
        ),
        isTrue,
      );
    });
  });

  group('PdfPageSwipePolicy.distanceThreshold', () {
    test('usa 20% da largura dentro do intervalo clampado', () {
      expect(PdfPageSwipePolicy.distanceThreshold(400), 80.0);
    });

    test('aplica piso mínimo em telas estreitas', () {
      expect(
        PdfPageSwipePolicy.distanceThreshold(180),
        kPdfPageSwipeMinDistance,
      );
    });

    test('aplica teto máximo em telas largas', () {
      expect(
        PdfPageSwipePolicy.distanceThreshold(1200),
        kPdfPageSwipeMaxDistance,
      );
    });
  });

  group('PdfPageSwipePolicy.resolveSwipe', () {
    test('avança página ao ultrapassar distância proporcional mesmo devagar', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-90, 8),
          velocityX: -50,
          viewportWidth: 400,
        ),
        PdfPageSwipeDirection.next,
      );
    });

    test('volta página ao ultrapassar distância proporcional para a direita', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(90, 5),
          velocityX: 40,
          viewportWidth: 400,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('avança por sensibilidade de velocidade com gesto curto ("com pressa")', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-24, 4),
          velocityX: -480,
          viewportWidth: 400,
        ),
        PdfPageSwipeDirection.next,
      );
    });

    test('volta por sensibilidade de velocidade com gesto curto', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(22, 3),
          velocityX: 520,
          viewportWidth: 400,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('retorna null (volta à página atual) abaixo da distância e velocidade', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-35, 4),
          velocityX: -120,
          viewportWidth: 400,
        ),
        isNull,
      );
    });

    test('retorna null quando velocidade aponta na direção oposta ao deslocamento', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-30, 2),
          velocityX: 600,
          viewportWidth: 400,
        ),
        isNull,
      );
    });

    test('retorna null para gesto vertical quando dominância estrita está ativa', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-60, 80),
          velocityX: -700,
          viewportWidth: 400,
          strictHorizontalDominance: true,
        ),
        isNull,
      );
    });

    test('aceita gesto levemente diagonal quando dominância estrita está desligada', () {
      expect(
        PdfPageSwipePolicy.resolveSwipe(
          totalDelta: const Offset(-90, 95),
          velocityX: -500,
          viewportWidth: 400,
          strictHorizontalDominance: false,
        ),
        PdfPageSwipeDirection.next,
      );
    });
  });

  group('PdfPageSwipePolicy.targetPageForSwipe (trava de página inteira)', () {
    test('avança exatamente uma página por swipe', () {
      expect(
        PdfPageSwipePolicy.targetPageForSwipe(
          originPage: 2,
          pagesCount: 10,
          direction: PdfPageSwipeDirection.next,
        ),
        3,
      );
    });

    test('volta exatamente uma página por swipe', () {
      expect(
        PdfPageSwipePolicy.targetPageForSwipe(
          originPage: 5,
          pagesCount: 10,
          direction: PdfPageSwipeDirection.previous,
        ),
        4,
      );
    });

    test('retorna null na última página ao tentar avançar', () {
      expect(
        PdfPageSwipePolicy.targetPageForSwipe(
          originPage: 10,
          pagesCount: 10,
          direction: PdfPageSwipeDirection.next,
        ),
        isNull,
      );
    });

    test('retorna null na primeira página ao tentar voltar', () {
      expect(
        PdfPageSwipePolicy.targetPageForSwipe(
          originPage: 1,
          pagesCount: 10,
          direction: PdfPageSwipeDirection.previous,
        ),
        isNull,
      );
    });
  });
}
