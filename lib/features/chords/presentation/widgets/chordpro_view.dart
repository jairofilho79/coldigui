import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/chordpro_song.dart';
import '../../domain/usecases/transpose_chord.dart';
import '../../../reader_shared/presentation/utils/reader_column_paginator.dart';
import '../../../reader_shared/presentation/utils/reader_text_measure.dart';
import '../theme/chord_reader_theme.dart';
import '../utils/chord_label_spans.dart';
import '../utils/split_lines_for_columns.dart';
import '../utils/transpose_label_memo.dart';

/// Key da barra vermelha da célula [cellIndex] na linha [lineIndex].
ValueKey<String> chordBarKey(int lineIndex, int cellIndex) =>
    ValueKey<String>('chord-bar-$lineIndex-$cellIndex');

/// Key da faixa da [lyricIndex]-ésima linha de letra (mantida para compatibilidade de testes).
ValueKey<String> chordStripeKey(int lyricIndex) =>
    ValueKey<String>('chord-stripe-$lyricIndex');

/// Proporção entre o corpo do acorde e o da letra.
const _chordToLyricRatio = 13 / 16;

/// Espaço entre colunas no modo scroll legado de 2 colunas.
const _columnGap = 16.0;

final _inlineIntroLabelRe = RegExp(
  r'^(introdu[çc][aã]o|instrumentos|inst\.?|interl[uú]dio|intro|solo)\s*:?$',
  caseSensitive: false,
);

final _sectionHeadingRe = RegExp(
  r'^(coro(\s+\d+x)?|refr[aã]o(\s+\d+x)?|final|ponte|bridge|coda)$',
  caseSensitive: false,
);

final _commentEdgeTrimRe = RegExp(r'^[~*\s]+|[~*\s:]+$');

sealed class _ChordBlockDescriptor {
  const _ChordBlockDescriptor();
}

final class _ChordIntroDescriptor extends _ChordBlockDescriptor {
  const _ChordIntroDescriptor({
    required this.label,
    required this.chords,
    this.suffix = '',
  });

  final String label;
  final List<String> chords;

  /// Texto depois do último acorde da linha (ex.: `(2x)`, `(bis)`), como
  /// impresso no PDF logo após a sequência. Vazio quando a linha termina
  /// no acorde.
  final String suffix;
}

final class _ChordGapDescriptor extends _ChordBlockDescriptor {
  const _ChordGapDescriptor(this.height);

  final double height;
}

final class _ChordCommentDescriptor extends _ChordBlockDescriptor {
  const _ChordCommentDescriptor({
    required this.text,
    required this.isSectionHeading,
  });

  final String text;
  final bool isSectionHeading;
}

final class _ChordLyricDescriptor extends _ChordBlockDescriptor {
  const _ChordLyricDescriptor({
    required this.lineIndex,
    required this.lyricIndex,
    required this.cells,
    required this.isChordOnlyLine,
  });

  final int lineIndex;
  final int lyricIndex;
  final List<ChordCell> cells;
  final bool isChordOnlyLine;
}

bool _isChordOnlyLine(ChordProLine line) {
  if (line is! ChordProLyricLine) return false;
  return line.cells.isNotEmpty &&
      !line.cells.any((c) => c.text.trim().isNotEmpty) &&
      line.cells.any((c) => c.chord != null);
}

/// Linha de acordes da introdução/instrumentos tolerando o sufixo textual
/// depois do último acorde (`(2x)`, `(bis)`, `(4x)`...), como no PDF.
/// Devolve o sufixo aparado, ou `null` quando a linha não é só acordes
/// (+ sufixo final): texto em qualquer outra célula é letra de verdade e
/// a linha segue o caminho genérico de duas fileiras.
String? _introChordLineSuffix(ChordProLine line) {
  if (line is! ChordProLyricLine) return null;
  final cells = line.cells;
  if (cells.isEmpty || !cells.any((c) => c.chord != null)) return null;
  for (var k = 0; k < cells.length - 1; k++) {
    if (cells[k].text.trim().isNotEmpty) return null;
  }
  return cells.last.text.trim();
}

