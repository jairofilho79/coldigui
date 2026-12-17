import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/domain/utils/praise_tag_tone.dart';
import 'package:coldigui/features/catalog/presentation/widgets/praise_tag_pill.dart';
import 'package:flutter/material.dart';

/// Etiqueta do gomo do amendoim — o que diferencia aquela versão do grupo
/// (spec louvores-agrupados §5, §6.2). Corta com «…» em [textWidthLimit],
/// que o chip calcula com [maxTextWidthFor]. Quando o rótulo (ou
/// [toneSource]) pertence a uma das 5 tags pai, a etiqueta mantém exatamente o
/// mesmo tamanho e borda dourada, com miolo marfim e o feixe de luz colorido
/// projetado sob o chip ([PraiseTagPill], modo compacto sobre o vinho escuro da
/// barra); as demais mantêm o dourado neutro atual.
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
    final tone = resolvePraiseTagTone(toneSource ?? label);
    final colored = tone != PraiseTagTone.neutral;
    final tagBorder = praiseTagBorderColor(tone, onCreamBackground: false);
    final borderColor =
        tagBorder?.withValues(alpha: praiseTagBorderAlpha) ??
        AppColors.gold.withValues(alpha: 0.6);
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
          // Com feixe colorido sob o chip, o miolo vira marfim opaco (o
          // dourado translúcido deixaria o feixe/fundo atravessar o texto).
          color: colored
              ? AppColors.card
              : AppColors.gold.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: borderColor,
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
