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

/// Cor da borda externa da pílula colorida em função de [tone] e da superfície
/// ([onCreamBackground]):
/// - `pes` sobre vinho escuro usa `bright` (`#3B4F78`) para não sumir no cartão;
/// - `coletanea4` sobre creme usa `deep` (`#6C8645`) para contorno nítido;
/// - as demais usam `base`;
/// - `neutral` retorna `null` (mantém o dourado neutro do call site).
Color? praiseTagBorderColor(
  PraiseTagTone tone, {
  required bool onCreamBackground,
}) {
  final palette = PraiseTagColors.paletteOf(tone);
  if (palette == null) return null;
  if (!onCreamBackground && tone == PraiseTagTone.pes) {
    return palette.bright;
  }
  if (onCreamBackground && tone == PraiseTagTone.coletanea4) {
    return palette.deep;
  }
  return palette.base;
}

/// Texto sobre a cor canônica sólida (badge compacta): branco sobre
/// `pes`, `cias` e `avulsos` (Ametista `#7C3AED`, 5,7:1 AA); quase-preto sobre
/// os tons claros.
Color praiseTagOnCanonicalColor(PraiseTagTone tone) => switch (tone) {
  PraiseTagTone.pes ||
  PraiseTagTone.cias ||
  PraiseTagTone.avulsos => Colors.white,
  _ => const Color(0xFF140B08),
};

/// Halo elíptico traseiro projetado sob a borda inferior do chip colorido
/// (Variante C — Teste 2 Polido, PRD-CORES-TAGS-LOUVORES §5), inspirado em
/// [LightBeamPainter].
///
/// Adapta-se à superfície:
/// - `!onCreamBackground` (cartão vinho / scaffold escuro): emissão luminosa
///   com núcleo brilhante (usando `light`/`bright` em tons profundos como `pes`).
/// - `onCreamBackground` (creme `#FFFDF5` / `#FFF8E1`, calibragem
///   `C2 · Vitral Equilibrado`): reflexo de vitral saturado.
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

      final haloCenter = Offset(cx, size.height * 0.25);
      final haloRadius = size.width / 2;
      final haloSquash = (size.height * 0.72) / size.width;
      canvas.save();
      canvas.translate(haloCenter.dx, haloCenter.dy);
      canvas.scale(1, haloSquash);
      canvas.drawCircle(
        Offset.zero,
        haloRadius,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3)
          ..shader = ui.Gradient.radial(
            Offset.zero,
            haloRadius,
            [
              beamCenter.withValues(alpha: 0.86),
              beamMid.withValues(alpha: 0.60),
              palette.base.withValues(alpha: 0.0),
            ],
            const [0.0, 0.45, 1.0],
          ),
      );
      canvas.restore();
      return;
    }

    // Fundo creme (C2 · Vitral Equilibrado): halo largo encostado na borda.
    final haloCenter = Offset(cx, size.height * 0.22);
    final haloRadius = size.width / 2;
    final haloSquash = (size.height * 0.72) / size.width;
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
            palette.base.withValues(alpha: 0.48),
            palette.bright.withValues(alpha: 0.24),
            palette.base.withValues(alpha: 0.0),
          ],
          const [0.0, 0.46, 1.0],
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

/// Núcleo elíptico contínuo pintado sobre a aresta inferior da borda colorida
/// para que o feixe nasça direto da borda, sem fenda escura.
class _PraiseTagBorderCoreBeamPainter extends CustomPainter {
  const _PraiseTagBorderCoreBeamPainter({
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
      final center = Offset(cx, size.height * 0.48);
      final radius = size.width / 2;
      final squash = (size.height * 0.55) / size.width;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(1, squash);
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6)
          ..shader = ui.Gradient.radial(
            Offset.zero,
            radius,
            [
              Colors.white.withValues(alpha: 0.72),
              beamCenter.withValues(alpha: 0.85),
              palette.base.withValues(alpha: 0.0),
            ],
            const [0.0, 0.44, 1.0],
          ),
      );
      canvas.restore();
      return;
    }

    final vitralCore = tone == PraiseTagTone.coletanea4
        ? palette.deep
        : palette.base;
    final center = Offset(cx, size.height * 0.30);
    final radius = size.width / 2;
    final squash = (size.height * 0.52) / size.width;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, squash);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          radius,
          [
            vitralCore.withValues(alpha: 0.72),
            palette.base.withValues(alpha: 0.38),
            palette.base.withValues(alpha: 0.0),
          ],
          const [0.0, 0.48, 1.0],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PraiseTagBorderCoreBeamPainter oldDelegate) =>
      oldDelegate.tone != tone ||
      oldDelegate.onCreamBackground != onCreamBackground ||
      oldDelegate.palette.base != palette.base;
}

