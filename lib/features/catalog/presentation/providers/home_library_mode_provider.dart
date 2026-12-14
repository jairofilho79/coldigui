import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Controla se o modo proativo «Biblioteca» está ativo na tela principal (`/`).
class HomeLibraryModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;

  void toggle() => state = !state;
}

final homeLibraryModeProvider =
    NotifierProvider<HomeLibraryModeNotifier, bool>(
      HomeLibraryModeNotifier.new,
    );
