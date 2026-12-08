import 'package:flutter/material.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../../reader_shared/presentation/widgets/reader_bottom_dock.dart';

/// Cores de uma variante claro/escuro do leitor de letras.
class LyricsReaderPalette {
  const LyricsReaderPalette({
    required this.background,
    required this.lyric,
    required this.title,
    required this.comment,
    required this.bibliaBackground,
    required this.bibliaBorder,
    required this.bibliaText,
  });

  final Color background;
  final Color lyric;
  final Color title;
  final Color comment;
  final Color bibliaBackground;
  final Color bibliaBorder;
  final Color bibliaText;
}

/// Claro/escuro **local ao leitor de letras**.
enum LyricsReaderMode {
  light,
  dark;

  LyricsReaderPalette get palette => switch (this) {
    LyricsReaderMode.light => LyricsReaderPalette(
      background: AppColors.card,
      lyric: AppColors.textDark,
      title: AppColors.title,
      comment: const Color(0xFF5C5C5C),
      bibliaBackground: AppColors.gold.withValues(alpha: 0.14),
      bibliaBorder: AppColors.gold.withValues(alpha: 0.35),
      bibliaText: AppColors.title,
    ),
    LyricsReaderMode.dark => LyricsReaderPalette(
      background: const Color(0xFF191414),
      lyric: const Color(0xFFF3F4F6),
      title: const Color(0xFFE5C068),
      comment: const Color(0xFFB0B0B0),
      bibliaBackground: const Color(0xFFE5C068).withValues(alpha: 0.10),
      bibliaBorder: const Color(0xFFE5C068).withValues(alpha: 0.28),
      bibliaText: const Color(0xFFE5C068),
    ),
  };

  ReaderDockPalette get dockPalette => switch (this) {
    LyricsReaderMode.light => const ReaderDockPalette(
      trayBackground: Color(0xFFF3EDE0),
      surface: Color(0xFFFFFDF7),
      border: Color(0x386A2F2F),
      foreground: Color(0xFF2C3E50),
      muted: Color(0xFF6B6B6B),
      accent: Color(0xFF6A2F2F),
      accentBackground: Color(0x1A6A2F2F),
      onAccent: Color(0xFFFFFFFF),
    ),
    LyricsReaderMode.dark => const ReaderDockPalette(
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

  LyricsReaderMode toggle() => this == LyricsReaderMode.light
      ? LyricsReaderMode.dark
      : LyricsReaderMode.light;

  String toStorageString() => name;

  static LyricsReaderMode? fromStorageString(String? value) => switch (value) {
    'light' => LyricsReaderMode.light,
    'dark' => LyricsReaderMode.dark,
    _ => null,
  };
}
