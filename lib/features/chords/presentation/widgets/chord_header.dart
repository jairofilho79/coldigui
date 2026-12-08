import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/chordpro_song.dart';
import '../../domain/usecases/transpose_chord.dart';
import '../theme/chord_reader_theme.dart';

/// Título e metadados (subtítulo, tom já transposto, ritmo, artista).
///
/// Componente reutilizável compartilhado entre o leitor final ([ChordReaderScreen])
/// e a pré-visualização de sugestões ([ExtractedChordEditor]).
class ChordHeader extends StatelessWidget {
  const ChordHeader({
    required this.song,
    required this.semitones,
    required this.palette,
    this.compact = false,
    this.pageIndicator,
    super.key,
  });

  final ChordProSong song;
  final int semitones;
  final ChordReaderPalette palette;

  /// Versão compacta horizontal para o topo de página do leitor refatorado.
  final bool compact;

  /// Rótulo opcional `pág/total` exibido nas páginas 2+ do modo paginado.
  final String? pageIndicator;

  String get _transposedKey => transposeKeyLabel(song.key, semitones);

  String get _meta {
    return [
      if (song.subtitle.isNotEmpty) song.subtitle,
      if (_transposedKey.isNotEmpty) _transposedKey,
      if (song.rhythm.isNotEmpty) song.rhythm,
      if (song.artist.isNotEmpty) song.artist,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _buildCompact(context);
    }

    final meta = _meta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (song.title.isNotEmpty)
          Text(
            song.title,
            style: const TextStyle(
              fontFamily: AppTypography.garamondFamily,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ).copyWith(color: palette.chord),
          ),
        if (meta.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(
              meta,
              style: AppTypography.label.copyWith(
                color: palette.comment,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCompact(BuildContext context) {
    final keyText = _transposedKey;
    final subParts = [
      if (song.subtitle.isNotEmpty) '#${song.subtitle}',
      if (song.rhythm.isNotEmpty) song.rhythm,
    ].join(' · ');

    if (pageIndicator != null) {
      return Container(
        padding: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: palette.comment.withValues(alpha: 0.2),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                [
                  if (song.title.isNotEmpty) song.title.toUpperCase(),
                  if (song.subtitle.isNotEmpty) '#${song.subtitle}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: palette.comment,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (keyText.isNotEmpty) ...[
              Text(
                keyText,
                style: AppTypography.label.copyWith(
                  color: palette.chord,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              pageIndicator!,
              style: AppTypography.label.copyWith(
                color: palette.comment,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: palette.comment.withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text.rich(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              TextSpan(
                children: [
                  if (song.title.isNotEmpty)
                    TextSpan(
                      text: song.title.toUpperCase(),
                      style: AppTypography.label.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        color: palette.lyric,
                      ),
                    ),
                  if (subParts.isNotEmpty)
                    TextSpan(
                      text: '  $subParts',
                      style: AppTypography.label.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: palette.comment,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (keyText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                keyText,
                style: AppTypography.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: palette.chord,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
