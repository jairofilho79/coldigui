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

/// Paleta 3D de uma tag pai (refinamento L2 «Plaqueta Tátil 3D», §3.1):
/// luz única de cima (12h) — [light] no topo do anel, [base] é a cor
/// canônica do PRD original e [wall] é a parede extrudada no eixo Y.
@immutable
class PraiseTag3dPalette {
  const PraiseTag3dPalette({
    required this.light,
    required this.base,
    required this.wall,
  });

  /// Topo iluminado do anel.
  final Color light;

  /// Cor canônica da tag pai (anel superior).
  final Color base;

  /// Parede 3D extrudada abaixo da face.
  final Color wall;
}

/// Cor canônica da placa traseira de cada tag pai de louvor
/// (PRD-CORES-TAGS-LOUVORES §3): a pílula frontal é sempre bege
/// ([AppColors.card]) com texto vinho ([AppColors.title]) e borda dourada
/// ([AppColors.gold]); a cor abaixo fica «atrás» dessa borda, deslocada.
///
/// Micro-contornos de recorte: `pes` sobre fundo vinho escuro e `avulsos`
/// sobre fundo creme têm contraste de base baixo contra a superfície, então
/// a placa traseira recebe um contorno sutil de 1px nesses casos.
abstract final class PraiseTagColors {
  /// `Coletânea 2018 - 4ª Ed.` — verde-oliva claro.
  static const Color coletanea4 = Color(0xFF9AB86E);

  /// `PES` — azul-noite (eleva a separação contra [coletanea5]).
  static const Color pes = Color(0xFF0F1523);

  /// `Coletânea 2027 - 5ª Ed.` — azul-acinzentado.
  static const Color coletanea5 = Color(0xFF61839E);

  /// `CIAs` — vermelho vivo.
  static const Color cias = Color(0xFFCD0203);

  /// `Avulsos` — cinza muito claro.
  static const Color avulsos = Color(0xFFEBEBEB);

  /// Contorno de [avulsos] sobre creme: [AppColors.title] a 0,24 de opacidade.
  static const Color avulsosContourOnCream = Color(0x3D6A2F2F);

  /// Contorno de [pes] sobre vinho escuro: [AppColors.card] a 0,25 de opacidade.
  static const Color pesContourOnDark = Color(0x40FFF8E1);

  // ---- Refinamento L2 «Plaqueta Tátil 3D» (§3.2) ----

  /// Filete de ouro escovado (vertical): escuro → médio → claro.
  static const List<Color> goldRimGradient = [
    Color(0xFFA27D1D),
    Color(0xFFD9B44A),
    Color(0xFFF5E095),
  ];

  /// Face marfim convexa (vertical): topo claro → fundo quente.
  static const List<Color> ivoryCoreGradient = [
    Color(0xFFFFFDF8),
    Color(0xFFFBF3DC),
    Color(0xFFF2E4BE),
  ];

  /// Tag pai na face marfim (w700, ~11,2:1 AAA sobre o tom médio).
  static const Color textParent = Color(0xFF562020);

  /// Separador « · » (w700).
  static const Color textSeparator = Color(0xFFB99228);

  /// Subtag na face marfim (w500, alpha 0xBD ≈ 74% sobre `#5C2525`).
  static const Color textSubtag = Color(0xBD5C2525);

  /// Micro-relevo do texto sobre o marfim.
  static const Color textShadow = Color(0xB8FFFFFF);

  /// Contorno da parede 3D de `avulsos` sobre creme (0,75px).
  static const Color avulsosWallContourOnCream = Color(0x386A2F2F);

  /// Contorno da parede 3D de `pes` sobre vinho escuro (0,75px).
  static const Color pesWallContourOnDark = Color(0x3DFFF8E1);

  /// Paleta 3D (light/base/wall) de [tone]; `null` para [PraiseTagTone.neutral].
  static PraiseTag3dPalette? paletteOf(PraiseTagTone tone) => switch (tone) {
    PraiseTagTone.coletanea4 => const PraiseTag3dPalette(
      light: Color(0xFFB6D08E),
      base: coletanea4,
      wall: Color(0xFF6C8645),
    ),
    PraiseTagTone.pes => const PraiseTag3dPalette(
      light: Color(0xFF2B3B5C),
      base: pes,
      wall: Color(0xFF060911),
    ),
    PraiseTagTone.coletanea5 => const PraiseTag3dPalette(
      light: Color(0xFF80A2BC),
      base: coletanea5,
      wall: Color(0xFF415D74),
    ),
    PraiseTagTone.cias => const PraiseTag3dPalette(
      light: Color(0xFFE72B2C),
      base: cias,
      wall: Color(0xFF8C0102),
    ),
    PraiseTagTone.avulsos => const PraiseTag3dPalette(
      light: Color(0xFFFFFFFF),
      base: avulsos,
      wall: Color(0xFFB8B2A8),
    ),
    PraiseTagTone.neutral => null,
  };
}
