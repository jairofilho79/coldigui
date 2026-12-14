import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/shared_prefs_provider.dart';
import '../../data/datasources/reader_layout_preferences_datasource.dart';
import '../../domain/entities/reader_layout_settings.dart';

/// Preferências de colunas (`1..4`) e paginação em 1 coluna dos leitores.
class ReaderLayoutPreferencesNotifier extends Notifier<ReaderLayoutSettings> {
  @override
  ReaderLayoutSettings build() => _datasource.load();

  ReaderLayoutPreferencesDatasource get _datasource =>
      ReaderLayoutPreferencesDatasource(ref.read(sharedPreferencesProvider));

  void setColumns(int columns) {
    final clamped = ReaderLayoutSettings.clampColumns(columns);
    if (clamped == state.columns) return;
    state = state.copyWith(columns: clamped);
    unawaited(_datasource.saveColumns(clamped));
  }

  void setSingleColumnPaginated(bool paginated) {
    if (paginated == state.singleColumnPaginated) return;
    state = state.copyWith(singleColumnPaginated: paginated);
    unawaited(_datasource.saveSingleColumnPaginated(paginated));
  }

  void toggleSingleColumnPaginated() {
    setSingleColumnPaginated(!state.singleColumnPaginated);
  }

  void setPaginationMode(ReaderPaginationMode mode) {
    if (mode == state.paginationMode) return;
    state = state.copyWith(paginationMode: mode);
    unawaited(_datasource.savePaginationMode(mode));
  }

  /// Seleciona 1 coluna em modo scroll infinito.
  void selectSingleScroll() {
    if (state.columns != 1) {
      setColumns(1);
    }
    if (state.singleColumnPaginated) {
      setSingleColumnPaginated(false);
    }
  }

  /// Seleciona 1 coluna em modo paginado.
  void selectSinglePaginated() {
    if (state.columns != 1) {
      setColumns(1);
    }
    if (!state.singleColumnPaginated) {
      setSingleColumnPaginated(true);
    }
  }
}

final readerLayoutPreferencesProvider =
    NotifierProvider<ReaderLayoutPreferencesNotifier, ReaderLayoutSettings>(
      ReaderLayoutPreferencesNotifier.new,
    );
