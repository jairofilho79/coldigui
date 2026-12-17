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

/// Opacidade padrão da borda externa delicada das pílulas coloridas
/// (Modelo 1 — borda de `1.0 px` com `75%` de opacidade).
const double praiseTagBorderAlpha = 0.75;

/// Cor da borda externa da pílula colorida em função de [tone]:
/// - `pes` usa `bright` (`#1E40AF`) para manter leitura azul-marinho viva;
/// - `coletanea4` usa `deep` (`#6C8645`) para contorno nítido;
/// - as demais usam `base`;
/// - `neutral` retorna `null` (mantém o dourado neutro do call site).
///
/// [onCreamBackground] é mantido por compatibilidade com os call sites e testes;
/// no Modelo 1 o tratamento de borda é idêntico sobre vinho e creme.
Color? praiseTagBorderColor(
  PraiseTagTone tone, {
  bool onCreamBackground = true,
}) {
  final palette = PraiseTagColors.paletteOf(tone);
  if (palette == null) return null;
  return switch (tone) {
    PraiseTagTone.pes => palette.bright,
    PraiseTagTone.coletanea4 => palette.deep,
    _ => palette.base,
  };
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

/// Halo elíptico traseiro projetado sob a parte reta inferior do chip colorido
/// (Modelo 1 — LightBeam Unificado, PRD-CORES-TAGS-LOUVORES §5), inspirado em
/// [LightBeamPainter].
///
/// Mantém exatamente a mesma emissão luminosa no cartão vinho e no creme
/// (`#FFFDF5` / `#FFF8E1`), confinada à base reta antes das curvas laterais.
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
    final beamCenter = tone == PraiseTagTone.pes
        ? palette.light
        : palette.bright;
    final beamMid = tone == PraiseTagTone.pes ? palette.bright : palette.base;

    final haloCenter = Offset(cx, size.height * 0.36);
    final haloRadius = size.width / 2;
    final haloSquash = (size.height * 0.78) / size.width;
    canvas.save();
    canvas.translate(haloCenter.dx, haloCenter.dy);
    canvas.scale(1, haloSquash);
    canvas.drawCircle(
      Offset.zero,
      haloRadius,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0)
        ..shader = ui.Gradient.radial(
          Offset.zero,
          haloRadius,
          [
            beamCenter.withValues(alpha: 0.95),
            beamMid.withValues(alpha: 0.72),
            beamMid.withValues(alpha: 0.30),
            beamMid.withValues(alpha: 0.0),
          ],
          const [0.0, 0.50, 0.80, 1.0],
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

/// Filamento incandescente contínuo pintado sobre a aresta reta inferior para
/// que o feixe nasça direto da borda com núcleo luminoso padronizado.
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
    final beamCenter = tone == PraiseTagTone.pes
        ? palette.light
        : palette.bright;
    final beamMid = tone == PraiseTagTone.pes ? palette.bright : palette.base;
    final center = Offset(cx, size.height * 0.42);
    final radius = size.width / 2;
    final squash = (size.height * 0.62) / size.width;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, squash);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.35)
        ..shader = ui.Gradient.radial(
          Offset.zero,
          radius,
          [
            Colors.white.withValues(alpha: 0.90),
            beamCenter.withValues(alpha: 0.98),
            beamMid.withValues(alpha: 0.58),
            beamMid.withValues(alpha: 0.0),
          ],
          const [0.0, 0.36, 0.74, 1.0],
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

/// Reflexo elíptico interno encostado na base reta do miolo marfim.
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
    final radius = size.width / 2;
    final squash = (size.height * 1.15) / size.width;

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
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PraiseTagInnerGlowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alpha != alpha;
}

/// Pílula de tag de louvor na geometria «Modelo 1 — LightBeam Unificado»
/// (PRD-CORES-TAGS-LOUVORES §5): mantém +0 px de largura e +0 px de altura no
/// layout do chip, com borda fina (`1.0 px` @ `75%`) na cor da coleção
/// ([praiseTagBorderColor]), miolo marfim ([AppColors.card]), elipse interna na
/// base reta e feixe luminoso padronizado confinado à parte reta inferior.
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

  double _straightEdgeInset(double r) =>
      r >= 999 ? (compact ? 10.0 : 12.0) : math.min(r, 8.0);

  /// Brilho elíptico interno largo na base reta do miolo, sem alterar dimensões.
  Widget _buildInnerAccent(PraiseTagBeamPalette palette, Color edgeColor) {
    final glowColor = tone == PraiseTagTone.pes ? palette.light : edgeColor;
    return SizedBox(
      key: innerAccentKey(tone),
      width: double.infinity,
      height: 7.0,
      child: CustomPaint(
        painter: _PraiseTagInnerGlowPainter(
          color: glowColor,
          alpha: 0.24,
        ),
      ),
    );
  }

  /// Envolve [foreground] com halo traseiro, elipse interna e filamento contínuo
  /// confinados à parte reta inferior em [Stack] com `Clip.none` (+0 px × +0 px).
  Widget _wrapLightBeam(Widget foreground) {
    final palette = PraiseTagColors.paletteOf(tone)!;
    final edgeColor = praiseTagBorderColor(
      tone,
      onCreamBackground: onCreamBackground,
    )!;
    final r = borderRadius ?? 999;
    final rInset = _straightEdgeInset(r);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: rInset,
          right: rInset,
          bottom: -6.5,
          height: 9.5,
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
                padding: const EdgeInsets.all(1.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_concentricRadius(r, 1.0)),
                  child: Stack(
                    children: [
                      Positioned(
                        left: rInset,
                        right: rInset,
                        bottom: 0,
                        child: _buildInnerAccent(palette, edgeColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: rInset,
          right: rInset,
          bottom: -3.2,
          height: 5.2,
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
      final palette = PraiseTagColors.paletteOf(tone)!;
      final edgeColor = praiseTagBorderColor(
        tone,
        onCreamBackground: onCreamBackground,
      )!;
      final borderWidth = selected ? 1.5 : 1.0;
      final borderAlpha = selected ? 0.95 : praiseTagBorderAlpha;
      final rInset = _straightEdgeInset(r);

      // Sem boxShadow escura: evita a fenda entre a borda inferior e o feixe.
      return Container(
        key: foregroundKey,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(
            color: edgeColor.withValues(alpha: borderAlpha),
            width: borderWidth,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            _concentricRadius(r, borderWidth),
          ),
          child: Stack(
            children: [
              Positioned(
                left: rInset,
                right: rInset,
                bottom: 0,
                child: _buildInnerAccent(palette, edgeColor),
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
