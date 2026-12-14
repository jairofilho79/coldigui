import '../../domain/entities/reader_layout_settings.dart';

/// Bloco atômico mensurado para distribuição em páginas e colunas.
class PaginatedBlock<T> {
  const PaginatedBlock({
    required this.item,
    required this.height,
    this.keepWithNext = false,
  });

  final T item;
  final double height;

  /// Quando `true` (ex.: cabeçalho `Coro`, `Final`), evita deixar este bloco
  /// órfão no fim de uma coluna caso o próximo bloco já não caiba logo abaixo.
  final bool keepWithNext;
}

/// Uma página contendo [columns] listas de itens (de 1 a 4 colunas).
class PaginatedPage<T> {
  const PaginatedPage(this.columns);

  final List<List<T>> columns;
}

/// Distribui [blocks] sequencialmente em `columnCount` colunas por página
/// (`col 0 -> col 1 -> ... -> próxima página`), respeitando as alturas úteis
/// [firstPageColumnHeight] (página 1) e [otherPageColumnHeight] (páginas 2+).
///
/// Garante que:
/// - uma coluna vazia sempre aceita ao menos um bloco (evita loop infinito se
///   um bloco isolado for maior que a altura disponível);
/// - blocos com [PaginatedBlock.keepWithNext] não ficam órfãos no fim da
///   coluna atual quando já existe conteúdo acima deles;
/// - sempre retorna ao menos 1 página.
List<PaginatedPage<T>> paginateBlocksIntoColumns<T>({
  required List<PaginatedBlock<T>> blocks,
  required int columnCount,
  required double firstPageColumnHeight,
  required double otherPageColumnHeight,
}) {
  final cols = columnCount.clamp(1, 4);
  if (blocks.isEmpty) {
    return [PaginatedPage(List.generate(cols, (_) => <T>[]))];
  }

  final p1Max = firstPageColumnHeight > 1 ? firstPageColumnHeight : 1.0;
  final pnMax = otherPageColumnHeight > 1 ? otherPageColumnHeight : p1Max;

  final pages = <PaginatedPage<T>>[];
  var pageIndex = 0;
  var colIndex = 0;
  var currentCols = List.generate(cols, (_) => <T>[]);
  var usedHeight = 0.0;

  void advanceColumnOrPage() {
    if (colIndex < cols - 1) {
      colIndex++;
    } else {
      pages.add(PaginatedPage(currentCols));
      pageIndex++;
      currentCols = List.generate(cols, (_) => <T>[]);
      colIndex = 0;
    }
    usedHeight = 0.0;
  }

  for (var i = 0; i < blocks.length; i++) {
    final block = blocks[i];
    final maxH = pageIndex == 0 ? p1Max : pnMax;
    final currentCol = currentCols[colIndex];

    var requiredHeight = block.height;
    if (block.keepWithNext && i + 1 < blocks.length) {
      requiredHeight += blocks[i + 1].height;
    }

    if (currentCol.isNotEmpty && usedHeight + requiredHeight > maxH) {
      advanceColumnOrPage();
    }

    currentCols[colIndex].add(block.item);
    usedHeight += block.height;
  }

  if (currentCols.any((c) => c.isNotEmpty)) {
    pages.add(PaginatedPage(currentCols));
  }

  return pages;
}

/// Achata as páginas na sequência única de colunas (ordem de leitura).
List<List<T>> flattenPaginatedColumns<T>(List<PaginatedPage<T>> pages) => [
  for (final page in pages) ...page.columns,
];

/// Quantas janelas de [columnCount] colunas existem em [totalColumns].
int windowCountForColumns(int totalColumns, int columnCount) {
  final cols = columnCount.clamp(1, 4);
  if (totalColumns <= 0) return 1;
  if (totalColumns <= cols) return 1;
  return totalColumns - cols + 1;
}

/// Janela de colunas que começa em [startColumn] (0-based) na sequência
/// achatada, completada com colunas vazias até [columnCount] quando a
/// sequência acaba antes (última janela curta não acontece por construção,
/// mas páginas únicas com menos colunas que o pedido, sim).
List<List<T>> paginatedColumnWindow<T>(
  List<List<T>> flatColumns, {
  required int startColumn,
  required int columnCount,
}) {
  final cols = columnCount.clamp(1, 4);
  final start = startColumn.clamp(
    0,
    flatColumns.isEmpty ? 0 : flatColumns.length - 1,
  );
  return [
    for (var i = 0; i < cols; i++)
      if (start + i < flatColumns.length) flatColumns[start + i] else <T>[],
  ];
}

/// Primeira coluna visível (0-based) de uma unidade 1-based no [mode].
int firstColumnForUnit({
  required int unit,
  required ReaderPaginationMode mode,
  required int columnCount,
}) {
  final cols = columnCount.clamp(1, 4);
  final safeUnit = unit < 1 ? 1 : unit;
  return switch (mode) {
    ReaderPaginationMode.page => (safeUnit - 1) * cols,
    ReaderPaginationMode.column => safeUnit - 1,
  };
}

/// Unidade 1-based que mostra a coluna [firstColumn] (0-based) em [mode].
int unitForFirstColumn({
  required int firstColumn,
  required ReaderPaginationMode mode,
  required int columnCount,
}) {
  final cols = columnCount.clamp(1, 4);
  final safe = firstColumn < 0 ? 0 : firstColumn;
  return switch (mode) {
    ReaderPaginationMode.page => safe ~/ cols + 1,
    ReaderPaginationMode.column => safe + 1,
  };
}
