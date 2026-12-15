import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../domain/utils/catalog_tag_hierarchy.dart';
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

/// Pílula de tag de louvor na geometria «L2 — Plaqueta Tátil 3D»
/// (PRD-CORES-TAGS-LOUVORES §4): 4 camadas concêntricas alinhadas no eixo X —
/// parede 3D extrudada só no eixo Y (`wall`), anel canônico 360° com luz de
/// cima (`light → base`), filete de ouro escovado e face marfim convexa.
/// Tags [PraiseTagTone.neutral] e o modo [excluded] mantêm o layout plano.
///
/// Sem [child], monta a pílula padrão completa (com hierarquia tipográfica
/// `Tag Pai · Subtag` no miolo). Com [child], envolve [child] nas camadas
/// 1+2+3 (a borda interna do filho deve ser suprimida pelo call site quando
/// colorido — ver PRD §6.3).
///
/// [toneSource] resolve o tom quando [label] está abreviado/formatado
/// (ex.: barra do carrossel); o padrão é o próprio [label].
/// [onCreamBackground] seleciona o micro-contorno da parede 3D:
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

  /// Pílula frontal pronta da superfície; substitui a face marfim padrão.
  final Widget? child;

  /// Ícone/conteúdo antes do rótulo (pílula padrão).
  final Widget? leading;

  /// Conteúdo depois do rótulo (pílula padrão); sobreposto por [onRemove].
  final Widget? trailing;

  /// Geometria compacta (extrude 2,25px, anel 2,0px, miolo menor).
  final bool compact;

  /// `true` sobre creme (`#FFF8E1`/`#FFFDF5`); `false` sobre vinho escuro.
  final bool onCreamBackground;

  final bool selected;

  /// Modo Ocultar: suprime as camadas L2 (e, na pílula padrão, aplica o
  /// cinza de exclusão).
  final bool excluded;

  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  /// Texto do tooltip; por padrão, [label] quando há [maxTextWidth].
  final String? tooltip;

  /// Largura máxima do rótulo — corta com elipse e exibe tooltip.
  final double? maxTextWidth;

  /// Raio da pílula (padrão: 999); camadas internas derivam dele.
  final double? borderRadius;

  PraiseTagTone get tone => resolvePraiseTagTone(toneSource ?? label);

  bool get _colored => !excluded && tone != PraiseTagTone.neutral;

  /// Chave da parede 3D (Camada 1), estável por tom.
  static Key backplateKey(PraiseTagTone tone) =>
      ValueKey('praiseTagBackplate:${tone.name}');

  /// Chave do anel canônico (Camada 2), estável por tom.
  static Key topRingKey(PraiseTagTone tone) =>
      ValueKey('praiseTagTopRing:${tone.name}');

  static const Key foregroundKey = ValueKey('praiseTagPillForeground');

  double _concentricRadius(double r, double subtract) =>
      r >= 999 ? 999.0 : math.max(0.0, r - subtract);

  Border? _wallBorder() {
    if (tone == PraiseTagTone.avulsos && onCreamBackground) {
      return Border.all(
        color: PraiseTagColors.avulsosWallContourOnCream,
        width: 0.75,
      );
    }
    if (tone == PraiseTagTone.pes && !onCreamBackground) {
      return Border.all(color: PraiseTagColors.pesWallContourOnDark, width: 0.75);
    }
    return null;
  }

  List<BoxShadow> _wallShadows() {
    if (tone == PraiseTagTone.avulsos && onCreamBackground) {
      return const [
        BoxShadow(color: Color(0x29100604), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x2E5A3223),
          blurRadius: 10,
          spreadRadius: -2,
          offset: Offset(0, 4),
        ),
      ];
    }
    if (tone == PraiseTagTone.pes && !onCreamBackground) {
      return const [
        BoxShadow(color: Color(0x6B000000), blurRadius: 2, offset: Offset(0, 1)),
        BoxShadow(
          color: Color(0x57000000),
          blurRadius: 10,
          spreadRadius: -2,
          offset: Offset(0, 4),
        ),
      ];
    }
    return const [
      BoxShadow(color: Color(0x5C100604), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(
        color: Color(0x47100604),
        blurRadius: 10,
        spreadRadius: -2,
        offset: Offset(0, 4),
      ),
    ];
  }

  /// Camadas 1+2+3 do L2 ao redor de [foreground] (Camada 4 ou `child`).
  Widget _wrapL2(Widget foreground) {
    final palette = PraiseTagColors.paletteOf(tone)!;
    final r = borderRadius ?? 999;
    return DecoratedBox(
      key: backplateKey(tone),
      decoration: BoxDecoration(
        color: palette.wall,
        borderRadius: BorderRadius.circular(r),
        border: _wallBorder(),
        boxShadow: _wallShadows(),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: compact ? 2.25 : 3.0),
        child: DecoratedBox(
          key: topRingKey(tone),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [palette.light, palette.base],
            ),
            borderRadius: BorderRadius.circular(r),
            boxShadow: const [
              BoxShadow(color: Color(0x38000000), blurRadius: 1, offset: Offset(0, 1)),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 2.0 : 2.5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: PraiseTagColors.goldRimGradient,
                ),
                borderRadius: BorderRadius.circular(_concentricRadius(r, 2.0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(1.0),
                child: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _baseTextStyle() => AppTypography.label.copyWith(
    fontSize: compact ? 10.5 : 11.5,
    shadows: const [
      Shadow(color: PraiseTagColors.textShadow, offset: Offset(0, 0.5)),
    ],
  );

  /// Texto da face marfim com hierarquia `Tag Pai · Subtag` (PRD §5):
  /// pai w700 `#562020`, separador dourado, subtag w500 suave.
  Widget _hierarchyText() {
    final maxLines = maxTextWidth != null ? 1 : null;
    final overflow = maxTextWidth != null ? TextOverflow.ellipsis : null;
    final softWrap = maxTextWidth == null;
    final base = _baseTextStyle();
    final parentStyle = base.copyWith(
      color: PraiseTagColors.textParent,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.07,
    );

    var cut = label.indexOf(catalogTagHierarchySeparator);
    var sepLength = catalogTagHierarchySeparator.length;
    if (cut < 0) {
      cut = label.indexOf('·');
      sepLength = 1;
    }
    if (cut < 0) {
      return Text(
        label,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
        style: parentStyle,
      );
    }

    final parent = label.substring(0, cut).trim();
    final subtag = label.substring(cut + sepLength).trim();
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: parent, style: parentStyle),
          TextSpan(
            text: ' · ',
            style: base.copyWith(
              color: PraiseTagColors.textSeparator,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: subtag,
            style: base.copyWith(
              color: PraiseTagColors.textSubtag,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }

  Widget _defaultForeground() {
    final r = borderRadius ?? 999;

    if (_colored) {
      // Camada 4 — face marfim convexa.
      return Container(
        key: foregroundKey,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7.5 : 9.5,
          vertical: compact ? 1.75 : 3.0,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: PraiseTagColors.ivoryCoreGradient,
          ),
          borderRadius: BorderRadius.circular(_concentricRadius(r, 3.0)),
        ),
        child: _defaultRow(_hierarchyText()),
      );
    }

    // Neutra / excluída: layout plano atual, sem camadas L2.
    final borderWidth = excluded ? 1.2 : selected ? 1.8 : compact ? 1.0 : 1.25;
    final color = excluded
        ? AppColors.filterExcludeBg
        : AppColors.gold.withValues(alpha: 0.2);
    final borderColor = excluded
        ? AppColors.filterExcludeBorder
        : AppColors.gold.withValues(alpha: 0.8);

    final text = Text(
      label,
      maxLines: maxTextWidth != null ? 1 : null,
      overflow: maxTextWidth != null ? TextOverflow.ellipsis : null,
      style: AppTypography.label.copyWith(
        color: excluded ? AppColors.filterExcludeFg : AppColors.title,
        fontSize: compact ? 10.5 : 11.5,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 1.5,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: _defaultRow(text),
    );
  }

  Widget _defaultRow(Widget text) {
    return Row(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? 999;

    Widget foreground = child ?? _defaultForeground();
    Widget result = _colored ? _wrapL2(foreground) : foreground;

    if (child == null && onTap != null) {
      result = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: result,
      );
    }

    final tooltipMessage = tooltip ?? (maxTextWidth != null ? label : null);
    if (tooltipMessage != null) {
      result = Tooltip(message: tooltipMessage, child: result);
    }
    return result;
  }
}
