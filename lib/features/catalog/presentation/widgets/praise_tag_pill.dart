import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../domain/utils/catalog_tag_hierarchy.dart';
import '../../domain/utils/praise_tag_tone.dart';

/// Cor canônica da tag pai de [tone] (`null` para [PraiseTagTone.neutral]).
Color? praiseTagCanonicalColor(PraiseTagTone tone) => switch (tone) {
  PraiseTagTone.coletanea4 => PraiseTagColors.coletanea4,
  PraiseTagTone.pes => PraiseTagColors.pes,
  PraiseTagTone.coletanea5 => PraiseTagColors.coletanea5,
  PraiseTagTone.cias => PraiseTagColors.cias,
  PraiseTagTone.avulsos => PraiseTagColors.avulsos,
  PraiseTagTone.neutral => null,
};

/// Texto sobre a cor canônica sólida (badge compacta): branco sobre
/// `pes`, `cias` e `avulsos` (Ametista `#7C3AED`, 5,7:1 AA); quase-preto sobre
/// os tons claros.
Color praiseTagOnCanonicalColor(PraiseTagTone tone) => switch (tone) {
  PraiseTagTone.pes ||
  PraiseTagTone.cias ||
  PraiseTagTone.avulsos => Colors.white,
  _ => const Color(0xFF140B08),
};

/// Feixe de luz elíptico projetado sob o chip colorido (Variante C —
/// PRD-CORES-TAGS-LOUVORES §5), inspirado em [LightBeamPainter].
///
/// Adapta-se à superfície:
/// - `!onCreamBackground` (cartão vinho / scaffold escuro): emissão luminosa
///   com núcleo brilhante (usando `light`/`bright` em tons profundos como `pes`).
/// - `onCreamBackground` (creme `#FFFDF5` / `#FFF8E1`, calibragem
///   `C2 · Vitral Equilibrado`): reflexo de vitral saturado com núcleo na
///   própria cor (`deep` para `coletanea4`, `base` para as demais).
class PraiseTagLightBeamPainter extends CustomPainter {
  const PraiseTagLightBeamPainter({
    required this.palette,
    required this.tone,
    required this.onCreamBackground,
  });

  final PraiseTagBeamPalette palette;
  final PraiseTagTone tone;
  final bool onCreamBackground;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final cx = size.width / 2;

    if (!onCreamBackground) {
      final beamCenter = tone == PraiseTagTone.pes
          ? palette.light
          : palette.bright;
      final beamMid = tone == PraiseTagTone.pes
          ? palette.bright
          : palette.base;

      // Camada 1: halo largo elíptico colorido sob o chip.
      final haloCenter = Offset(cx, size.height * 0.45);
      final haloRadius = size.width / 2;
      final haloSquash = (size.height * 0.65) / size.width;
      canvas.save();
      canvas.translate(haloCenter.dx, haloCenter.dy);
      canvas.scale(1, haloSquash);
      canvas.drawCircle(
        Offset.zero,
        haloRadius,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
          ..shader = ui.Gradient.radial(
            Offset.zero,
            haloRadius,
            [
              beamCenter.withValues(alpha: 0.82),
              beamMid.withValues(alpha: 0.57),
              palette.base.withValues(alpha: 0.0),
            ],
            const [0.0, 0.42, 1.0],
          ),
      );
      canvas.restore();

      // Camada 2: núcleo luminoso estreito próximo à borda inferior do chip.
      final coreWidth = size.width * 0.86;
      final coreCenter = Offset(cx, size.height * 0.34);
      final coreRadius = coreWidth / 2;
      final coreSquash = (size.height * 0.42) / coreWidth;
      canvas.save();
      canvas.translate(coreCenter.dx, coreCenter.dy);
      canvas.scale(1, coreSquash);
      canvas.drawCircle(
        Offset.zero,
        coreRadius,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            coreRadius,
            [
              Colors.white.withValues(alpha: 0.53),
              beamCenter.withValues(alpha: 0.70),
              palette.base.withValues(alpha: 0.0),
            ],
            const [0.0, 0.45, 1.0],
          ),
      );
      canvas.restore();
      return;
    }

    // Fundo creme (C2 · Vitral Equilibrado): núcleo saturado na própria cor.
    final vitralCore = tone == PraiseTagTone.coletanea4
        ? palette.deep
        : palette.base;

    final haloCenter = Offset(cx, size.height * 0.35);
    final haloRadius = size.width / 2;
    final haloSquash = (size.height * 0.68) / size.width;
    canvas.save();
    canvas.translate(haloCenter.dx, haloCenter.dy);
    canvas.scale(1, haloSquash);
    canvas.drawCircle(
      Offset.zero,
      haloRadius,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4)
        ..shader = ui.Gradient.radial(
          Offset.zero,
          haloRadius,
          [
            palette.base.withValues(alpha: 0.46),
            palette.bright.withValues(alpha: 0.23),
            palette.base.withValues(alpha: 0.0),
          ],
          const [0.0, 0.46, 1.0],
        ),
    );
    canvas.restore();

    final coreWidth = size.width * 0.84;
    final coreCenter = Offset(cx, size.height * 0.30);
    final coreRadius = coreWidth / 2;
    final coreSquash = (size.height * 0.44) / coreWidth;
    canvas.save();
    canvas.translate(coreCenter.dx, coreCenter.dy);
    canvas.scale(1, coreSquash);
    canvas.drawCircle(
      Offset.zero,
      coreRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          coreRadius,
          [
            vitralCore.withValues(alpha: 0.64),
            palette.base.withValues(alpha: 0.34),
            palette.base.withValues(alpha: 0.0),
          ],
          const [0.0, 0.48, 1.0],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PraiseTagLightBeamPainter oldDelegate) =>
      oldDelegate.tone != tone ||
      oldDelegate.onCreamBackground != onCreamBackground ||
      oldDelegate.palette.base != palette.base;
}