List<_ChordBlockDescriptor> _buildChordDescriptors({
  required ChordProSong song,
  required double fontSize,
  required int semitones,
  required bool preferFlats,
  TransposeLabelMemo? memo,

  /// Paridade inicial da zebra (scroll legado de 2 colunas: a coluna da
  /// direita continua a contagem da esquerda, sem reiniciar).
  int lyricIndexOffset = 0,
}) {
  String resolveChord(String chord) =>
      memo?.label(chord, semitones, preferFlats: preferFlats) ??
      transposeChordLabel(chord, semitones, preferFlats: preferFlats);

  final lines = song.lines;
  final out = <_ChordBlockDescriptor>[];
  var lyricIndex = lyricIndexOffset;
  var i = 0;
  while (i < lines.length) {
    final line = lines[i];

    // Mescla rótulo de Introdução/Instrumentos com linha(s) só de acordes
    // imediatamente abaixo, mantendo a estética compacta em linha única do PDF.
    // O sufixo depois do último acorde (`(2x)`) não desclassifica a linha:
    // sem isso, `Introdução: [A] ... [E] (2x)` caía no layout genérico de
    // duas fileiras (rótulo numa fileira, acordes espaçados na outra)
    // enquanto `Instrumentos: [A] ... [E] [A]` renderizava inline.
    if (line is ChordProCommentLine &&
        _inlineIntroLabelRe.hasMatch(line.text.trim()) &&
        i + 1 < lines.length &&
        _introChordLineSuffix(lines[i + 1]) != null) {
      final rawLabel = line.text.trim();
      final labelText = rawLabel.endsWith(':') ? rawLabel : '$rawLabel:';
      final chords = <String>[];
      var suffix = '';
      var j = i + 1;
      while (j < lines.length) {
        final lineSuffix = _introChordLineSuffix(lines[j]);
        if (lineSuffix == null) break;
        final chordLine = lines[j] as ChordProLyricLine;
        for (final cell in chordLine.cells) {
          if (cell.chord != null) {
            chords.add(resolveChord(cell.chord!));
          }
        }
        suffix = lineSuffix;
        j++;
        // Um sufixo encerra a sequência: o que vem depois já é outra linha.
        if (lineSuffix.isNotEmpty) break;
      }
      out.add(
        _ChordIntroDescriptor(label: labelText, chords: chords, suffix: suffix),
      );
      i = j;
      continue;
    }

    switch (line) {
      case ChordProStanzaBreak():
        out.add(_ChordGapDescriptor(fontSize * 0.72));
      case ChordProCommentLine(:final text):
        final trimmed = text.trim();
        final normalized = trimmed.toLowerCase().replaceAll(
          _commentEdgeTrimRe,
          '',
        );
        final isSection = _sectionHeadingRe.hasMatch(normalized);
        final display =
            (normalized == 'coro' ||
                normalized == 'refrão' ||
                normalized == 'refrao')
            ? 'Coro'
            : trimmed;
        out.add(
          _ChordCommentDescriptor(text: display, isSectionHeading: isSection),
        );
      case ChordProLyricLine(:final cells):
        out.add(
          _ChordLyricDescriptor(
            lineIndex: i,
            lyricIndex: lyricIndex++,
            cells: cells,
            isChordOnlyLine: _isChordOnlyLine(line),
          ),
        );
    }
    i++;
  }
  return out;
}

Widget _buildDescriptorWidget(
  _ChordBlockDescriptor descriptor, {
  required ChordReaderPalette palette,
  required double fontSize,
  required int semitones,
  required bool preferFlats,
  required TextStyle lyricStyle,
  required TextStyle chordStyle,
  TransposeLabelMemo? memo,
}) {
  return switch (descriptor) {
    _ChordIntroDescriptor(:final label, :final chords, :final suffix) =>
      _InlineIntroChordsRow(
        label: label,
        chords: chords,
        suffix: suffix,
        fontSize: fontSize,
        palette: palette,
      ),
    _ChordGapDescriptor(:final height) => SizedBox(height: height),
    _ChordCommentDescriptor(:final text, :final isSectionHeading) =>
      _SectionOrCommentLine(
        text: text,
        isSectionHeading: isSectionHeading,
        fontSize: fontSize,
        palette: palette,
      ),
    _ChordLyricDescriptor(
      :final lineIndex,
      :final lyricIndex,
      :final cells,
      :final isChordOnlyLine,
    ) =>
      _ChordLyricRow(
        lineIndex: lineIndex,
        lyricIndex: lyricIndex,
        cells: cells,
        palette: palette,
        lyricStyle: lyricStyle,
        chordStyle: chordStyle,
        semitones: semitones,
        preferFlats: preferFlats,
        memo: memo,
        isChordOnlyLine: isChordOnlyLine,
      ),
  };
}

