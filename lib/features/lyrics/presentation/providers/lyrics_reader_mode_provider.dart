import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/shared_prefs_provider.dart';
import '../../data/datasources/lyrics_reader_preferences_datasource.dart';
import '../theme/lyrics_reader_theme.dart';

/// Claro/escuro local do leitor de letras, persistido entre sessões.
class LyricsReaderModeNotifier extends Notifier<LyricsReaderMode> {
  @override
  LyricsReaderMode build() => _datasource.getMode();

  LyricsReaderPreferencesDatasource get _datasource =>
      LyricsReaderPreferencesDatasource(ref.read(sharedPreferencesProvider));

  void toggle() {
    final next = state.toggle();
    state = next;
    unawaited(_datasource.saveMode(next));
  }
}

final lyricsReaderModeProvider =
    NotifierProvider<LyricsReaderModeNotifier, LyricsReaderMode>(
      LyricsReaderModeNotifier.new,
    );
