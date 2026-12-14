import 'package:flutter/widgets.dart';

/// Modo de avanço quando paginado: página inteira ou janela de colunas.
enum ReaderPaginationMode {
  page,
  column;

  /// Serializa para a chave `readerPaginationMode`.
  String toStorageString() => name;

  /// Restaura; `null` se inválido.
  static ReaderPaginationMode? fromStorageString(String? value) =>
      switch (value) {
        'page' => ReaderPaginationMode.page,
        'column' => ReaderPaginationMode.column,
        _ => null,
      };
}

/// Preferências globais de diagramação compartilhadas entre Cifras, Letras e Gestos.
///
/// [columns] guarda a preferência de colunas (`1..4`, padrão `2`) sem perder o
/// valor escolhido quando o usuário abre temporariamente em uma tela menor:
/// o limite físico vem de [maxColumnsForViewport] e é aplicado via
/// [effectiveColumnsFor].
///
/// Quando o efetivo é `1` coluna, [singleColumnPaginated] decide entre scroll
/// infinito (`false`, padrão) e paginação sem rolagem vertical (`true`). Em
/// `2..4` colunas a leitura é sempre paginada.
@immutable
class ReaderLayoutSettings {
  const ReaderLayoutSettings({
    this.columns = defaultColumns,
    this.singleColumnPaginated = false,
    this.paginationMode = ReaderPaginationMode.page,
  });

  static const int minColumns = 1;
  static const int maxColumns = 4;
  static const int defaultColumns = 2;

  final int columns;
  final bool singleColumnPaginated;

  /// Unidade de avanço paginado (página inteira ou janela de colunas).
  final ReaderPaginationMode paginationMode;

  static int clampColumns(int value) => value.clamp(minColumns, maxColumns);

  /// Máximo de colunas permitido para o tamanho de viewport [size].
  ///
  /// - Mobile retrato (`shortestSide < 600` e `height >= width`): `1`
  /// - Mobile paisagem (`shortestSide < 600` e `width > height`): `2`
  /// - Tablet / iPad / Desktop: `4`
  static int maxColumnsForViewport(Size size) {
    if (size.shortestSide < 600) {
      return size.width > size.height ? 2 : 1;
    }
    return maxColumns;
  }

  /// Número de colunas efetivamente exibido para [size].
  int effectiveColumnsFor(Size size) =>
      columns.clamp(minColumns, maxColumnsForViewport(size));

  /// `true` quando o leitor deve operar em modo paginado (sem scroll vertical).
  bool isPaginatedFor(Size size) =>
      effectiveColumnsFor(size) >= 2 || singleColumnPaginated;

  ReaderLayoutSettings copyWith({
    int? columns,
    bool? singleColumnPaginated,
    ReaderPaginationMode? paginationMode,
  }) {
    return ReaderLayoutSettings(
      columns: columns != null ? clampColumns(columns) : this.columns,
      singleColumnPaginated:
          singleColumnPaginated ?? this.singleColumnPaginated,
      paginationMode: paginationMode ?? this.paginationMode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReaderLayoutSettings &&
          runtimeType == other.runtimeType &&
          columns == other.columns &&
          singleColumnPaginated == other.singleColumnPaginated &&
          paginationMode == other.paginationMode;

  @override
  int get hashCode =>
      Object.hash(columns, singleColumnPaginated, paginationMode);
}
