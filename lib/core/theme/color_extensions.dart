import 'package:flutter/material.dart';

import '../../features/catalog/domain/utils/praise_tag_tone.dart';

/// Tokens do tema Coletânea Digital (§6 MAPEAMENTO).
///
/// Cores, sombras (`shadowMd`, `shadowLg`) e `goldGlow` para animações
/// do design system litúrgico (bordas douradas, cards, glow na busca).
///
/// **Contraste (duas superfícies):**
/// - Fundo escuro ([background], [btnBackground]) → texto [textLight] (branco).
/// - Card/creme ([card]) → texto [title] (vinho). Nunca use [title] no scaffold.
/// O [ThemeData.textTheme]/[ColorScheme.onSurface] usa [title] (ok em cards;
/// textos soltos no scaffold precisam de [textLight] explícito).
abstract final class AppColors {
  /// Scaffold / chrome escuro — usar texto [textLight].
  static const Color background = Color(0xFF4B2D2B);

  /// Superfície do menu lateral (Sidebar / Drawer) — contraste sutil sobre [background].
  static const Color sidebarSurface = Color(0xFF361E1D);

  /// Superfície escura elevada para reprodutor de áudio ([MiniPlayerBar] / Bottom Sheet).
  static const Color audioSurface = Color(0xFF2B1716);

  /// Superfície creme — usar texto [title].
  static const Color card = Color(0xFFFFF8E1);

  /// Texto vinho em superfícies creme ([card]). Não usar sobre [background].
  static const Color title = Color(0xFF6A2F2F);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF4D03F);
  static const Color placeholder = Color(0xFFF0E68C);

  /// Superfície secundária escura — usar texto [textLight].
  static const Color btnBackground = Color(0xFF6A3B39);

  /// Texto branco em superfícies escuras ([background], [btnBackground]).
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF2C3E50);
  static const Color pdfArea = Color(0xFF2A2A2A);
  static const Color offlineReady = Color(0xFF28A745);
  static const Color offlineMissing = Color(0xFFDC3545);

  /// Ícone YouTube no sheet de materiais.
  static const Color youtube = Color(0xFFFF0000);

  /// Elevação padrão (§6.2).
  static const List<BoxShadow> shadowMd = [
    BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 4)),
  ];

  /// Hover / destaque (§6.2).
  static const List<BoxShadow> shadowLg = [
    BoxShadow(color: Color(0x33000000), blurRadius: 15, offset: Offset(0, 10)),
  ];

  /// Superfície e borda de chips/pílulas no modo «Ocultar» (Mute) — contraste AA.
  static const Color filterExcludeBg = Color(0xFF525252);
  static const Color filterExcludeBorder = Color(0xFFA3A3A3);
  static const Color filterExcludeFg = Color(0xFFFFFFFF);

  /// Brilho dourado para glow animado.
  static const Color goldGlow = Color(0x66FFDC64);
}

/// Paleta de feixe luminoso e borda de uma tag pai
/// (Modelo 1 — LightBeam Unificado na parte reta inferior, PRD-CORES-TAGS-LOUVORES §3 e §5).
///
/// - [base]: cor canônica da tag pai.
/// - [bright]: tom intermediário luminoso do halo e da borda em tons profundos (`pes`).
/// - [light]: núcleo claro usado no brilho luminoso de tons profundos (`pes`).
/// - [deep]: tom saturado profundo (usado na borda da `coletanea4` para nitidez).
@immutable
class PraiseTagBeamPalette {
  const PraiseTagBeamPalette({
    required this.base,
    required this.bright,
    required this.light,
    required this.deep,
  });

  /// Cor canônica da tag pai.
  final Color base;

  /// Tom luminoso intermediário para o halo e borda de tons profundos.
  final Color bright;

  /// Tom claro para emissão luminosa de cores profundas.
  final Color light;

  /// Tom profundo saturado (ex.: contorno nítido em tons claros como `coletanea4`).
  final Color deep;
}

/// Cores canônicas e tokens tipográficos das 5 tags pai de louvor
/// (PRD-CORES-TAGS-LOUVORES §3): a pílula frontal usa miolo marfim
/// ([AppColors.card]), texto vinho ([AppColors.title]) e borda externa dourada
/// ([AppColors.gold]); a cor canônica atua no feixe elíptico sob o chip e no
/// filete interno da base, mantendo +0 px de largura e altura.
abstract final class PraiseTagColors {
  /// `Coletânea 2018 - 4ª Ed.` — verde-oliva claro.
  static const Color coletanea4 = Color(0xFF9AB86E);

  /// `PES` — azul-noite (eleva a separação contra [coletanea5]).
  static const Color pes = Color(0xFF0F1523);

  /// `Coletânea 2027 - 5ª Ed.` — azul-acinzentado.
  static const Color coletanea5 = Color(0xFF61839E);

  /// `CIAs` — vermelho vivo.
  static const Color cias = Color(0xFFCD0203);

  /// `Avulsos` — Ametista Real (contraste AA nativo contra marfim e creme).
  static const Color avulsos = Color(0xFF7C3AED);

  /// Tag pai na face marfim (w700, ~11,3:1 AAA sobre `#FFF8E1`).
  static const Color textParent = Color(0xFF562020);

  /// Separador « · » (w700).
  static const Color textSeparator = Color(0xFFB99228);

  /// Subtag na face marfim (w500, alpha 0xBD ≈ 74% sobre `#5C2525`).
  static const Color textSubtag = Color(0xBD5C2525);

  /// Micro-relevo do texto sobre o marfim.
  static const Color textShadow = Color(0xB8FFFFFF);

  /// Paleta de feixe ([base]/[bright]/[light]/[deep]) de [tone]; `null` para
  /// [PraiseTagTone.neutral].
  static PraiseTagBeamPalette? paletteOf(PraiseTagTone tone) => switch (tone) {
    PraiseTagTone.coletanea4 => const PraiseTagBeamPalette(
      base: coletanea4,
      bright: Color(0xFFB6D08E),
      light: Color(0xFFE6F5CC),
      deep: Color(0xFF6C8645),
    ),
    PraiseTagTone.pes => const PraiseTagBeamPalette(
      base: pes,
      bright: Color(0xFF1E40AF),
      light: Color(0xFF60A5FA),
      deep: Color(0xFF172554),
    ),
    PraiseTagTone.coletanea5 => const PraiseTagBeamPalette(
      base: coletanea5,
      bright: Color(0xFF8CB0CC),
      light: Color(0xFFD3E6F5),
      deep: Color(0xFF3D5970),
    ),
    PraiseTagTone.cias => const PraiseTagBeamPalette(
      base: cias,
      bright: Color(0xFFF03E3E),
      light: Color(0xFFFFB2B2),
      deep: Color(0xFF8C0102),
    ),
    PraiseTagTone.avulsos => const PraiseTagBeamPalette(
      base: avulsos,
      bright: Color(0xFFA78BFA),
      light: Color(0xFFDDD6FE),
      deep: Color(0xFF5B21B6),
    ),
    PraiseTagTone.neutral => null,
  };
}
