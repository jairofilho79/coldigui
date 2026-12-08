import 'package:crisp_notation/crisp_notation.dart'
    hide Interval, Key, PageMetrics;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';

/// Tons de papel para leitura no Estilo C (Palco & Culto Limpo).
enum ScorePaperTone {
  ivory,
  white,
  night;

  ScorePaperTone get next => switch (this) {
    ScorePaperTone.ivory => ScorePaperTone.white,
    ScorePaperTone.white => ScorePaperTone.night,
    ScorePaperTone.night => ScorePaperTone.ivory,
  };

  ScorePaperPalette get palette => switch (this) {
    ScorePaperTone.ivory => ScorePaperPalette(
      deskColor: const Color(0xFFECE4D7),
      paperColor: const Color(0xFFFFFDF7),
      paperBorder: const Color(0xFFDAD0BE),
      titleColor: AppColors.title,
      subtitleColor: const Color(0xFF715E57),
      badgeBg: AppColors.card,
      badgeBorder: const Color(0xFFD9C59A),
      badgeFg: AppColors.title,
      activeMeasureFill: const Color(0x14D4AF37),
      loopFill: const Color(0x1AD4AF37),
      loopBorder: const Color(0xFFD4AF37),
      loopBadgeBg: const Color(0xFFD4AF37),
      loopBadgeFg: const Color(0xFF2B1716),
      notationTheme: CrispNotationTheme(
        staffColor: const Color(0xFF2B211E),
        noteColor: const Color(0xFF1A1412),
        highlightColor: const Color(0xFFB8860B),
        textFontFamily: AppTypography.sansFamily,
      ),
    ),
    ScorePaperTone.white => ScorePaperPalette(
      deskColor: const Color(0xFFE7E5E4),
      paperColor: const Color(0xFFFFFFFF),
      paperBorder: const Color(0xFFD6D3D1),
      titleColor: const Color(0xFF1F2937),
      subtitleColor: const Color(0xFF57534E),
      badgeBg: const Color(0xFFF5F5F4),
      badgeBorder: const Color(0xFFD6D3D1),
      badgeFg: const Color(0xFF9E1414),
      activeMeasureFill: const Color(0x129E1414),
      loopFill: const Color(0x149E1414),
      loopBorder: const Color(0xFF9E1414),
      loopBadgeBg: const Color(0xFF9E1414),
      loopBadgeFg: const Color(0xFFFFFFFF),
      notationTheme: CrispNotationTheme(
        staffColor: const Color(0xFF222222),
        noteColor: const Color(0xFF111111),
        highlightColor: const Color(0xFF9E1414),
        textFontFamily: AppTypography.sansFamily,
      ),
    ),
    ScorePaperTone.night => ScorePaperPalette(
      deskColor: const Color(0xFF140F0E),
      paperColor: const Color(0xFF1E1716),
      paperBorder: const Color(0xFF473330),
      titleColor: const Color(0xFFFFF8E1),
      subtitleColor: const Color(0xFFD9C2B6),
      badgeBg: const Color(0xFF2B1716),
      badgeBorder: const Color(0xFF8C6D2E),
      badgeFg: AppColors.goldLight,
      activeMeasureFill: const Color(0x1FE5C068),
      loopFill: const Color(0x1CE5C068),
      loopBorder: const Color(0xFFE5C068),
      loopBadgeBg: const Color(0xFFE5C068),
      loopBadgeFg: const Color(0xFF1E1716),
      notationTheme: CrispNotationTheme(
        staffColor: const Color(0xFFD7C8B8),
        noteColor: const Color(0xFFF6EFE6),
        highlightColor: const Color(0xFFE5C068),
        textFontFamily: AppTypography.sansFamily,
      ),
    ),
  };

  String label({required bool isPortuguese}) => switch (this) {
    ScorePaperTone.ivory => isPortuguese ? 'Marfim' : 'Ivory',
    ScorePaperTone.white => isPortuguese ? 'Branco' : 'White',
    ScorePaperTone.night => isPortuguese ? 'Noturno' : 'Night',
  };
}

class ScorePaperPalette {
  const ScorePaperPalette({
    required this.deskColor,
    required this.paperColor,
    required this.paperBorder,
    required this.titleColor,
    required this.subtitleColor,
    required this.badgeBg,
    required this.badgeBorder,
    required this.badgeFg,
    required this.activeMeasureFill,
    required this.loopFill,
    required this.loopBorder,
    required this.loopBadgeBg,
    required this.loopBadgeFg,
    required this.notationTheme,
  });

  final Color deskColor;
  final Color paperColor;
  final Color paperBorder;
  final Color titleColor;
  final Color subtitleColor;
  final Color badgeBg;
  final Color badgeBorder;
  final Color badgeFg;
  final Color activeMeasureFill;
  final Color loopFill;
  final Color loopBorder;
  final Color loopBadgeBg;
  final Color loopBadgeFg;
  final CrispNotationTheme notationTheme;
}