/// Constrói blocos mensurados de cifra no estilo PDF oficial para paginação
/// (`1..4` colunas) ou rolagem.
List<PaginatedBlock<Widget>> buildChordPaginatedBlocks({
  required ChordProSong song,
  required ChordReaderPalette palette,
  required double fontSize,
  required int semitones,
  required double columnWidth,
  required TextScaler textScaler,
  TransposeLabelMemo? memo,
}) {
  final lyricStyle = TextStyle(
    fontFamily: AppTypography.sansFamily,
    fontSize: fontSize,
    height: 1.28,
    fontWeight: FontWeight.w500,
    color: palette.lyric,
  );
  final chordStyle = TextStyle(
    fontFamily: AppTypography.sansFamily,
    fontSize: fontSize * _chordToLyricRatio,
    height: 1.18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: palette.chord,
  );

  final preferFlats = preferFlatsForKey(song.key, semitones);
  final descriptors = _buildChordDescriptors(
    song: song,
    fontSize: fontSize,
    semitones: semitones,
    preferFlats: preferFlats,
    memo: memo,
  );

  String resolveChord(String chord) =>
      memo?.label(chord, semitones, preferFlats: preferFlats) ??
      transposeChordLabel(chord, semitones, preferFlats: preferFlats);

  return [
    for (final descriptor in descriptors)
      switch (descriptor) {
        _ChordIntroDescriptor(:final label, :final chords, :final suffix) =>
          PaginatedBlock(
            item: _buildDescriptorWidget(
              descriptor,
              palette: palette,
              fontSize: fontSize,
              semitones: semitones,
              preferFlats: preferFlats,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
              memo: memo,
            ),
            height: _measureInlineIntroHeight(
              label: label,
              chords: chords,
              suffix: suffix,
              fontSize: fontSize,
              columnWidth: columnWidth,
              textScaler: textScaler,
            ),
            keepWithNext: true,
          ),
        _ChordGapDescriptor(:final height) => PaginatedBlock(
          item: SizedBox(height: height),
          height: height,
        ),
        _ChordCommentDescriptor(:final text, :final isSectionHeading) =>
          PaginatedBlock(
            item: _buildDescriptorWidget(
              descriptor,
              palette: palette,
              fontSize: fontSize,
              semitones: semitones,
              preferFlats: preferFlats,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
              memo: memo,
            ),
            height: _measureCommentHeight(
              text: text,
              isSectionHeading: isSectionHeading,
              fontSize: fontSize,
              columnWidth: columnWidth,
              textScaler: textScaler,
            ),
            keepWithNext: isSectionHeading,
          ),
        _ChordLyricDescriptor(:final cells, :final isChordOnlyLine) =>
          PaginatedBlock(
            item: _buildDescriptorWidget(
              descriptor,
              palette: palette,
              fontSize: fontSize,
              semitones: semitones,
              preferFlats: preferFlats,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
              memo: memo,
            ),
            height: _measureLyricLineHeight(
              cells: cells,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
              resolveChord: resolveChord,
              isChordOnlyLine: isChordOnlyLine,
              columnWidth: columnWidth,
              textScaler: textScaler,
            ),
          ),
      },
  ];
}

/// Renderiza [song] com acorde sobre sílaba e barra rubi no ponto de troca,
/// alinhado à tipografia limpa do PDF oficial.
class ChordProView extends StatelessWidget {
  const ChordProView({
    required this.song,
    required this.palette,
    this.fontSize = 16,
    this.semitones = 0,
    this.memo,
    this.columns = 1,
    super.key,
  });