/// Pílula de tag de louvor na geometria «Variante C — Feixe de Luz Sob o Chip»
/// (PRD-CORES-TAGS-LOUVORES §5): mantém +0 px de largura e +0 px de altura
/// no layout do chip, com borda dourada externa ([AppColors.gold]), miolo
/// marfim ([AppColors.card]), filete interno na base e feixe elíptico colorido
/// posicionado fora da caixa de layout logo abaixo do chip.
///
/// Tags [PraiseTagTone.neutral] e o modo [excluded] mantêm o layout plano atual.
///
/// Sem [child], monta a pílula padrão completa (com hierarquia tipográfica
/// `Tag Pai · Subtag` no miolo). Com [child], preserva [child] (com borda
/// dourada mantida pelo call site) e aplica o filete interno na base + o feixe
/// elíptico inferior.
///
/// [toneSource] resolve o tom quando [label] está abreviado/formatado
/// (ex.: barra do carrossel); o padrão é o próprio [label].
/// [onCreamBackground] alterna entre reflexo de vitral (`C2` no creme) e
/// emissão luminosa (no vinho escuro).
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

  /// Geometria compacta (padding e fonte reduzidos).
  final bool compact;

  /// `true` sobre creme (`#FFF8E1`/`#FFFDF5`); `false` sobre vinho escuro.
  final bool onCreamBackground;

  final bool selected;

  /// Modo Ocultar: suprime o feixe colorido e o filete interno (e, na pílula
  /// padrão, aplica o cinza de exclusão).
  final bool excluded;

  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  /// Texto do tooltip; por padrão, [label] quando há [maxTextWidth].
  final String? tooltip;

  /// Largura máxima do rótulo — corta com elipse e exibe tooltip.
  final double? maxTextWidth;

  /// Raio da pílula (padrão: 999).
  final double? borderRadius;

  PraiseTagTone get tone => resolvePraiseTagTone(toneSource ?? label);

  bool get _colored => !excluded && tone != PraiseTagTone.neutral;

  /// Chave do feixe elíptico inferior ([CustomPaint]), estável por tom.
  static Key beamKey(PraiseTagTone tone) =>
      ValueKey('praiseTagBeam:${tone.name}');

  /// Chave do filete/brilho interno na base do chip, estável por tom.
  static Key innerAccentKey(PraiseTagTone tone) =>
      ValueKey('praiseTagInnerAccent:${tone.name}');

  static const Key foregroundKey = ValueKey('praiseTagPillForeground');

  double _concentricRadius(double r, double subtract) =>
      r >= 999 ? 999.0 : math.max(0.0, r - subtract);

  /// Filete/brilho interno na base do miolo, sem alterar a altura do chip.
  Widget _buildInnerAccent(PraiseTagBeamPalette palette) {
    if (!onCreamBackground) {
      return SizedBox(
        key: innerAccentKey(tone),
        width: double.infinity,
        height: 2.0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                palette.base.withValues(alpha: 0.25),
                palette.base.withValues(alpha: 0.94),
                palette.base.withValues(alpha: 0.25),
              ],
            ),
          ),
        ),
      );
    }

    final vitralCore = tone == PraiseTagTone.coletanea4
        ? palette.deep
        : palette.base;

    return SizedBox(
      key: innerAccentKey(tone),
      width: double.infinity,
      height: 7.0,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomCenter,
                  radius: 1.15,
                  colors: [
                    palette.base.withValues(alpha: 0.27),
                    palette.base.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 2.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    palette.base.withValues(alpha: 0.22),
                    vitralCore.withValues(alpha: 0.94),
                    palette.base.withValues(alpha: 0.22),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Envolve [foreground] com o feixe elíptico inferior em [Stack] com
  /// `Clip.none` — +0 px de largura e +0 px de altura na caixa do chip.
  Widget _wrapLightBeam(Widget foreground) {
    final palette = PraiseTagColors.paletteOf(tone)!;
    final r = borderRadius ?? 999;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: onCreamBackground ? -4.0 : -6.0,
          right: onCreamBackground ? -4.0 : -6.0,
          bottom: onCreamBackground ? -8.0 : -9.0,
          height: onCreamBackground ? 12.0 : 13.0,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                key: beamKey(tone),
                painter: PraiseTagLightBeamPainter(
                  palette: palette,
                  tone: tone,
                  onCreamBackground: onCreamBackground,
                ),
              ),
            ),
          ),
        ),
        foreground,
        if (child != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(1.5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_concentricRadius(r, 1.5)),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _buildInnerAccent(palette),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  TextStyle _baseTextStyle() => AppTypography.label.copyWith(
    fontSize: compact ? 10.5 : 11.5,
    shadows: const [
      Shadow(color: PraiseTagColors.textShadow, offset: Offset(0, 0.5)),
    ],
  );

  /// Texto da face marfim com hierarquia `Tag Pai · Subtag`:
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
      final palette = PraiseTagColors.paletteOf(tone)!;
      final borderWidth = selected ? 1.8 : 1.5;

      return Container(
        key: foregroundKey,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: AppColors.gold, width: borderWidth),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3D100604),
              blurRadius: 3,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            _concentricRadius(r, borderWidth),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildInnerAccent(palette),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 7 : 10,
                  vertical: compact ? 2 : 4,
                ),
                child: _defaultRow(_hierarchyText()),
              ),
            ],
          ),
        ),
      );
    }

    // Neutra / excluída: layout plano atual, sem feixe colorido.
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
    Widget result = _colored ? _wrapLightBeam(foreground) : foreground;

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
