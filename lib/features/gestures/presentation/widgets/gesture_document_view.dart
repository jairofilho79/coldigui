import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../reader_shared/presentation/utils/reader_column_paginator.dart';
import '../../../reader_shared/presentation/utils/reader_text_measure.dart';
import '../../domain/entities/gesture_dictionary.dart';
import '../../domain/entities/gesture_document.dart';
import '../theme/gesture_reader_palette.dart';
import 'chorus_block_view.dart';
import 'final_section_view.dart';
import 'gesture_card_tile.dart';
import 'instruction_card_view.dart';
import 'link_block_view.dart';
import 'repeat_block_view.dart';
import 'section_label_view.dart';
import 'text_line_view.dart';

const Key gestureDocumentTitleKey = ValueKey('gesture-document-title');
const Key gestureDocumentPageKey = ValueKey('gesture-document-page');

/// O documento inteiro como página rolável sobre papel branco.
///
/// Árvore → widgets por recursão; os cartões são numerados **na mesma ordem
/// do `flattenGestureCards`** (contador incremental em ordem de documento,
/// pulando instruções e texto), para que [scrollToCard] e o modo foco falem
/// do mesmo índice.
class GestureDocumentView extends StatefulWidget {
  const GestureDocumentView({
    required this.document,
    required this.dictionary,
    required this.fontSize,
    required this.palette,
    this.onCardTap,
    this.scrollController,
    super.key,
  });

  final GestureDocument document;
  final GestureDictionary dictionary;
  final double fontSize;
  final GestureReaderPalette palette;
  final ValueChanged<int>? onCardTap;
  final ScrollController? scrollController;

  @override
  State<GestureDocumentView> createState() => GestureDocumentViewState();
}

class GestureDocumentViewState extends State<GestureDocumentView> {
  final _cardKeys = <int, GlobalKey>{};
  int _nextIndex = 0;

  GlobalKey _keyFor(int index) => _cardKeys.putIfAbsent(index, GlobalKey.new);

