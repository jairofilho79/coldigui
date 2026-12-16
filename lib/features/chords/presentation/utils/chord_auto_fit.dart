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

/// Alvo de um toque manual a−/A+ sobre o tamanho EFETIVO exibido.
///
/// Com o auto-fit ligado, o efetivo não depende do manual (`base`): um toque
/// que só mexesse na base mudaria a persistência sem mudar nada na tela — o
/// relato do usuário em paisagem ("não refletiu nada"). O toque manual parte
/// do efetivo e quem chama desliga o auto-fit, então o primeiro passo já é
/// visível e os seguintes seguem o caminho manual de sempre. Com o auto-fit
/// desligado, efetivo == base e o resultado é o passo manual de sempre.
double manualFontSizeAfterTap({
  required double efetivo,
  required bool isIncrease,
  double? manualMax,
}) => isIncrease
    ? ChordReaderFontSize.increase(efetivo, maxValue: manualMax)
    : ChordReaderFontSize.decrease(efetivo);
