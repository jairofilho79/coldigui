import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../domain/entities/chord_reader_font_size.dart';
import '../../presentation/theme/chord_reader_theme.dart';

/// Persistência das preferências do leitor de cifras (tema e corpo da letra).
class ChordReaderPreferencesDatasource {
  const ChordReaderPreferencesDatasource(this._prefs);

  final SharedPreferences _prefs;

  /// Modo salvo, ou claro por padrão.
  ChordReaderMode getMode() {
    return ChordReaderMode.fromStorageString(
          _prefs.getString(StorageKeys.chordReaderMode),
        ) ??
        ChordReaderMode.light;
  }

  Future<void> saveMode(ChordReaderMode mode) async {
    await _prefs.setString(StorageKeys.chordReaderMode, mode.toStorageString());
  }

  /// Corpo salvo, ou [ChordReaderFontSize.initial]; abaixo do piso é
  /// grampeado, acima do teto padrão é preservado (o teto manual é dinâmico).
  double getFontSize() {
    final stored = _prefs.getDouble(StorageKeys.chordReaderFontSize);
    if (stored == null) return ChordReaderFontSize.initial;
    return ChordReaderFontSize.clampStored(stored);
  }

  Future<void> saveFontSize(double size) async {
    await _prefs.setDouble(StorageKeys.chordReaderFontSize, size);
  }

  /// Auto-expandir até a largura da coluna; ligado por padrão.
  bool getAutoFitEnabled() =>
      _prefs.getBool(StorageKeys.chordReaderAutoFit) ?? true;

  Future<void> saveAutoFitEnabled(bool enabled) async {
    await _prefs.setBool(StorageKeys.chordReaderAutoFit, enabled);
  }
}