  final ChordProSong song;
  final ChordReaderPalette palette;

  /// Corpo da letra; o acorde acompanha por [_chordToLyricRatio].
  final double fontSize;

  /// Semitons de transposição aplicados aos rótulos.
  final int semitones;

  /// Memo opcional de [transposeChordLabel] (A14).
  final TransposeLabelMemo? memo;

  /// 1 (padrão) ou 2 colunas no modo scroll legado / preview.
  final int columns;

  @override
  Widget build(BuildContext context) {
    final preferFlats = preferFlatsForKey(song.key, semitones);
    final lyricStyle = TextStyle(
      fontFamily: AppTypography.sansFamily,
      fontSize: fontSize,
      height: 1.28,
      fontWeight: FontWeight.w500,
      color: palette.lyric,
    );
    final chordStyle = TextStyle(
      fontFamily: AppTypography.sansFamily,
      fontSize: fontSize * _chordToLyricRatio,
      height: 1.18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      color: palette.chord,
    );

    if (columns == 2) {
      final split = splitLinesForColumns(song.lines);
      if (split.right.isNotEmpty) {
        final leftSong = ChordProSong(
          title: song.title,
          subtitle: song.subtitle,
          key: song.key,
          rhythm: song.rhythm,
          artist: song.artist,
          lines: split.left,
        );
        final rightSong = ChordProSong(
          title: song.title,
          subtitle: song.subtitle,
          key: song.key,
          rhythm: song.rhythm,
          artist: song.artist,
          lines: split.right,
        );
        final leftDescriptors = _buildChordDescriptors(
          song: leftSong,
          fontSize: fontSize,
          semitones: semitones,
          preferFlats: preferFlats,
          memo: memo,
        );
        final leftLyricCount = leftDescriptors
            .whereType<_ChordLyricDescriptor>()
            .length;
        final rightDescriptors = _buildChordDescriptors(
          song: rightSong,
          fontSize: fontSize,
          semitones: semitones,
          preferFlats: preferFlats,
          memo: memo,
          lyricIndexOffset: leftLyricCount,
        );

        return SliverCrossAxisGroup(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.only(right: _columnGap / 2),
              sliver: SliverList.builder(
                itemCount: leftDescriptors.length,
                itemBuilder: (context, index) => _buildDescriptorWidget(
                  leftDescriptors[index],
                  palette: palette,
                  fontSize: fontSize,
                  semitones: semitones,
                  preferFlats: preferFlats,
                  lyricStyle: lyricStyle,
                  chordStyle: chordStyle,
                  memo: memo,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(left: _columnGap / 2),
              sliver: SliverList.builder(
                itemCount: rightDescriptors.length,
                itemBuilder: (context, index) => _buildDescriptorWidget(
                  rightDescriptors[index],
                  palette: palette,
                  fontSize: fontSize,
                  semitones: semitones,
                  preferFlats: preferFlats,
                  lyricStyle: lyricStyle,
                  chordStyle: chordStyle,
                  memo: memo,
                ),
              ),
            ),
          ],
        );
      }
    }

    final descriptors = _buildChordDescriptors(
      song: song,
      fontSize: fontSize,
      semitones: semitones,
      preferFlats: preferFlats,
      memo: memo,
    );

    return SliverList.builder(
      itemCount: descriptors.length,
      itemBuilder: (context, index) => _buildDescriptorWidget(
        descriptors[index],
        palette: palette,
        fontSize: fontSize,
        semitones: semitones,
        preferFlats: preferFlats,
        lyricStyle: lyricStyle,
        chordStyle: chordStyle,
        memo: memo,
      ),
    );
  }
}

class _InlineIntroChordsRow extends StatelessWidget {
  const _InlineIntroChordsRow({
    required this.label,
    required this.chords,
    this.suffix = '',
    required this.fontSize,
    required this.palette,
  });

  final String label;
  final List<String> chords;

