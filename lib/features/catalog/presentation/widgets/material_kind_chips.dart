import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../domain/utils/material_kind_selection.dart';
import 'filter_chip_gestures.dart';

const _pill = BorderRadius.all(Radius.circular(24));

/// Borda arredondada tracejada: família refinada e filho «incluído» (spec
/// filtro-materiais §5.2). `copyWith` preserva o tracejado — o `FilterChip`
/// aplica o `side` por ele.
class DashedRoundedRectangleBorder extends RoundedRectangleBorder {
  const DashedRoundedRectangleBorder({super.side, super.borderRadius});

  static const double _dash = 5;
  static const double _gap = 3;

  @override
  DashedRoundedRectangleBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) => DashedRoundedRectangleBorder(
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    final rrect = borderRadius
        .resolve(textDirection)
        .toRRect(rect)
        .deflate(side.width / 2);
    final path = Path()..addRRect(rrect);
    final paint = side.toPaint();
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += _dash + _gap;
      }
    }
  }
}

enum MaterialKindChipLook { normal, selected, included, excluded }

/// Chip de um kind — o `FilterChip` de sempre da seção, mais o visual
/// «incluído» (filho de uma família marcada inteira) e «oculto» (Mute).
class MaterialKindChip extends StatelessWidget {
  const MaterialKindChip({
    super.key,
    required this.label,
    required this.look,
    required this.onPressed,
    this.onExcludeShortcut,
  });

  final String label;
  final MaterialKindChipLook look;
  final VoidCallback onPressed;
  final VoidCallback? onExcludeShortcut;

  @override
  Widget build(BuildContext context) {
    final selected = look == MaterialKindChipLook.selected;
    final included = look == MaterialKindChipLook.included;
    final excluded = look == MaterialKindChipLook.excluded;

    final Color bgColor;
    final Color borderColor;
    final double borderWidth;
    final Color textColor;

    if (excluded) {
      bgColor = AppColors.filterExcludeBg;
      borderColor = AppColors.filterExcludeBorder;
      borderWidth = 1.8;
      textColor = AppColors.filterExcludeFg;
    } else if (selected) {
      bgColor = AppColors.title;
      borderColor = AppColors.gold;
      borderWidth = 2;
      textColor = AppColors.card;
    } else if (included) {
      bgColor = AppColors.gold.withValues(alpha: 0.12);
      borderColor = AppColors.gold;
      borderWidth = 1.5;
      textColor = AppColors.title;
    } else {
      bgColor = AppColors.card;
      borderColor = AppColors.title;
      borderWidth = 1.5;
      textColor = AppColors.title;
    }

    return FilterExcludeShortcutWrapper(
      onExcludeShortcut: onExcludeShortcut,
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (excluded) ...[
              const Icon(
                Icons.visibility_off_outlined,
                size: 15,
                color: AppColors.filterExcludeFg,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: textColor),
              ),
            ),
          ],
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.title,
        backgroundColor: bgColor,
        side: BorderSide(color: borderColor, width: borderWidth),
        shape: included
            ? const DashedRoundedRectangleBorder(borderRadius: _pill)
            : const RoundedRectangleBorder(borderRadius: _pill),
        onSelected: (_) => onPressed(),
      ),
    );
  }
}

/// Família recolhida: o corpo (nome do pai + nº de variantes) marca o pai;
/// a seta abre as variantes (spec filtro-materiais §5.2).
class MaterialKindFamilyChip extends StatelessWidget {
  const MaterialKindFamilyChip({
    super.key,
    required this.label,
    required this.count,
    required this.state,
    required this.expanded,
    required this.onToggle,
    required this.onExpand,
    required this.expandTooltip,
    required this.bodyLabel,
    required this.refinedValue,
    this.excluded = false,
    this.hasExcludedChildren = false,
    this.onExcludeShortcut,
  });

  final String label;
  final int count;
  final MaterialKindFamilyState state;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onExpand;
  final String expandTooltip;

  /// Nome acessível do corpo (nome + nº de variantes por extenso, plural) —
  /// o chip não sabe l10n, quem chama monta a frase (spec filtro-materiais
  /// achado 4).
  final String bodyLabel;

  /// Valor anunciado quando [state] é `refined` (seleção parcial da
  /// família) — igual, vem de fora já traduzido.
  final String refinedValue;

  final bool excluded;
  final bool hasExcludedChildren;
  final VoidCallback? onExcludeShortcut;

  @override
  Widget build(BuildContext context) {
    final none = state == MaterialKindFamilyState.none && !excluded && !hasExcludedChildren;
    final isSelected = state == MaterialKindFamilyState.selected && !excluded;
    final isRefined =
        (state == MaterialKindFamilyState.refined || hasExcludedChildren) &&
            !excluded;

    final side = BorderSide(
      color: excluded
          ? AppColors.filterExcludeBorder
          : none
          ? AppColors.title
          : AppColors.gold,
      width: none ? 1.5 : 2,
    );
    final bgColor = excluded
        ? AppColors.filterExcludeBg
        : isSelected
        ? AppColors.title
        : AppColors.card;
    final fgColor = excluded
        ? AppColors.filterExcludeFg
        : isSelected
        ? AppColors.card
        : AppColors.title;
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: fgColor,
    );
    return FilterExcludeShortcutWrapper(
      onExcludeShortcut: onExcludeShortcut,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        // `widthFactor: 1` — o `Wrap` limita a largura (`maxWidth` finito, para
        // saber quando quebrar linha), então sem isso o `Center` esticaria o
        // chip pela linha inteira; a altura fica livre (o `Wrap` não limita
        // `maxHeight`) para o `minHeight` do `ConstrainedBox` valer.
        child: Center(
          widthFactor: 1,
          child: Material(
            color: bgColor,
            shape: isRefined
                ? DashedRoundedRectangleBorder(side: side, borderRadius: _pill)
                : RoundedRectangleBorder(side: side, borderRadius: _pill),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  container: true,
                  button: true,
                  selected: isSelected,
                  label: bodyLabel,
                  value: isRefined ? refinedValue : null,
                  onTap: onToggle,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (excluded) ...[
                            const Icon(
                              Icons.visibility_off_outlined,
                              size: 15,
                              color: AppColors.filterExcludeFg,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(label, style: labelStyle),
                          const SizedBox(width: 6),
                          Container(
                            constraints: const BoxConstraints(minWidth: 18),
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: fgColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '$count',
                              textAlign: TextAlign.center,
                              style: labelStyle?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 20,
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: fgColor.withValues(alpha: 0.2),
                  ),
                ),
                Semantics(
                  button: true,
                  label: expandTooltip,
                  expanded: expanded,
                  onTap: onExpand,
                  excludeSemantics: true,
                  child: Tooltip(
                    message: expandTooltip,
                    child: InkWell(
                      onTap: onExpand,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          expanded ? Icons.expand_less : Icons.expand_more,
                          size: 18,
                          color: fgColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de Tipo (PDF, Cifra…): mais baixo e mais quadrado que o de kind;
/// marcado, fica preenchido de vinho (spec filtro-materiais §5.1).
class MaterialTypeChip extends StatelessWidget {
  const MaterialTypeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.count,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.card : AppColors.title;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count != null) ...[
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                color: color.withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
      labelStyle: TextStyle(
        color: color,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selectedColor: AppColors.title,
      backgroundColor: Colors.transparent,
      side: BorderSide(color: AppColors.title.withValues(alpha: 0.7)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      onSelected: (_) => onPressed(),
    );
  }
}
