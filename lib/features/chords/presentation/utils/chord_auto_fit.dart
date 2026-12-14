import 'dart:math' as math;

import '../../domain/entities/chord_reader_font_size.dart';

/// Tamanho efetivamente renderizado no leitor de cifras.
///
/// Com o auto-fit ligado, o [valorAutoFit] manda nos dois sentidos:
/// pode passar de 28 sem teto e pode ficar abaixo do manual [base] quando
/// a coluna é estreita demais para a maior frase — respeitando apenas o
/// piso de legibilidade ([ChordReaderFontSize.min]).
double effectiveChordFontSize({
  required double base,
  required double? valorAutoFit,
  required bool autoFitEnabled,
}) {
  if (!autoFitEnabled || valorAutoFit == null) return base;
  return math.max(ChordReaderFontSize.min, valorAutoFit);
}

/// Teto dos botões manuais a−/A+ no contexto vigente: `max(28, valorAutoFit)`.
double chordManualMaxFontSize(double? valorAutoFit) =>
    ChordReaderFontSize.manualMaxFor(valorAutoFit);
