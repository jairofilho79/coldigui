import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../domain/utils/praise_tag_tone.dart';

/// Cor canônica da placa traseira de [tone] (`null` para [PraiseTagTone.neutral]).
Color? praiseTagCanonicalColor(PraiseTagTone tone) => switch (tone) {
  PraiseTagTone.coletanea4 => PraiseTagColors.coletanea4,
  PraiseTagTone.pes => PraiseTagColors.pes,
  PraiseTagTone.coletanea5 => PraiseTagColors.coletanea5,
  PraiseTagTone.cias => PraiseTagColors.cias,
  PraiseTagTone.avulsos => PraiseTagColors.avulsos,
  PraiseTagTone.neutral => null,
};

/// Texto sobre a cor canônica sólida (badge compacta): branco sobre
/// `pes`/`cias`, quase-preto sobre os tons claros.
Color praiseTagOnCanonicalColor(PraiseTagTone tone) => switch (tone) {
  PraiseTagTone.pes || PraiseTagTone.cias => Colors.white,
  _ => const Color(0xFF140B08),
};

/// Pílula de tag de louvor com a identidade «Opção 2 — Cartão Empilhado»
/// (PRD-CORES-TAGS-LOUVORES §5): placa traseira sólida na cor canônica da
/// tag pai, deslocada 2,5×3,0px (2,0×2,0px no modo compacto), atrás da
/// pílula frontal bege com borda dourada fina.
///
/// Sem [child], monta a pílula padrão (miolo [AppColors.card], texto
/// [AppColors.title]); tags [PraiseTagTone.neutral] mantêm o dourado neutro
/// atual. Com [child], [child] é a pílula frontal da superfície (já com seu
/// estilo neutro/selecionado) e esta classe só adiciona a placa traseira —
/// suprimida quando [excluded] (modo Ocultar tem prioridade visual).
///
/// [toneSource] resolve o tom quando [label] está abreviado/formatado
/// (ex.: barra do carrossel); o padrão é o próprio [label].
/// [onCreamBackground] seleciona o micro-contorno de recorte da placa:
/// `avulsos` sobre creme e `pes` sobre vinho escuro.
class PraiseTagPill extends StatelessWidget {
  const PraiseTagPill({
    required this.label,
    this.toneSource,
    this.child,
    this.leading,
    this.trailing,
    this.compact = false,
    this.onCreamBackground = true,
    this.selected = false,
    this.excluded = false,
    this.onTap,
    this.onRemove,
    this.tooltip,
    this.maxTextWidth,
    this.borderRadius,
    super.key,
  });

  /// Rótulo exibido (pode estar abreviado; ver [toneSource]).
  final String label;

  /// Tag de origem do tom quando [label] não é a tag integral.
  final String? toneSource;

  /// Pílula frontal pronta da superfície; substitui a pílula padrão.
  final Widget? child;

  /// Ícone/conteúdo antes do rótulo (pílula padrão).
  final Widget? leading;

  /// Conteúdo depois do rótulo (pílula padrão); sobreposto por [onRemove].
  final Widget? trailing;

  /// Geometria compacta (deslocamento 2,0×2,0px, padding menor).
  final bool compact;

  /// `true` sobre creme (`#FFF8E1`/`#FFFDF5`); `false` sobre vinho escuro.
  final bool onCreamBackground;

  final bool selected;

  /// Modo Ocultar: suprime a placa colorida (e, na pílula padrão, aplica o
  /// cinza de exclusão).
  final bool excluded;

  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  /// Texto do tooltip; por padrão, [label] quando há [maxTextWidth].
  final String? tooltip;

  /// Largura máxima do rótulo — corta com elipse e exibe tooltip.
  final double? maxTextWidth;

  /// Raio da pílula frontal e da placa traseira (padrão: 999).
  final double? borderRadius;

  PraiseTagTone get tone => resolvePraiseTagTone(toneSource ?? label);

  /// Chave da placa traseira, estável por tom (testes de cor por tag pai).
  static Key backplateKey(PraiseTagTone tone) =>
      ValueKey('praiseTagBackplate:${tone.name}');

  static const Key foregroundKey = ValueKey('praiseTagPillForeground');

  Border? _plateBorder(PraiseTagTone tone) {
    if (tone == PraiseTagTone.avulsos && onCreamBackground) {
      return Border.all(color: PraiseTagColors.avulsosContourOnCream);
    }
    if (tone == PraiseTagTone.pes && !onCreamBackground) {
      return Border.all(color: PraiseTagColors.pesContourOnDark);
    }
    return null;
  }

  Widget _defaultForeground() {
    final radius = borderRadius ?? 999;
    final borderWidth = excluded
        ? 1.2
        : selected
        ? 1.8
        : compact
        ? 1.0
        : 1.25;
    final color = excluded
        ? AppColors.filterExcludeBg
        : tone == PraiseTagTone.neutral
        ? AppColors.gold.withValues(alpha: 0.2)
        : AppColors.card;
    final borderColor = excluded
        ? AppColors.filterExcludeBorder
        : tone == PraiseTagTone.neutral
        ? AppColors.gold.withValues(alpha: 0.8)
        : AppColors.gold;

    final text = Text(
      label,
      maxLines: maxTextWidth != null ? 1 : null,
      overflow: maxTextWidth != null ? TextOverflow.ellipsis : null,
      style: AppTypography.label.copyWith(
        color: excluded ? AppColors.filterExcludeFg : AppColors.title,
        fontSize: compact ? 10.5 : 11.5,
        fontWeight: selected || tone != PraiseTagTone.neutral
            ? FontWeight.w700
            : FontWeight.w600,
      ),
    );

    return Container(
      key: foregroundKey,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 1.5,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          if (maxTextWidth != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTextWidth!),
              child: text,
            )
          else
            text,
          if (onRemove != null)
            InkWell(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: compact ? 12 : 14,
                color: excluded
                    ? AppColors.filterExcludeFg
                    : AppColors.title.withValues(alpha: 0.7),
              ),
            )
          else
            ?trailing,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? 999;
    final dx = compact ? 2.0 : 2.5;
    final dy = compact ? 2.0 : 3.0;
    final canonical = excluded ? null : praiseTagCanonicalColor(tone);

    Widget foreground = child ?? _defaultForeground();
    if (child == null && onTap != null) {
      foreground = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: foreground,
      );
    }

    Widget result;
    if (canonical == null) {
      result = foreground;
    } else {
      result = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: dx,
            top: dy,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              key: backplateKey(tone),
              decoration: BoxDecoration(
                color: canonical,
                borderRadius: BorderRadius.circular(radius),
                border: _plateBorder(tone),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: dx, bottom: dy),
            child: foreground,
          ),
        ],
      );
    }

    final tooltipMessage = tooltip ?? (maxTextWidth != null ? label : null);
    if (tooltipMessage != null) {
      result = Tooltip(message: tooltipMessage, child: result);
    }
    return result;
  }
}