  /// Sufixo depois do último acorde (`(2x)`, `(bis)`), na cor da letra
  /// como no PDF. Vazio quando a sequência termina no acorde.
  final String suffix;
  final double fontSize;
  final ChordReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    final introSize = fontSize * 0.94;
    final labelStyle = TextStyle(
      fontFamily: AppTypography.sansFamily,
      fontSize: introSize,
      fontWeight: FontWeight.w700,
      fontStyle: FontStyle.italic,
      height: 1.3,
      color: palette.lyric,
    );
    final chordStyle = TextStyle(
      fontFamily: AppTypography.sansFamily,
      fontSize: introSize,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: palette.chord,
    );
    final sepStyle = TextStyle(
      fontFamily: AppTypography.sansFamily,
      fontSize: introSize,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: palette.lyric,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 2,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(label, style: labelStyle),
          ),
          for (var k = 0; k < chords.length; k++) ...[
            ChordLabelText(label: chords[k], style: chordStyle),
            if (k < chords.length - 1) Text(', ', style: sepStyle),
          ],
          if (suffix.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(suffix, style: sepStyle),
          ],
        ],
      ),
    );
  }
}

class _SectionOrCommentLine extends StatelessWidget {
  const _SectionOrCommentLine({
    required this.text,
    required this.isSectionHeading,
    required this.fontSize,
    required this.palette,
  });

  final String text;
  final bool isSectionHeading;
  final double fontSize;
  final ChordReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    if (isSectionHeading) {
      return Padding(
        padding: EdgeInsets.only(top: fontSize * 0.45, bottom: fontSize * 0.25),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: AppTypography.sansFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.italic,
            color: palette.lyric,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 3, bottom: 5),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTypography.sansFamily,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
          fontSize: fontSize * 0.875,
          color: palette.comment,
        ),
      ),
    );
  }
}

class _ChordLyricRow extends StatelessWidget {
  const _ChordLyricRow({
    required this.lineIndex,
    required this.lyricIndex,
    required this.cells,
    required this.palette,
    required this.lyricStyle,
    required this.chordStyle,
    required this.semitones,
    required this.preferFlats,
    required this.memo,
    required this.isChordOnlyLine,
  });

  final int lineIndex;
  final int lyricIndex;
  final List<ChordCell> cells;
  final ChordReaderPalette palette;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;
  final int semitones;
  final bool preferFlats;
  final TransposeLabelMemo? memo;
  final bool isChordOnlyLine;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: lyricIndex.isOdd ? chordStripeKey(lyricIndex) : null,
      width: double.infinity,
      color: lyricIndex.isOdd ? palette.stripe : null,
      padding: EdgeInsets.symmetric(
        horizontal: 2,
        vertical: isChordOnlyLine ? 2.5 : 2,
      ),
      child: Wrap(
        crossAxisAlignment: isChordOnlyLine
            ? WrapCrossAlignment.start
            : WrapCrossAlignment.end,
        runSpacing: isChordOnlyLine ? 4 : 2,
        children: [
          for (var j = 0; j < cells.length; j++)
            _ChordCellView(
              cell: cells[j],
              barKey: chordBarKey(lineIndex, j),
              barColor: palette.bar,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
              semitones: semitones,
              preferFlats: preferFlats,
              memo: memo,
              isChordOnlyLine: isChordOnlyLine,
              isLastCell: j == cells.length - 1,
            ),
        ],
      ),
    );
  }
}

/// Espaçamento horizontal após um acorde suspenso (sem letra embaixo).
double _computeSuspendedSpacing(String text, double chordFontSize) {
  final base = math.max(16.0, chordFontSize * 1.25);
  final spaceCount = text.replaceAll('\t', '    ').length;
  if (spaceCount <= 1) {
    return base;
  }
  return base + (spaceCount - 1) * (chordFontSize * 0.5);
}

class _ChordCellView extends StatelessWidget {
  const _ChordCellView({
    required this.cell,
    required this.barKey,
    required this.barColor,
    required this.lyricStyle,
    required this.chordStyle,
    required this.semitones,
    required this.preferFlats,
    required this.memo,
    this.isChordOnlyLine = false,
    this.isLastCell = false,
  });

