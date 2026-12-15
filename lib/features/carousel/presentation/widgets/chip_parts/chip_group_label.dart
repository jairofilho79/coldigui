import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/domain/utils/praise_tag_tone.dart';
import 'package:coldigui/features/catalog/presentation/widgets/praise_tag_pill.dart';
import 'package:flutter/material.dart';

/// Etiqueta do gomo do amendoim — o que diferencia aquela versão do grupo
/// (spec louvores-agrupados §5, §6.2). Corta com «…» em [textWidthLimit],
/// que o chip calcula com [maxTextWidthFor]. Quando o rótulo (ou
/// [toneSource]) pertence a uma das 5 tags pai, a etiqueta ganha a placa
/// traseira na cor canônica ([PraiseTagPill], modo compacto sobre o vinho
/// escuro da barra); as demais mantêm o dourado neutro atual.
class ChipGroupLabel extends StatelessWidget {
  const ChipGroupLabel({
    required this.label,
    this.toneSource,
    this.textWidthLimit = maxTextWidth,
    super.key,
  });

  final String label;

  /// Tag de origem do tom quando [label] está abreviado.
  final String? toneSource;

  /// Largura máxima do texto (sem o padding/borda da pílula).
  final double textWidthLimit;

  /// Teto da largura do texto — o valor do mock (cartão de 358).
  static const maxTextWidth = 128.0;

  /// Piso: abaixo disso a etiqueta vira só «…» e deixa de dizer algo.
  static const minTextWidth = 64.0;

  /// Fração da linha de conteúdo que a etiqueta pode ocupar.
  static const widthFraction = 0.4;

  /// Largura máxima do texto para uma linha de conteúdo de largura
  /// [rowWidth]: `clamp(0.4 × W, 64, 128)`. No cartão do mock (W≈322) dá
  /// o teto de 128; em celular estreito encolhe e sobra mais para o título.
  static double maxTextWidthFor(double rowWidth) =>
      (widthFraction * rowWidth).clamp(minTextWidth, maxTextWidth);

  @override
  Widget build(BuildContext context) {
    final colored =
        resolvePraiseTagTone(toneSource ?? label) != PraiseTagTone.neutral;
    return PraiseTagPill(
      label: label,
      toneSource: toneSource,
      compact: true,
      onCreamBackground: false,
      borderRadius: 8,
      tooltip: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          // Com placa colorida atrás, o miolo vira bege opaco (o dourado
          // translúcido deixaria o texto sobre a cor canônica).
          color: colored
              ? AppColors.card
              : AppColors.gold.withValues(alpha: 0.14),
          // Colorido: raio concêntrico ao filete L2 (8 − 2 do anel − 1 do
          // filete), para o vão da moldura ser uniforme nos cantos.
          borderRadius: BorderRadius.circular(colored ? 5 : 8),
          border: colored
              ? null
              : Border.all(
                  color: AppColors.gold.withValues(alpha: 0.6),
                  width: 1,
                ),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: textWidthLimit),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.label.copyWith(
              fontSize: 10,
              height: 1.2,
              color: colored ? AppColors.title : AppColors.goldLight,
            ),
          ),
        ),
      ),
    );
  }
}
