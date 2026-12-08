import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:coldigui/features/reader_shared/domain/entities/reader_layout_settings.dart';

void main() {
  group('ReaderLayoutSettings', () {
    test('usa 2 colunas e scroll para 1 coluna por padrao', () {
      const settings = ReaderLayoutSettings();
      expect(settings.columns, 2);
      expect(settings.singleColumnPaginated, isFalse);
    });

    test('maxColumnsForViewport respeita celular retrato, paisagem e telas maiores', () {
      expect(
        ReaderLayoutSettings.maxColumnsForViewport(const Size(390, 844)),
        1,
      );
      expect(
        ReaderLayoutSettings.maxColumnsForViewport(const Size(844, 390)),
        2,
      );
      expect(
        ReaderLayoutSettings.maxColumnsForViewport(const Size(1024, 768)),
        4,
      );
      expect(
        ReaderLayoutSettings.maxColumnsForViewport(const Size(1280, 800)),
        4,
      );
    });

    test('effectiveColumnsFor limita ao maximo do viewport sem perder preferencia', () {
      const fourCols = ReaderLayoutSettings(columns: 4);
      expect(fourCols.effectiveColumnsFor(const Size(390, 844)), 1);
      expect(fourCols.effectiveColumnsFor(const Size(844, 390)), 2);
      expect(fourCols.effectiveColumnsFor(const Size(1024, 768)), 4);
      expect(fourCols.columns, 4);
    });

    test('isPaginatedFor eh sempre true em 2..4 colunas e segue singleColumnPaginated em 1', () {
      const twoColsScrollSingle = ReaderLayoutSettings(
        columns: 2,
        singleColumnPaginated: false,
      );
      expect(twoColsScrollSingle.isPaginatedFor(const Size(1024, 768)), isTrue);
      expect(twoColsScrollSingle.isPaginatedFor(const Size(390, 844)), isFalse);

      const twoColsPaginatedSingle = ReaderLayoutSettings(
        columns: 2,
        singleColumnPaginated: true,
      );
      expect(twoColsPaginatedSingle.isPaginatedFor(const Size(390, 844)), isTrue);
      expect(twoColsPaginatedSingle.isPaginatedFor(const Size(844, 390)), isTrue);

      const oneColPaginated = ReaderLayoutSettings(
        columns: 1,
        singleColumnPaginated: true,
      );
      expect(oneColPaginated.isPaginatedFor(const Size(1024, 768)), isTrue);
      expect(
        oneColPaginated.copyWith(singleColumnPaginated: false).isPaginatedFor(const Size(1024, 768)),
        isFalse,
      );
    });

    test('copyWith aplica clamp 1..4 e igualdade funciona', () {
      const base = ReaderLayoutSettings();
      expect(base.copyWith(columns: 0).columns, 1);
      expect(base.copyWith(columns: 9).columns, 4);
      expect(
        base.copyWith(columns: 3, singleColumnPaginated: true),
        const ReaderLayoutSettings(columns: 3, singleColumnPaginated: true),
      );
      expect(
        base.copyWith(columns: 3).hashCode,
        const ReaderLayoutSettings(columns: 3).hashCode,
      );
    });
  });
}