  final ChordCell cell;
  final ValueKey<String> barKey;
  final Color barColor;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;
  final int semitones;
  final bool preferFlats;
  final TransposeLabelMemo? memo;
  final bool isChordOnlyLine;
  final bool isLastCell;

  @override
  Widget build(BuildContext context) {
    final chord = cell.chord;
    final label = chord == null
        ? ''
        : (memo?.label(chord, semitones, preferFlats: preferFlats) ??
              transposeChordLabel(chord, semitones, preferFlats: preferFlats));

    final isSuspended = chord != null && cell.text.trim().isEmpty;
    final fontSize = chordStyle.fontSize ?? 13.0;

    // Rótulo solto mora antes da sílaba, como no PDF: nasce na borda
    // esquerda da célula e os espaços iniciais da célula são o recuo da
    // sílaba (a espera depois da troca). Quem codifica a duração dessa
    // espera é o `.chord` (espaços depois do token); o leitor não apara
    // nem ancora — só preserva.
    final lyricText = cell.text;
    const labelOffset = 0.0;

    var rightSpacing = 0.0;
    if (!isLastCell && chord != null) {
      if (isSuspended) {
        // Suspenso (sem sílaba embaixo): mantém o fôlego mínimo anti-colisão
        // entre rótulos consecutivos, crescendo com os espaços escritos.
        rightSpacing = _computeSuspendedSpacing(cell.text, fontSize);
      } else {
        // Não-suspenso: os espaços finais contam uma vez, literais. O avanço
        // da célula é no mínimo o fim do rótulo + esses espaços, para o
        // próximo rótulo nunca nascer colado neste quando ele é mais largo
        // que a letra da célula.
        final trimmed = cell.text.trimRight();
        final trailing = cell.text.substring(trimmed.length);
        if (trailing.isNotEmpty) {
          final trailingW = measureTextSize(
            TextSpan(
              text: trailing.replaceAll('\t', '    '),
              style: lyricStyle,
            ),
            textScaler: MediaQuery.textScalerOf(context),
          ).width;
          final effectiveChordW =
              (measureTextSize(
                TextSpan(text: label, style: chordStyle),
                textScaler: MediaQuery.textScalerOf(context),
              ).width) +
              labelOffset;
          final lyricW = measureTextSize(
            TextSpan(text: lyricText, style: lyricStyle),
            textScaler: MediaQuery.textScalerOf(context),
          ).width;
          final advance = math.max(lyricW, effectiveChordW + trailingW);
          final colWidth = math.max(effectiveChordW, lyricW);
          rightSpacing = math.max(0.0, advance - colWidth);
        }
      }
    }

    if (isChordOnlyLine) {
      final chordWidget = ChordLabelText(label: label, style: chordStyle);
      if (rightSpacing > 0) {
        return Padding(
          padding: EdgeInsets.only(right: rightSpacing),
          child: chordWidget,
        );
      }
      return chordWidget;
    }

    final lyric = Text(
      lyricText,
      style: lyricStyle,
      softWrap: cell.chord == null,
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(left: labelOffset),
            child: ChordLabelText(label: label, style: chordStyle),
          )
        else
          Text('', style: chordStyle, softWrap: false),
        if (cell.attached)
          Container(
            key: barKey,
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: barColor, width: 1.6)),
            ),
            child: lyric,
          )
        else
          lyric,
      ],
    );

    if (rightSpacing > 0) {
      return Padding(
        padding: EdgeInsets.only(right: rightSpacing),
        child: content,
      );
    }
    return content;
  }
}

