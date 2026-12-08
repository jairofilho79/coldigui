import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../domain/entities/reader_layout_settings.dart';

/// Persistência de colunas e paginação compartilhada entre os leitores.
class ReaderLayoutPreferencesDatasource {
  const ReaderLayoutPreferencesDatasource(this._prefs);

  final SharedPreferences _prefs;

  ReaderLayoutSettings load() {
    final storedCols = _prefs.getInt(StorageKeys.readerColumns);
    final cols = storedCols == null
        ? ReaderLayoutSettings.defaultColumns
        : ReaderLayoutSettings.clampColumns(storedCols);
    final singlePaginated =
        _prefs.getBool(StorageKeys.readerSingleColumnPaginated) ?? false;
    return ReaderLayoutSettings(
      columns: cols,
      singleColumnPaginated: singlePaginated,
    );
  }

  Future<void> saveColumns(int columns) async {
    await _prefs.setInt(
      StorageKeys.readerColumns,
      ReaderLayoutSettings.clampColumns(columns),
    );
  }

  Future<void> saveSingleColumnPaginated(bool paginated) async {
    await _prefs.setBool(StorageKeys.readerSingleColumnPaginated, paginated);
  }
}
