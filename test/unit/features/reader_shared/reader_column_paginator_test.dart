import 'package:flutter_test/flutter_test.dart';
import 'package:coldigui/features/reader_shared/domain/entities/reader_layout_settings.dart';
import 'package:coldigui/features/reader_shared/presentation/utils/reader_column_paginator.dart';

void main() {
  group('paginateBlocksIntoColumns', () {
    test('lista vazia retorna exatamente 1 pagina com colunas vazias', () {
      final pages = paginateBlocksIntoColumns<String>(
        blocks: const [],
        columnCount: 3,
        firstPageColumnHeight: 300,
        otherPageColumnHeight: 400,
      );

      expect(pages, hasLength(1));
      expect(pages.first.columns, hasLength(3));
      expect(pages.first.columns.every((c) => c.isEmpty), isTrue);
    });

    test('preenche coluna 1 de cima a baixo antes de passar para coluna 2 e pagina 2', () {
      final blocks = [
        for (var i = 1; i <= 5; i++) PaginatedBlock(item: 'B$i', height: 60),
      ];

      final pages = paginateBlocksIntoColumns<String>(
        blocks: blocks,
        columnCount: 2,
        firstPageColumnHeight: 130,
        otherPageColumnHeight: 200,
      );

      expect(pages, hasLength(2));
      expect(pages[0].columns[0], ['B1', 'B2']);
      expect(pages[0].columns[1], ['B3', 'B4']);
      expect(pages[1].columns[0], ['B5']);
      expect(pages[1].columns[1], isEmpty);
    });

    test('respeita firstPageColumnHeight menor que otherPageColumnHeight', () {
      final blocks = [
        for (var i = 1; i <= 4; i++) PaginatedBlock(item: 'B$i', height: 80),
      ];

      final pages = paginateBlocksIntoColumns<String>(
        blocks: blocks,
        columnCount: 1,
        firstPageColumnHeight: 100,
        otherPageColumnHeight: 250,
      );

      expect(pages, hasLength(2));
      expect(pages[0].columns[0], ['B1']);
      expect(pages[1].columns[0], ['B2', 'B3', 'B4']);
    });

    test(
      'keepWithNext move titulo com seu bloco seguinte para evitar orfao',
      () {
        final blocks = [
          const PaginatedBlock(item: 'Estrofe 1', height: 70),
          const PaginatedBlock(item: 'Coro:', height: 24, keepWithNext: true),
          const PaginatedBlock(item: 'Linha Coro', height: 40),
        ];

        final pages = paginateBlocksIntoColumns<String>(
          blocks: blocks,
          columnCount: 2,
          firstPageColumnHeight: 100,
          otherPageColumnHeight: 100,
        );

        expect(pages, hasLength(1));
        // Coro (24) sozinho caberia apos Estrofe 1 (70 + 24 = 94 <= 100),
        // mas Coro + Linha Coro (24 + 40 = 64 -> 134 > 100) nao cabe: move os dois!
        expect(pages[0].columns[0], ['Estrofe 1']);
        expect(pages[0].columns[1], ['Coro:', 'Linha Coro']);
      },
    );

    test('bloco maior que a coluna disponivel entra em coluna vazia sem loop infinito', () {
      final blocks = [
        const PaginatedBlock(item: 'Gigante', height: 500),
        const PaginatedBlock(item: 'Normal', height: 40),
      ];

      final pages = paginateBlocksIntoColumns<String>(
        blocks: blocks,
        columnCount: 2,
        firstPageColumnHeight: 100,
        otherPageColumnHeight: 100,
      );

      expect(pages, hasLength(1));
      expect(pages[0].columns[0], ['Gigante']);
      expect(pages[0].columns[1], ['Normal']);
    });

    test('1 coluna paginada distribui verticalmente em multiplas paginas', () {
      final blocks = [
        for (var i = 1; i <= 5; i++) PaginatedBlock(item: 'L$i', height: 50),
      ];

      final pages = paginateBlocksIntoColumns<String>(
        blocks: blocks,
        columnCount: 1,
        firstPageColumnHeight: 110,
        otherPageColumnHeight: 110,
      );

      expect(pages, hasLength(3));
      expect(pages[0].columns.single, ['L1', 'L2']);
      expect(pages[1].columns.single, ['L3', 'L4']);
      expect(pages[2].columns.single, ['L5']);
    });
  });

  group('janela por coluna (modo column)', () {
    final pages = [
      PaginatedPage<String>([
        ['C1'],
        ['C2'],
      ]),
      PaginatedPage<String>([
        ['C3'],
        ['C4'],
      ]),
      PaginatedPage<String>([
        ['C5'],
        <String>[],
      ]),
    ];

    test('achata as páginas na sequência de colunas', () {
      final flat = flattenPaginatedColumns(pages);
      expect(flat, [
        ['C1'],
        ['C2'],
        ['C3'],
        ['C4'],
        ['C5'],
        <String>[],
      ]);
    });

    test('número de janelas = totalColunas - N + 1', () {
      expect(windowCountForColumns(6, 2), 5);
      expect(windowCountForColumns(2, 2), 1);
      expect(windowCountForColumns(0, 2), 1);
    });

    test('janela avança uma coluna por vez', () {
      final flat = flattenPaginatedColumns(pages);
      expect(
        paginatedColumnWindow<String>(flat, startColumn: 1, columnCount: 2),
        [
          ['C2'],
          ['C3'],
        ],
      );
      expect(
        paginatedColumnWindow<String>(flat, startColumn: 4, columnCount: 2),
        [
          ['C5'],
          <String>[],
        ],
      );
    });

    test('conversão página <-> coluna preserva a primeira coluna visível', () {
      final firstOfPage2 = firstColumnForUnit(
        unit: 2,
        mode: ReaderPaginationMode.page,
        columnCount: 2,
      );
      expect(firstOfPage2, 2);
      expect(
        unitForFirstColumn(
          firstColumn: firstOfPage2,
          mode: ReaderPaginationMode.column,
          columnCount: 2,
        ),
        3,
      );
      expect(
        firstColumnForUnit(
          unit: 3,
          mode: ReaderPaginationMode.column,
          columnCount: 2,
        ),
        2,
      );
      expect(
        unitForFirstColumn(
          firstColumn: 2,
          mode: ReaderPaginationMode.page,
          columnCount: 2,
        ),
        2,
      );
    });
  });
}