double _measureInlineIntroHeight({
  required String label,
  required List<String> chords,
  String suffix = '',
  required double fontSize,
  required double columnWidth,
  required TextScaler textScaler,
}) {
  final introSize = fontSize * 0.94;
  final suffixPart = suffix.isEmpty ? '' : ' $suffix';
  final fullText = '$label ${chords.join(', ')}$suffixPart';
  final h = measureTextHeight(
    TextSpan(
      text: fullText,
      style: TextStyle(
        fontFamily: AppTypography.sansFamily,
        fontSize: introSize,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
    ),
    maxWidth: math.max(40, columnWidth),
    textScaler: textScaler,
  );
  return h + 12.0;
}

double _measureCommentHeight({
  required String text,
  required bool isSectionHeading,
  required double fontSize,
  required double columnWidth,
  required TextScaler textScaler,
}) {
  final h = measureTextHeight(
    TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: AppTypography.sansFamily,
        fontSize: isSectionHeading ? fontSize : fontSize * 0.875,
        fontWeight: isSectionHeading ? FontWeight.w700 : FontWeight.w600,
        fontStyle: FontStyle.italic,
      ),
    ),
    maxWidth: math.max(40, columnWidth),
    textScaler: textScaler,
  );
  final vPad = isSectionHeading ? (fontSize * 0.70) : 8.0;
  return h + vPad + 3.0;
}

/// Largura natural de uma célula no modelo de avanço do renderizador:
/// `max(chordW, lyricW) + rightSpacing`, espaços finais literais uma vez e
/// suspensos via [_computeSuspendedSpacing]. Compartilhado entre a medição
/// de altura paginada e o auto-fit — uma segunda régua divergiria do que o
/// [_ChordCellView] realmente ocupa.
///
/// Com [wrapWidth], células sem acorde medem como o par quebra ao caber nessa
/// largura ([lyricLines] > 1); sem ele, a largura é a frase inteira sem quebra.
({double width, int lyricLines}) _measureChordCellWidth({
  required ChordCell cell,
  required bool isLastCell,
  required bool isChordOnlyLine,
  required TextStyle lyricStyle,
  required TextStyle chordStyle,
  required String Function(String chord) resolveChord,
  required TextScaler textScaler,
  double? wrapWidth,
}) {
  final chord = cell.chord;
  final label = chord == null ? '' : resolveChord(chord);
  final isSuspended = chord != null && cell.text.trim().isEmpty;

  var chordW = 0.0;
  if (label.isNotEmpty) {
    chordW = measureTextSize(
      TextSpan(text: label, style: chordStyle),
      textScaler: textScaler,
    ).width;
  }

  // Sem âncora no build: rótulo solto na borda da célula e espaços
  // iniciais preservados como recuo da sílaba (espelha _ChordCellView).
  final displayText = cell.text;

  var lyricW = 0.0;
  var lyricLines = 1;
  if (!isChordOnlyLine && cell.text.isNotEmpty) {
    if (chord == null && wrapWidth != null) {
      final metrics = measureTextMetrics(
        TextSpan(text: cell.text, style: lyricStyle),
        maxWidth: wrapWidth,
        textScaler: textScaler,
      );
      lyricW = metrics.width;
      lyricLines = metrics.lineCount;
    } else {
      lyricW =
          measureTextSize(
            TextSpan(text: displayText, style: lyricStyle),
            textScaler: textScaler,
          ).width +
          (cell.attached ? 2.0 : 0.0);
    }
  }

  var rightSpacing = 0.0;
  if (!isLastCell && chord != null) {
    if (isSuspended) {
      rightSpacing = _computeSuspendedSpacing(
        cell.text,
        chordStyle.fontSize ?? 13.0,
      );
    } else {
      final trimmed = cell.text.trimRight();
      final trailing = cell.text.substring(trimmed.length);
      if (trailing.isNotEmpty) {
        final trailingW = measureTextSize(
          TextSpan(text: trailing.replaceAll('\t', '    '), style: lyricStyle),
          textScaler: textScaler,
        ).width;
        final advance = math.max(lyricW, chordW + trailingW);
        final colWidth = math.max(chordW, lyricW);
        rightSpacing = math.max(0.0, advance - colWidth);
      }
    }
  }

  final width =
      (isChordOnlyLine ? chordW : math.max(chordW, lyricW)) + rightSpacing;
  return (width: width, lyricLines: lyricLines);
}

