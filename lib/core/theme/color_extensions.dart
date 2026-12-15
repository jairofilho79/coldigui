import 'package:flutter/material.dart';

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
}
