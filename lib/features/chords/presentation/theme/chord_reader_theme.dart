import 'package:flutter/material.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../../reader_shared/presentation/widgets/reader_bottom_dock.dart';

/// Cores de uma variante do leitor de cifras.
class ChordReaderPalette {
  const ChordReaderPalette({
    required this.background,
    required this.lyric,
    required this.chord,
    required this.bar,
    required this.comment,
    required this.stripe,
    Color? chorusBorder,
    Color? chorusBackground,
    Color? introBorder,
    Color? introBackground,
  }) : chorusBorder = chorusBorder ?? chord,
       chorusBackground = chorusBackground ?? const Color(0x00000000),
       introBorder = introBorder ?? const Color(0x22888888),
       introBackground = introBackground ?? const Color(0x00000000);

  final Color background;
  final Color lyric;
  final Color chord;

  /// Vermelho da barra que marca a sílaba do acorde.
  final Color bar;

  final Color comment;

  /// Faixa alternada (zebra) das linhas de letra ímpares no leitor de cifras.
  final Color stripe;

  final Color chorusBorder;
  final Color chorusBackground;
  final Color introBorder;
  final Color introBackground;
}

/// Claro/escuro **local ao leitor de cifras**.
///
/// O app tem paleta litúrgica única ([AppColors]) e não tem dark mode global.
/// Este toggle não toca em [ThemeData] — vale só dentro do leitor.
enum ChordReaderMode {
  light,
  dark;

  /// Paleta fiel ao PDF oficial no modo claro e ao palco litúrgico no escuro.
  ChordReaderPalette get palette => switch (this) {
    ChordReaderMode.light => const ChordReaderPalette(
      background: Color(0xFFFFFFFF),
      lyric: Color(0xFF1F2937),
      chord: Color(0xFF9E1414),
      bar: Color(0xFFC62828),
      comment: Color(0xFF5C5C5C),
      stripe: Color(0xFFF1F3F5),
      chorusBorder: Color(0xFF9E1414),
      chorusBackground: Colors.transparent,
      introBorder: Color(0x2E9E1414),
      introBackground: Colors.transparent,
    ),
    ChordReaderMode.dark => const ChordReaderPalette(
      background: Color(0xFF191414),
      lyric: AppColors.textLight,
      chord: Color(0xFFE5C068),
      bar: Color(0xFFFF5252),
      comment: Color(0xFFB0B0B0),
      stripe: Color(0xFF26201E),
      chorusBorder: Color(0xFFE5C068),
      chorusBackground: Colors.transparent,
      introBorder: Color(0x33E5C068),
      introBackground: Colors.transparent,
    ),
  };

  /// Paleta do dock inferior unificado para este modo.
  ReaderDockPalette get dockPalette => switch (this) {
    ChordReaderMode.light => const ReaderDockPalette(
      trayBackground: Color(0xFFF7F5F0),
      surface: Color(0xFFFFFFFF),
      border: Color(0x339E1414),
      foreground: Color(0xFF1F2937),
      muted: Color(0xFF6B7280),
      accent: Color(0xFF9E1414),
      accentBackground: Color(0x1A9E1414),
      onAccent: Color(0xFFFFFFFF),
    ),
    ChordReaderMode.dark => const ReaderDockPalette(
      trayBackground: Color(0xFF141010),
      surface: Color(0xFF231B1A),
      border: Color(0x52E5C068),
      foreground: Color(0xFFF5F5F5),
      muted: Color(0xFFB0B0B0),
      accent: Color(0xFFE5C068),
      accentBackground: Color(0x29E5C068),
      onAccent: Color(0xFF191414),
    ),
  };

  ChordReaderMode toggle() => this == ChordReaderMode.light
      ? ChordReaderMode.dark
      : ChordReaderMode.light;

  /// Serializa para [StorageKeys.chordReaderMode].
  String toStorageString() => name;

  /// Restaura; `null` se inválido.
  static ChordReaderMode? fromStorageString(String? value) => switch (value) {
    'light' => ChordReaderMode.light,
    'dark' => ChordReaderMode.dark,
    _ => null,
  };
}
