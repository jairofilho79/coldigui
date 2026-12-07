import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../domain/entities/pdf_reader_preferences.dart';

/// Layout horizontal paginado — uma página por slot horizontal.
///
/// Usado quando a rolagem vertical contínua está desativada:
/// - Na vertical há apenas a altura de uma página (`maxHeight`), permitindo
///   pan vertical interno em `pageWidth`/zoom sem nunca vazar para a página
///   seguinte ou anterior.
/// - No modo `pageFit`, cada página recebe um slot com largura mínima igual à
///   largura do viewport na escala de encaixe, evitando que a página vizinha
///   apareça na lateral em telas largas e garantindo transição horizontal
///   limpa estilo `PageView`.
PdfPageLayout horizontalPdfPageLayout(
  List<PdfPage> pages,
  PdfViewerParams params, {
  required double viewportWidth,
  required double viewportHeight,
  required PdfFitMode fitMode,
}) {
  final margin = params.margin;
  if (pages.isEmpty) {
    return PdfPageLayout(pageLayouts: const [], documentSize: Size.zero);
  }

  final maxPageHeight = pages.fold(0.0, (h, page) => math.max(h, page.height));
  final documentHeight = maxPageHeight + margin * 2;

  final pageLayouts = <Rect>[];
  var cursorX = 0.0;

  for (final page in pages) {
    final slotWidth = _slotWidthForPage(
      page: page,
      margin: margin,
      viewportWidth: viewportWidth,
      viewportHeight: viewportHeight,
      fitMode: fitMode,
    );
    final left = cursorX + (slotWidth - page.width) / 2;
    final top = (documentHeight - page.height) / 2;
    pageLayouts.add(Rect.fromLTWH(left, top, page.width, page.height));
    cursorX += slotWidth;
  }

  return PdfPageLayout(
    pageLayouts: pageLayouts,
    documentSize: Size(cursorX, documentHeight),
  );
}

double _slotWidthForPage({
  required PdfPage page,
  required double margin,
  required double viewportWidth,
  required double viewportHeight,
  required PdfFitMode fitMode,
}) {
  final minSlotWidth = page.width + margin * 2;
  if (fitMode != PdfFitMode.pageFit ||
      viewportWidth <= 0 ||
      viewportHeight <= 0 ||
      page.height <= 0) {
    return minSlotWidth;
  }

  final availableHeight = viewportHeight - margin * 2;
  if (availableHeight <= 0) return minSlotWidth;

  final fitScale = availableHeight / page.height;
  if (fitScale <= 0) return minSlotWidth;

  final viewportWidthInDoc = viewportWidth / fitScale;
  return math.max(minSlotWidth, viewportWidthInDoc);
}