  /// Rola até o cartão [index] (índice do `flatten`). No-op se não existe.
  Future<void> scrollToCard(int index) async {
    final context = _cardKeys[index]?.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      alignment: 0.2,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void didUpdateWidget(covariant GestureDocumentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.document != oldWidget.document) {
      _cardKeys.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    _nextIndex = 0;
    final items = _buildItems(widget.document.items, gapInsideLink: false);
    if (_cardKeys.length > _nextIndex) {
      _cardKeys.removeWhere((index, _) => index >= _nextIndex);
    }

    return ColoredBox(
      color: widget.palette.paper,
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.symmetric(vertical: kGesturePageMargin),
        child: Center(
          child: ConstrainedBox(
            key: gestureDocumentPageKey,
            constraints: const BoxConstraints(maxWidth: kGesturePageMaxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: kGesturePageMargin,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.document.title.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Text(
                        widget.document.title.toUpperCase(),
                        key: gestureDocumentTitleKey,
                        style: AppTypography.headline.copyWith(
                          color: widget.palette.lyric,
                        ),
                      ),
                    ),
                  ...items,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildItems(
    List<GestureItem> items, {
    required bool gapInsideLink,
  }) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0 && !gapInsideLink) {
        final gap = _isBlock(items[i - 1]) || _isBlock(items[i])
            ? kGestureBlockGap
            : kGestureCardGap;
        out.add(SizedBox(height: gap));
      }
      out.add(_buildItem(items[i]));
    }
    return out;
  }

  static bool _isBlock(GestureItem item) => switch (item) {
    RepeatBlock() || ChorusBlock() || LinkBlock() || FinalBlock() => true,
    GestureCard() || InstructionCard() || TextLine() || SectionLabel() => false,
  };

  Widget _buildItem(GestureItem item) {
    switch (item) {
      case GestureCard():
        final index = _nextIndex++;
        return KeyedSubtree(
          key: _keyFor(index),
          child: GestureCardTile(
            index: index,
            card: item,
            entry: widget.dictionary.resolve(item.gestureId),
            fontSize: widget.fontSize,
            palette: widget.palette,
            onTap: widget.onCardTap,
          ),
        );
      case RepeatBlock(:final count, :final children):
        return RepeatBlockView(
          count: count,
          palette: widget.palette,
          children: _buildItems(children, gapInsideLink: false),
        );
      case ChorusBlock(:final children):
        return ChorusBlockView(
          palette: widget.palette,
          children: _buildItems(children, gapInsideLink: false),
        );
      case LinkBlock(:final children):
        return LinkBlockView(
          palette: widget.palette,
          children: _buildItems(children, gapInsideLink: true),
        );
      case FinalBlock(:final children):
        return FinalSectionView(
          palette: widget.palette,
          children: _buildItems(children, gapInsideLink: false),
        );
      case InstructionCard(:final kind):
        return InstructionCardView(kind: kind, palette: widget.palette);
      case TextLine(:final text):
        return TextLineView(
          text: text,
          fontSize: widget.fontSize,
          palette: widget.palette,
        );
      case SectionLabel():
        return SectionLabelView(
          label: item,
          fontSize: widget.fontSize,
          palette: widget.palette,
        );
    }
  }
}

/// Constrói blocos mensurados de [document] para o modo paginado (`1..4`
/// colunas), preservando exatamente os índices de `flattenGestureCards` e
/// mantendo `RepeatBlock`/`ChorusBlock`/`FinalBlock` inteiros sempre que
/// couberem em uma coluna.
List<PaginatedBlock<Widget>> buildGesturePaginatedBlocks({
  required GestureDocument document,
  required GestureDictionary dictionary,
  required double fontSize,
  required GestureReaderPalette palette,
  required double columnWidth,
  required double maxColumnHeight,
  required TextScaler textScaler,
  ValueChanged<int>? onCardTap,
}) {
  var nextIndex = 0;

  final heightCache = <(GestureItem, double), double>{};

  double estimateCardHeight(GestureCard card, double availW) {
    final side = gestureFigureSide(fontSize);
    final textW = math.max(60.0, availW - side - 36.0);
    var lyricsH = 0.0;
    for (final line in card.lyrics) {
      final prefix = line.trigger.isEmpty ? '' : '${line.trigger} ';
      lyricsH += measureTextHeight(
        TextSpan(
          text: '$prefix${line.text}',
          style: TextStyle(fontSize: fontSize, height: 1.3),
        ),
        maxWidth: textW,
        textScaler: textScaler,
      );
    }
    return math.max(side, lyricsH) + 20.0 + kGestureCardGap + 2.0;
  }

  Widget buildPureWidget(GestureItem item) {
    switch (item) {
      case GestureCard():
        final index = nextIndex++;
        return GestureCardTile(
          index: index,
          card: item,
          entry: dictionary.resolve(item.gestureId),
          fontSize: fontSize,
          palette: palette,
          onTap: onCardTap,
        );
      case RepeatBlock(:final count, :final children):
        return RepeatBlockView(
          count: count,
          palette: palette,
          children: _interleaveGaps(children, buildPureWidget),
        );
      case ChorusBlock(:final children):
        return ChorusBlockView(
          palette: palette,
          children: _interleaveGaps(children, buildPureWidget),
        );
      case LinkBlock(:final children):
        return LinkBlockView(
          palette: palette,
          children: [for (final c in children) buildPureWidget(c)],
        );
      case FinalBlock(:final children):
        return FinalSectionView(
          palette: palette,
          children: _interleaveGaps(children, buildPureWidget),
        );
      case InstructionCard(:final kind):
        return InstructionCardView(kind: kind, palette: palette);
      case TextLine(:final text):
        return TextLineView(text: text, fontSize: fontSize, palette: palette);
      case SectionLabel():
        return SectionLabelView(
          label: item,
          fontSize: fontSize,
          palette: palette,
        );
    }
  }

  double estimateItemHeight(GestureItem item, double availW) {
    final cacheKey = (item, availW);
    final cached = heightCache[cacheKey];
    if (cached != null) return cached;

    final computed = switch (item) {
      GestureCard() => estimateCardHeight(item, availW),
      InstructionCard() => 46.0 + kGestureBlockGap,
      TextLine(:final text) => measureTextHeight(
          TextSpan(
            text: text,
            style: TextStyle(fontSize: fontSize, height: 1.3),
          ),
          maxWidth: math.max(40.0, availW - 24.0),
          textScaler: textScaler,
        ) +
        16.0,
      SectionLabel() => fontSize * 0.7 * 1.3 + 14.0,
      LinkBlock(:final children) => children.fold<double>(
          kGestureBlockGap,
          (sum, c) => sum + estimateItemHeight(c, availW - kGestureLinkWidth),
        ),
      RepeatBlock(:final children) => children.fold<double>(
          kGestureBlockGap,
          (sum, c) => sum + estimateItemHeight(c, availW - kGestureBraceWidth),
        ),
      ChorusBlock(:final children) => children.fold<double>(
          24.0 + kGestureBlockGap,
          (sum, c) => sum + estimateItemHeight(c, availW - kGestureBraceWidth),
        ),
      FinalBlock(:final children) => children.fold<double>(
          26.0 + kGestureBlockGap,
          (sum, c) => sum + estimateItemHeight(c, availW),
        ),
    };
    heightCache[cacheKey] = computed;
    return computed;
  }

  final out = <PaginatedBlock<Widget>>[];

  void appendItem(GestureItem item, double availW) {
    final estH = estimateItemHeight(item, availW);
    switch (item) {
      case RepeatBlock(:final count, :final children)
          when estH > maxColumnHeight && children.length > 1:
        out.add(
          PaginatedBlock(
            item: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${count}x',
                style: TextStyle(
                  color: palette.blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            height: 22,
            keepWithNext: true,
          ),
        );
        for (final c in children) {
          appendItem(c, availW);
        }
      case ChorusBlock(:final children)
          when estH > maxColumnHeight && children.length > 1:
        out.add(
          PaginatedBlock(
            item: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'CORO',
                style: TextStyle(
                  color: palette.blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
            ),
            height: 22,
            keepWithNext: true,
          ),
        );
        for (final c in children) {
          appendItem(c, availW);
        }
      case FinalBlock(:final children)
          when estH > maxColumnHeight && children.length > 1:
        out.add(
          PaginatedBlock(
            item: FinalSectionView(palette: palette, children: const []),
            height: 28,
            keepWithNext: true,
          ),
        );
        for (final c in children) {
          appendItem(c, availW);
        }
      default:
        final widget = Padding(
          padding: EdgeInsets.only(
            bottom: GestureDocumentViewState._isBlock(item)
                ? kGestureBlockGap * 0.65
                : kGestureCardGap,
          ),
          child: buildPureWidget(item),
        );
        out.add(
          PaginatedBlock(
            item: widget,
            height: estH,
            keepWithNext: item is SectionLabel,
          ),
        );
    }
  }

  for (final item in document.items) {
    appendItem(item, columnWidth);
  }

  return out;
}

List<Widget> _interleaveGaps(
  List<GestureItem> items,
  Widget Function(GestureItem) builder,
) {
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    if (i > 0) {
      final gap = GestureDocumentViewState._isBlock(items[i - 1]) ||
              GestureDocumentViewState._isBlock(items[i])
          ? kGestureBlockGap
          : kGestureCardGap;
      out.add(SizedBox(height: gap));
    }
    out.add(builder(items[i]));
  }
  return out;
}
