import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Mede a altura renderizada de [text] garantindo [TextPainter.dispose]
/// imediato para evitar vazamento de objetos nativos `ui.Paragraph`.
double measureTextHeight(
  TextSpan text, {
  required double maxWidth,
  required TextScaler textScaler,
  TextDirection textDirection = TextDirection.ltr,
}) {
  final tp = TextPainter(
    text: text,
    textDirection: textDirection,
    textScaler: textScaler,
  );
  try {
    tp.layout(maxWidth: maxWidth);
    return tp.height;
  } finally {
    tp.dispose();
  }
}

/// Mede o [Size] de [text] garantindo [TextPainter.dispose] imediato.
Size measureTextSize(
  TextSpan text, {
  double maxWidth = double.infinity,
  required TextScaler textScaler,
  TextDirection textDirection = TextDirection.ltr,
}) {
  final tp = TextPainter(
    text: text,
    textDirection: textDirection,
    textScaler: textScaler,
  );
  try {
    tp.layout(maxWidth: maxWidth);
    return tp.size;
  } finally {
    tp.dispose();
  }
}

/// Mede largura, altura e número de linhas de [text] garantindo
/// [TextPainter.dispose] imediato.
({double width, double height, int lineCount}) measureTextMetrics(
  TextSpan text, {
  required double maxWidth,
  required TextScaler textScaler,
  TextDirection textDirection = TextDirection.ltr,
}) {
  final tp = TextPainter(
    text: text,
    textDirection: textDirection,
    textScaler: textScaler,
  );
  try {
    tp.layout(maxWidth: maxWidth);
    return (
      width: tp.width,
      height: tp.height,
      lineCount: math.max(1, tp.computeLineMetrics().length),
    );
  } finally {
    tp.dispose();
  }
}