/// Brilho elíptico horizontal largo (`90%` da largura interna) encostado na
/// base interna do miolo marfim.
class _PraiseTagInnerGlowPainter extends CustomPainter {
  const _PraiseTagInnerGlowPainter({
    required this.color,
    required this.alpha,
  });

  final Color color;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final cx = size.width / 2;
    final glowWidth = size.width * 0.90;
    final radius = glowWidth / 2;
    final squash = (size.height * 1.15) / glowWidth;

    canvas.save();
    canvas.translate(cx, size.height);
    canvas.scale(1, squash);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          radius,
          [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.45),
            color.withValues(alpha: 0.0),
          ],
          const [0.0, 0.52, 1.0],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PraiseTagInnerGlowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alpha != alpha;
}

/// Pílula de tag de louvor na geometria «Variante C — Feixe de Luz Sob o Chip
/// (Teste 2 Polido)» (PRD-CORES-TAGS-LOUVORES §5): mantém +0 px de largura e
/// +0 px de altura no layout do chip, com borda fina (`1.5 px`) na cor da
/// coleção ([praiseTagBorderColor]), miolo marfim ([AppColors.card]), elipse
/// interna suave na base e feixe elíptico contínuo abraçando a borda inferior.
///
/// Tags [PraiseTagTone.neutral] e o modo [excluded] mantêm o layout plano atual.
///
/// Sem [child], monta a pílula padrão completa (com hierarquia tipográfica
/// `Tag Pai · Subtag` no miolo). Com [child], preserva [child] (com borda na
/// cor da coleção fornecida pelo call site via [praiseTagBorderColor]) e
/// aplica a elipse interna suave + o feixe elíptico contínuo inferior.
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

  /// Modo Ocultar: suprime o feixe colorido e o brilho interno (e, na pílula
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

  /// Chave do halo elíptico traseiro ([CustomPaint]), estável por tom.
  static Key beamKey(PraiseTagTone tone) =>
      ValueKey('praiseTagBeam:${tone.name}');

  /// Chave do núcleo elíptico contínuo sobre a borda inferior, estável por tom.
  static Key coreBeamKey(PraiseTagTone tone) =>
      ValueKey('praiseTagCoreBeam:${tone.name}');

  /// Chave do brilho elíptico interno na base do chip, estável por tom.
  static Key innerAccentKey(PraiseTagTone tone) =>
      ValueKey('praiseTagInnerAccent:${tone.name}');

  static const Key foregroundKey = ValueKey('praiseTagPillForeground');

  double _concentricRadius(double r, double subtract) =>
      r >= 999 ? 999.0 : math.max(0.0, r - subtract);

  /// Brilho elíptico interno largo na base do miolo, sem alterar dimensões.
  Widget _buildInnerAccent(Color edgeColor) {
    return SizedBox(
      key: innerAccentKey(tone),
      width: double.infinity,
      height: 8.0,
      child: CustomPaint(
        painter: _PraiseTagInnerGlowPainter(
          color: edgeColor,
          alpha: onCreamBackground ? 0.20 : 0.24,
        ),
      ),
    );
  }

  /// Envolve [foreground] com halo traseiro, elipse interna e núcleo contínuo
  /// abraçando a borda inferior em [Stack] com `Clip.none` (+0 px × +0 px).
  Widget _wrapLightBeam(Widget foreground) {
    final palette = PraiseTagColors.paletteOf(tone)!;
    final edgeColor = praiseTagBorderColor(
      tone,
      onCreamBackground: onCreamBackground,
    )!;
    final r = borderRadius ?? 999;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: onCreamBackground ? -4.0 : -6.0,
          right: onCreamBackground ? -4.0 : -6.0,
          bottom: onCreamBackground ? -6.5 : -7.5,
          height: onCreamBackground ? 10.5 : 11.5,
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
                    child: _buildInnerAccent(edgeColor),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: onCreamBackground ? 6.0 : 4.0,
          right: onCreamBackground ? 6.0 : 4.0,
          bottom: onCreamBackground ? -3.5 : -2.0,
          height: onCreamBackground ? 5.5 : 5.0,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                key: coreBeamKey(tone),
                painter: _PraiseTagBorderCoreBeamPainter(
                  palette: palette,
                  tone: tone,
                  onCreamBackground: onCreamBackground,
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
      final edgeColor = praiseTagBorderColor(
        tone,
        onCreamBackground: onCreamBackground,
      )!;
      final borderWidth = selected ? 1.8 : 1.5;

      // Sem boxShadow escura: evita a fenda entre a borda inferior e o feixe.
      return Container(
        key: foregroundKey,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: edgeColor, width: borderWidth),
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
                child: _buildInnerAccent(edgeColor),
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
