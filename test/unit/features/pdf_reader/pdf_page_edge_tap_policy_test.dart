import 'package:coldigui/features/pdf_reader/domain/entities/pdf_reader_preferences.dart';
import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_page_edge_tap_policy.dart';
import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_page_swipe_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const canvasWidth = 400.0;

  group('PdfPageEdgeTapPolicy.directionForDownPosition — disabled', () {
    test('sempre retorna null em qualquer posição', () {
      for (final x in [10.0, 100.0, 200.0, 300.0, 390.0]) {
        expect(
          PdfPageEdgeTapPolicy.directionForDownPosition(
            localX: x,
            canvasWidth: canvasWidth,
            mode: PdfPageTapMode.disabled,
          ),
          isNull,
        );
      }
    });
  });

  group('PdfPageEdgeTapPolicy.directionForDownPosition — quarters (25/50/25)', () {
    const edgeWidth = canvasWidth * kPdfPageEdgeTapQuartersFraction; // 100

    test('dentro dos 25% esquerdos mapeia para previous', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: edgeWidth - 0.01,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.quarters,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('exatamente no limite de 25% retorna null (centro neutro)', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: edgeWidth,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.quarters,
        ),
        isNull,
      );
    });

    test('50% (centro) retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.5,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.quarters,
        ),
        isNull,
      );
    });

    test('exatamente no limite de 75% retorna null (centro neutro)', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth - edgeWidth,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.quarters,
        ),
        isNull,
      );
    });

    test('dentro dos 25% direitos mapeia para next', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth - edgeWidth + 0.01,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.quarters,
        ),
        PdfPageSwipeDirection.next,
      );
    });
  });

  group('PdfPageEdgeTapPolicy.directionForDownPosition — halves (50/50)', () {
    test('metade esquerda (< 50%) mapeia para previous', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.49,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.halves,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('metade direita (>= 50%) mapeia para next', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.50,
          canvasWidth: canvasWidth,
          mode: PdfPageTapMode.halves,
        ),
        PdfPageSwipeDirection.next,
      );
    });

    test('canvasWidth inválido retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: 10,
          canvasWidth: 0,
          mode: PdfPageTapMode.halves,
        ),
        isNull,
      );
    });
  });

  group('PdfPageEdgeTapPolicy.isStrictTap', () {
    test('(3, 2) é toque estrito', () {
      expect(PdfPageEdgeTapPolicy.isStrictTap(const Offset(3, 2)), isTrue);
    });

    test('(7, 0) é toque estrito', () {
      expect(PdfPageEdgeTapPolicy.isStrictTap(const Offset(7, 0)), isTrue);
    });

    test('(8, 0) não é toque estrito', () {
      expect(PdfPageEdgeTapPolicy.isStrictTap(const Offset(8, 0)), isFalse);
    });

    test('(0, 10) não é toque estrito', () {
      expect(PdfPageEdgeTapPolicy.isStrictTap(const Offset(0, 10)), isFalse);
    });

    test('Offset.zero é toque estrito', () {
      expect(PdfPageEdgeTapPolicy.isStrictTap(Offset.zero), isTrue);
    });
  });
}
