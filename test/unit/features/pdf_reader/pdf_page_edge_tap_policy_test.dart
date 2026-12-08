import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_page_edge_tap_policy.dart';
import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_page_swipe_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const canvasWidth = 500.0;
  const edgeWidth = canvasWidth * kPdfPageEdgeTapZoneFraction; // 100

  group('PdfPageEdgeTapPolicy.directionForDownPosition', () {
    test('10% da largura mapeia para previous', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.1,
          canvasWidth: canvasWidth,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('90% da largura mapeia para next', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.9,
          canvasWidth: canvasWidth,
        ),
        PdfPageSwipeDirection.next,
      );
    });

    test('50% da largura retorna null (centro)', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth * 0.5,
          canvasWidth: canvasWidth,
        ),
        isNull,
      );
    });

    test('exatamente no limite esquerdo (20%) retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: edgeWidth,
          canvasWidth: canvasWidth,
        ),
        isNull,
      );
    });

    test('justamente dentro da zona esquerda retorna previous', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: edgeWidth - 0.01,
          canvasWidth: canvasWidth,
        ),
        PdfPageSwipeDirection.previous,
      );
    });

    test('exatamente no limite direito (80%) retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth - edgeWidth,
          canvasWidth: canvasWidth,
        ),
        isNull,
      );
    });

    test('justamente dentro da zona direita retorna next', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: canvasWidth - edgeWidth + 0.01,
          canvasWidth: canvasWidth,
        ),
        PdfPageSwipeDirection.next,
      );
    });

    test('canvasWidth inválido retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.directionForDownPosition(
          localX: 10,
          canvasWidth: 0,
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

  group('PdfPageEdgeTapPolicy.actionForDownPosition', () {
    test('modo padrão: faixa central 2/4–3/4 (25% a 75%) retorna toggleFullscreen', () {
      for (final fraction in [0.25, 0.35, 0.5, 0.65, 0.75]) {
        expect(
          PdfPageEdgeTapPolicy.actionForDownPosition(
            localX: canvasWidth * fraction,
            canvasWidth: canvasWidth,
          ),
          PdfTapAction.toggleFullscreen,
          reason: 'fraction=$fraction deve alternar fullscreen',
        );
      }
    });

    test('modo padrão: faixa neutra entre borda (20%) e centro (25%) retorna null', () {
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.22,
          canvasWidth: canvasWidth,
        ),
        isNull,
      );
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.78,
          canvasWidth: canvasWidth,
        ),
        isNull,
      );
    });

    test('modo padrão: bordas (<20% e >80%) avançam/retrocedem página', () {
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.1,
          canvasWidth: canvasWidth,
        ),
        PdfTapAction.previousPage,
      );
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.9,
          canvasWidth: canvasWidth,
        ),
        PdfTapAction.nextPage,
      );
    });

    test('modo split50: centro 50% não alterna fullscreen e divide esquerda/direita', () {
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.45,
          canvasWidth: canvasWidth,
          mode: PdfTapZoneMode.split50,
        ),
        PdfTapAction.previousPage,
      );
      expect(
        PdfPageEdgeTapPolicy.actionForDownPosition(
          localX: canvasWidth * 0.55,
          canvasWidth: canvasWidth,
          mode: PdfTapZoneMode.split50,
        ),
        PdfTapAction.nextPage,
      );
    });
  });
}
