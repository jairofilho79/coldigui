import 'package:coldigui/features/pdf_reader/domain/entities/pdf_reader_preferences.dart';
import 'package:coldigui/features/pdf_reader/presentation/utils/pdf_horizontal_page_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

class _FakePdfPage extends Fake implements PdfPage {
  _FakePdfPage({this.width = 612, this.height = 792});

  @override
  final double width;

  @override
  final double height;
}

List<PdfPage> _pages(int count, {double width = 612, double height = 792}) =>
    List.generate(count, (_) => _FakePdfPage(width: width, height: height));

void main() {
  const params = PdfViewerParams(margin: 8.0);

  test('lista vazia devolve layout vazio', () {
    final layout = horizontalPdfPageLayout(
      const [],
      params,
      viewportWidth: 400,
      viewportHeight: 600,
      fitMode: PdfFitMode.pageFit,
    );

    expect(layout.pageLayouts, isEmpty);
    expect(layout.documentSize, Size.zero);
  });

  test('dispõe páginas lado a lado com altura de apenas uma página', () {
    final pages = _pages(3);
    final layout = horizontalPdfPageLayout(
      pages,
      params,
      viewportWidth: 400,
      viewportHeight: 600,
      fitMode: PdfFitMode.pageWidth,
    );

    expect(layout.pageLayouts, hasLength(3));
    expect(layout.documentSize.height, pages.first.height + 16.0);
    expect(layout.pageLayouts[0].top, layout.pageLayouts[1].top);
    expect(layout.pageLayouts[1].left, greaterThan(layout.pageLayouts[0].right));
    expect(layout.pageLayouts[2].left, greaterThan(layout.pageLayouts[1].right));
  });

  test('no pageFit reserva slot com largura mínima do viewport em telas largas', () {
    final pages = _pages(2); // 612 x 792
    final layout = horizontalPdfPageLayout(
      pages,
      params,
      viewportWidth: 1200,
      viewportHeight: 600,
      fitMode: PdfFitMode.pageFit,
    );

    final fitScale = (600 - 16.0) / pages.first.height;
    final expectedSlotWidth = 1200 / fitScale;

    expect(layout.documentSize.width, closeTo(expectedSlotWidth * 2, 0.01));
    expect(
      layout.pageLayouts[1].left - layout.pageLayouts[0].left,
      closeTo(expectedSlotWidth, 0.01),
    );
  });
}
