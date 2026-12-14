import 'dart:math' as math;

/// Faixa e passo do corpo da letra no leitor de cifras.
///
/// Abaixo de 12 a cifra fica ilegível em celular. O teto manual padrão é 28,
/// mas o auto-fit (`valorAutoFit`) pode elevá-lo no contexto vigente — ver
/// [manualMaxFor]. Valores manuais persistidos acima do teto padrão (ex.:
/// escolhidos numa coluna larga) não são truncados ao carregar.
abstract final class ChordReaderFontSize {
  static const double min = 12;

  /// Teto manual padrão quando não há auto-fit medido no contexto.
  static const double max = 28;
  static const double step = 2;
  static const double initial = 16;

  /// Teto manual vigente: `max(28, valorAutoFit)` (decisão 7.2 do PRD).
  static double manualMaxFor(double? valorAutoFit) =>
      math.max(max, valorAutoFit ?? max);

  /// Grampeia [size] na faixa suportada, sem passar de [maxValue] quando dado.
  static double clamp(double size, {double? maxValue}) =>
      size.clamp(min, math.max(min, maxValue ?? max)).toDouble();

  /// Grampeia apenas o piso — para valores persistidos que podem superar [max]
  /// por terem sido escolhidos com um teto dinâmico maior.
  static double clampStored(double size) => math.max(min, size);

  /// Próximo passo acima, limitado a [maxValue]; quem já está acima do teto
  /// vigente permanece (nunca trunca para baixo).
  static double increase(double size, {double? maxValue}) {
    final ceiling = math.max(min, maxValue ?? max);
    if (size >= ceiling) return size;
    return math.min(size + step, ceiling);
  }

  /// Próximo passo abaixo, ou o piso quando já está nele.
  static double decrease(double size) => math.max(min, size - step);

  static bool canIncrease(double size, {double? maxValue}) =>
      size < math.max(min, maxValue ?? max);

  static bool canDecrease(double size) => size > min;
}