/// Tamanho absoluto em que a maior frase de [song] encaixa exatamente em
/// [availableWidth] (largura útil da coluna, já sem o padding da linha),
/// medindo no tamanho de referência [referenceFontSize] com os acordes já
/// transpostos. `null` quando não há linha de letra para medir.
double? computeChordAutoFitFontSize({
  required ChordProSong song,
  required double referenceFontSize,
  required double availableWidth,
  required int semitones,
  required TextScaler textScaler,
  TransposeLabelMemo? memo,
}) {
  if (availableWidth <= 0 || referenceFontSize <= 0) return null;

  final lyricStyle = TextStyle(
    fontFamily: AppTypography.sansFamily,
    fontSize: referenceFontSize,
    height: 1.28,
    fontWeight: FontWeight.w500,
  );
  final chordStyle = TextStyle(
    fontFamily: AppTypography.sansFamily,
    fontSize: referenceFontSize * _chordToLyricRatio,
    height: 1.18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  final preferFlats = preferFlatsForKey(song.key, semitones);
  String resolveChord(String chord) =>
      memo?.label(chord, semitones, preferFlats: preferFlats) ??
      transposeChordLabel(chord, semitones, preferFlats: preferFlats);

  final descriptors = _buildChordDescriptors(
    song: song,
    fontSize: referenceFontSize,
    semitones: semitones,
    preferFlats: preferFlats,
    memo: memo,
  );

  var widest = 0.0;
  var hasTextLine = false;
  for (final descriptor in descriptors.whereType<_ChordLyricDescriptor>()) {
    if (!descriptor.isChordOnlyLine) hasTextLine = true;
    var lineW = 0.0;
    for (var j = 0; j < descriptor.cells.length; j++) {
      lineW += _measureChordCellWidth(
        cell: descriptor.cells[j],
        isLastCell: j == descriptor.cells.length - 1,
        isChordOnlyLine: descriptor.isChordOnlyLine,
        lyricStyle: lyricStyle,
        chordStyle: chordStyle,
        resolveChord: resolveChord,
        textScaler: textScaler,
      ).width;
    }
    widest = math.max(widest, lineW);
  }

  if (!hasTextLine || widest <= 0) return null;
  // Margem de 3%: a soma medida por TextPainter e a soma dos boxes do
  // layout real (bordas de acorde encostado, placeholders de célula)
  // divergem em ~1–2% — sem a margem, a maior frase quebra por uma célula.
  return referenceFontSize * (availableWidth / widest) * 0.97;
}

double _measureLyricLineHeight({
  required List<ChordCell> cells,
  required TextStyle lyricStyle,
  required TextStyle chordStyle,
  required String Function(String chord) resolveChord,
  required bool isChordOnlyLine,
  required double columnWidth,
  required TextScaler textScaler,
}) {
  final availW = math.max(40.0, columnWidth - 4.0);
  final chordSize = chordStyle.fontSize ?? 13.0;
  final chordTopPad = chordSize * 0.14;
  final chordRowH =
      textScaler.scale(chordSize) * (chordStyle.height ?? 1.18) + chordTopPad;
  final lyricRowH =
      textScaler.scale(lyricStyle.fontSize ?? 16.0) *
      (lyricStyle.height ?? 1.28);
  final singleRowH = isChordOnlyLine ? chordRowH : (chordRowH + lyricRowH);

  var rows = 1;
  var currentRowW = 0.0;

  for (var j = 0; j < cells.length; j++) {
    final measured = _measureChordCellWidth(
      cell: cells[j],
      isLastCell: j == cells.length - 1,
      isChordOnlyLine: isChordOnlyLine,
      lyricStyle: lyricStyle,
      chordStyle: chordStyle,
      resolveChord: resolveChord,
      textScaler: textScaler,
      wrapWidth: availW,
    );
    final cellW = measured.width;
    if (currentRowW > 0 && currentRowW + cellW > availW) {
      rows++;
      currentRowW = cellW;
    } else {
      currentRowW += cellW;
    }
    if (measured.lyricLines > 1) {
      rows += measured.lyricLines - 1;
    }
  }

  final runSpacing = isChordOnlyLine ? 4.0 : 2.0;
  final verticalPadding = isChordOnlyLine ? 5.0 : 4.0;
  return rows * singleRowH + (rows - 1) * runSpacing + verticalPadding + 3.0;
}
