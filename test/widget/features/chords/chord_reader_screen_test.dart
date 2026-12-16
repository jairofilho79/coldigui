import 'package:coldigui/core/constants/storage_keys.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/utils/pdf_id_codec.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/chords/data/providers/chord_providers.dart';
import 'package:coldigui/features/chords/domain/entities/chord_reader_font_size.dart';
import 'package:coldigui/features/chords/domain/entities/chordpro_song.dart';
import 'package:coldigui/features/chords/domain/usecases/parse_chordpro.dart';
import 'package:coldigui/features/chords/presentation/pages/chord_reader_screen.dart';
import 'package:coldigui/features/chords/presentation/providers/chord_autoscroll_provider.dart';
import 'package:coldigui/features/chords/presentation/providers/chord_reader_mode_provider.dart';
import 'package:coldigui/features/chords/presentation/theme/chord_reader_theme.dart';
import 'package:coldigui/features/chords/presentation/widgets/chordpro_view.dart';
import 'package:coldigui/features/offline/presentation/widgets/reader_offline_button.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/widgets/go_to_page_dialog.dart';
import 'package:coldigui/features/reader_shared/domain/entities/reader_layout_settings.dart';
import 'package:coldigui/features/reader_shared/presentation/providers/reader_layout_preferences_provider.dart';
import 'package:coldigui/features/reader_shared/presentation/widgets/reader_bottom_dock.dart';
import 'package:coldigui/features/reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FullscreenFixedNotifier extends ReaderFullscreenNotifier {
  @override
  bool build() => true;
}

class _FakeAudioSession extends AudioPlayerSessionNotifier {
  _FakeAudioSession(this._state);

  final AudioPlayerSessionState _state;

  @override
  AudioPlayerSessionState build() => _state;
}

const _playingTrack = AudioTrack(
  audioId: 'aud-1',
  r2Key: 'assets/praises/p1/a.mp3',
  nome: 'Louvor',
  numero: '12',
  groupId: 'p1',
  categoria: 'Áudio',
  classificacao: 'Coro',
);

const _r2Key = 'assets/praises/p1/m1.chord';
const _r2KeyB = 'assets/praises/p2/m2.chord';

const _scrollPrefs = <String, Object>{
  StorageKeys.readerColumns: 1,
  StorageKeys.readerSingleColumnPaginated: false,
};

Future<SharedPreferences> _pump(
  WidgetTester tester, {
  required bool available,
  Map<String, String>? queryParams,
  ChordProSong? songOverride,
  Map<String, Object> initialPrefs = const {},
  List<Override> overrides = const [],
  bool newScope = true,
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final song =
      songOverride ??
      parseChordPro(
        '{title: Comigo habita}\n{key: Eb}\n\nA [Bb]noite ha[Cm]bi\n',
      );

  await tester.pumpWidget(
    ProviderScope(
      key: newScope ? UniqueKey() : null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        chordSongProvider.overrideWith(
          (ref, key) async => available ? song : null,
        ),
        ...overrides,
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: ChordReaderScreen(
          queryParams:
              queryParams ??
              {'pdfId': encodePdfId(_r2Key), 'titulo': 'Comigo habita'},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

ProviderContainer _containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ChordReaderScreen)));

Future<void> _sendWithControl(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'renderiza a cifra disponivel (modo 1 coluna scroll e 2 colunas paginado)',
    (tester) async {
      await _pump(tester, available: true);

      // Em 800x600 o padrão agora é 2 colunas paginado.
      expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);
      expect(find.byType(ReaderBottomDock), findsOneWidget);
      expect(find.text('COMIGO HABITA'), findsOneWidget);
      expect(find.byKey(chordBarKey(0, 1)), findsOneWidget);

      // Com preferência de 1 coluna em scroll, usa ChordProView contínuo.
      await _pump(tester, available: true, initialPrefs: _scrollPrefs);
      expect(find.byType(ChordProView), findsOneWidget);
    },
  );

  testWidgets('mostra indisponivel quando nao ha arquivo', (tester) async {
    await _pump(tester, available: false);

    expect(find.byType(ChordProView), findsNothing);
    expect(find.text('Cifra ainda não disponível'), findsOneWidget);
  });

  testWidgets(
    'popover Aa alterna o tema e ajusta tamanho da fonte com persistencia',
    (tester) async {
      // Auto-fit desligado: é o caminho manual puro (base == efetivo).
      final prefs = await _pump(
        tester,
        available: true,
        initialPrefs: const {StorageKeys.chordReaderAutoFit: false},
      );

      final container = _containerOf(tester);
      expect(container.read(chordReaderModeProvider), ChordReaderMode.light);

      // Tema claro usa branco puro do PDF oficial.
      expect(ChordReaderMode.light.palette.background, const Color(0xFFFFFFFF));

      await tester.tap(find.byTooltip('Aparência e tamanho da letra'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Alternar tema do leitor'));
      await tester.pumpAndSettle();

      expect(container.read(chordReaderModeProvider), ChordReaderMode.dark);
      expect(prefs.getString(StorageKeys.chordReaderMode), 'dark');

      final antes = container.read(chordReaderFontSizeProvider);
      await tester.tap(find.byTooltip('Aumentar letra'));
      await tester.pumpAndSettle();
      expect(
        container.read(chordReaderFontSizeProvider),
        ChordReaderFontSize.increase(antes),
      );
    },
  );

  testWidgets('Aa tem switch de auto-fit ligado por padrão e persiste', (
    tester,
  ) async {
    final prefs = await _pump(
      tester,
      available: true,
      initialPrefs: _scrollPrefs,
    );
    final container = _containerOf(tester);

    // Sem chave salva, o padrão é ligado.
    expect(container.read(chordReaderAutoFitProvider), isTrue);

    await tester.tap(find.byTooltip('Aparência e tamanho da letra'));
    await tester.pumpAndSettle();

    expect(find.text('Expandir letra até a largura da coluna'), findsOneWidget);
    final switchWidget = tester.widget<Switch>(
      find.byKey(chordReaderAutoFitKey),
    );
    expect(switchWidget.value, isTrue);

    await tester.tap(find.byKey(chordReaderAutoFitKey));
    await tester.pumpAndSettle();

    expect(container.read(chordReaderAutoFitProvider), isFalse);
    expect(prefs.getBool(StorageKeys.chordReaderAutoFit), isFalse);
  });

  testWidgets(
    'a- com auto-fit ligado diminui a letra renderizada e desliga o auto-fit',
    (tester) async {
      await _pump(tester, available: true, initialPrefs: _scrollPrefs);
      final container = _containerOf(tester);
      expect(container.read(chordReaderAutoFitProvider), isTrue);

      final antes =
          tester.widget<ChordProView>(find.byType(ChordProView)).fontSize;
      expect(antes, greaterThan(ChordReaderFontSize.min));

      await tester.tap(find.byTooltip('Aparência e tamanho da letra'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Diminuir letra'));
      await tester.pumpAndSettle();

      // Regressão do relato em paisagem: o toque manual só mexia na base
      // persistida e o tamanho renderizado (efetivo do auto-fit) não mudava.
      final depois =
          tester.widget<ChordProView>(find.byType(ChordProView)).fontSize;
      expect(depois, ChordReaderFontSize.decrease(antes));
      expect(container.read(chordReaderFontSizeProvider), depois);
      expect(container.read(chordReaderAutoFitProvider), isFalse);
    },
  );

  group('dock inferior dedicado (Proposta A)', () {
    testWidgets(
      'todos os controles interativos ficam no dock inferior e fora do topo',
      (tester) async {
        await _pump(tester, available: true);

        final dockRect = tester.getRect(find.byType(ReaderBottomDock));
        final transposeDownRect = tester.getRect(
          find.byTooltip('Descer meio tom'),
        );
        final appearanceRect = tester.getRect(
          find.byTooltip('Aparência e tamanho da letra'),
        );
        final fullscreenRect = tester.getRect(
          find.byKey(chordReaderFullscreenKey),
        );

        expect(dockRect.top, greaterThan(450));
        expect(transposeDownRect.top, greaterThanOrEqualTo(dockRect.top));
        expect(appearanceRect.top, greaterThanOrEqualTo(dockRect.top));
        expect(fullscreenRect.top, greaterThanOrEqualTo(dockRect.top));
      },
    );

    testWidgets(
      'capsula TOM mostra nota atual, abre seletor de 12 tons e restaura original',
      (tester) async {
        await _pump(tester, available: true);
        final container = _containerOf(tester);

        expect(find.text('TOM Eb'), findsOneWidget);

        await tester.tap(find.byTooltip('Descer meio tom'));
        await tester.pumpAndSettle();
        expect(container.read(chordReaderTransposeProvider(_r2Key)), -1);
        expect(find.text('TOM D (-1)'), findsOneWidget);

        // Abre popover do seletor de 12 tons pelo centro da cápsula.
        await tester.tap(find.text('TOM D (-1)'));
        await tester.pumpAndSettle();
        expect(find.text('Original'), findsOneWidget);

        await tester.tap(find.text('Original'));
        await tester.pumpAndSettle();
        expect(container.read(chordReaderTransposeProvider(_r2Key)), 0);
        expect(find.text('TOM Eb'), findsOneWidget);
      },
    );

    testWidgets(
      'play/pause e velocidade do autoscroll ficam no dock em 1 col scroll',
      (tester) async {
        await _pump(tester, available: true, initialPrefs: _scrollPrefs);

        expect(find.byTooltip('Iniciar rolagem automática'), findsOneWidget);

        await tester.tap(find.byTooltip('Iniciar rolagem automática'));
        await tester.pump();

        expect(find.byTooltip('Pausar rolagem automática'), findsOneWidget);
        expect(find.text('3x'), findsNothing);
        expect(find.text('8x'), findsNothing);

        expect(find.byKey(chordReaderSpeedKey), findsOneWidget);
        await tester.tap(find.byKey(chordReaderSpeedKey));
        await tester.pump();

        expect(find.text('Lento'), findsOneWidget);
        expect(find.text('Rápido'), findsOneWidget);
        expect(find.byType(Slider), findsOneWidget);

        final sliderWidget = tester.widget<Slider>(find.byType(Slider));
        expect(sliderWidget.min, 1.0);
        expect(sliderWidget.max, 15.0);
        expect(sliderWidget.divisions, 14);
        expect(sliderWidget.value, 8.0);
      },
    );

    testWidgets('menu Mais acoes exibe botao offline e sugerir melhoria', (
      tester,
    ) async {
      await _pump(tester, available: true);

      await tester.tap(find.byTooltip('Mais ações'));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderOfflineButton), findsOneWidget);
      expect(find.text('Reportar'), findsOneWidget);
    });
  });

  group('teclado', () {
    testWidgets('= sobe meio tom', (tester) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pumpAndSettle();

      expect(container.read(chordReaderTransposeProvider(_r2Key)), 1);
      expect(find.text('TOM E (+1)'), findsOneWidget);
    });

    testWidgets('+ do teclado numerico sobe meio tom', (tester) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
      await tester.pumpAndSettle();

      expect(container.read(chordReaderTransposeProvider(_r2Key)), 1);
    });

    testWidgets('- desce meio tom', (tester) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pumpAndSettle();

      expect(container.read(chordReaderTransposeProvider(_r2Key)), -1);
      expect(find.text('TOM D (-1)'), findsOneWidget);
    });

    testWidgets('- do teclado numerico desce meio tom', (tester) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.numpadSubtract);
      await tester.pumpAndSettle();

      expect(container.read(chordReaderTransposeProvider(_r2Key)), -1);
    });

    testWidgets('Ctrl+= nao transpoe (fica com o zoom do navegador)', (
      tester,
    ) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      await _sendWithControl(tester, LogicalKeyboardKey.equal);

      expect(container.read(chordReaderTransposeProvider(_r2Key)), 0);
    });

    testWidgets('Ctrl+seta para cima aumenta o corpo da letra', (tester) async {
      await _pump(
        tester,
        available: true,
        initialPrefs: const {StorageKeys.chordReaderAutoFit: false},
      );
      final container = _containerOf(tester);
      final antes = container.read(chordReaderFontSizeProvider);

      await _sendWithControl(tester, LogicalKeyboardKey.arrowUp);

      expect(
        container.read(chordReaderFontSizeProvider),
        ChordReaderFontSize.increase(antes),
      );
    });

    testWidgets('Ctrl+seta para baixo diminui o corpo da letra', (
      tester,
    ) async {
      await _pump(
        tester,
        available: true,
        initialPrefs: const {StorageKeys.chordReaderAutoFit: false},
      );
      final container = _containerOf(tester);
      final antes = container.read(chordReaderFontSizeProvider);

      await _sendWithControl(tester, LogicalKeyboardKey.arrowDown);

      expect(
        container.read(chordReaderFontSizeProvider),
        ChordReaderFontSize.decrease(antes),
      );
    });

    testWidgets('setas sem Ctrl nao mexem no corpo nem no tom', (tester) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);
      final fonte = container.read(chordReaderFontSizeProvider);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      expect(container.read(chordReaderFontSizeProvider), fonte);
      expect(container.read(chordReaderTransposeProvider(_r2Key)), 0);
    });

    testWidgets('Ctrl+setas laterais sem pdfId nao quebram', (tester) async {
      await _pump(
        tester,
        available: true,
        queryParams: const {'titulo': 'Comigo habita'},
      );
      final container = _containerOf(tester);

      await _sendWithControl(tester, LogicalKeyboardKey.arrowRight);
      await _sendWithControl(tester, LogicalKeyboardKey.arrowLeft);

      expect(tester.takeException(), isNull);
      expect(container.read(chordReaderTransposeProvider('')), 0);
    });

    testWidgets('S liga e desliga o autoscroll no modo scroll', (tester) async {
      await _pump(tester, available: true, initialPrefs: _scrollPrefs);
      final container = _containerOf(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pump();

      expect(container.read(chordAutoscrollProvider).running, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pump();

      expect(container.read(chordAutoscrollProvider).running, isFalse);
    });

    testWidgets('[ e ] regulam a velocidade do autoscroll', (tester) async {
      await _pump(tester, available: true, initialPrefs: _scrollPrefs);
      final container = _containerOf(tester);
      expect(
        container.read(chordAutoscrollProvider).speed,
        kChordAutoscrollDefaultSpeed,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.bracketRight);
      await tester.pump();
      expect(
        container.read(chordAutoscrollProvider).speed,
        kChordAutoscrollDefaultSpeed + 1,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.bracketLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.bracketLeft);
      await tester.pump();
      expect(
        container.read(chordAutoscrollProvider).speed,
        kChordAutoscrollDefaultSpeed - 1,
      );
    });
  });

  group('transposicao por louvor (C10)', () {
    testWidgets(
      'trocar de louvor nao herda o tom, mas preserva o do anterior na sessao',
      (tester) async {
        await _pump(
          tester,
          available: true,
          queryParams: {'pdfId': encodePdfId(_r2Key), 'titulo': 'Louvor A'},
          newScope: false,
        );
        final container = _containerOf(tester);

        await tester.tap(find.byTooltip('Subir meio tom'));
        await tester.pumpAndSettle();
        expect(container.read(chordReaderTransposeProvider(_r2Key)), 1);

        await _pump(
          tester,
          available: true,
          queryParams: {'pdfId': encodePdfId(_r2KeyB), 'titulo': 'Louvor B'},
          newScope: false,
        );

        expect(container.read(chordReaderTransposeProvider(_r2KeyB)), 0);
        expect(container.read(chordReaderTransposeProvider(_r2Key)), 1);
      },
    );
  });

  group('colunas configuraveis (1..4) e modo paginado em 1 coluna', () {
    final longSong = parseChordPro(
      List.generate(60, (i) => 'Linha numero $i [Bb]de lou[Cm]vor\n').join(),
    );

    testWidgets(
      'tablet/desktop permite 1..4 colunas e inicia com 2 colunas paginado',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await _pump(tester, available: true, songOverride: longSong);

        expect(find.text('2 col'), findsOneWidget);
        expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);

        await tester.tap(find.byTooltip('Colunas e modo de leitura'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('3 col · Paginado'));
        await tester.pumpAndSettle();

        expect(find.text('3 col'), findsOneWidget);
        expect(
          _containerOf(tester).read(readerLayoutPreferencesProvider).columns,
          3,
        );

        await tester.tap(find.byTooltip('Colunas e modo de leitura'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 col · Paginado'));
        await tester.pumpAndSettle();

        expect(find.text('1 col · Paginado'), findsOneWidget);
        expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);

        await tester.tap(find.byTooltip('Colunas e modo de leitura'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 col · Scroll'));
        await tester.pumpAndSettle();

        expect(find.text('1 col · Scroll'), findsOneWidget);
        expect(find.byType(ChordProView), findsOneWidget);
      },
    );

    testWidgets(
      'celular retrato limita a 1 coluna e alterna Scroll <-> Paginado',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await _pump(tester, available: true, songOverride: longSong);

        expect(find.text('Scroll'), findsOneWidget);
        expect(find.byType(ChordProView), findsOneWidget);

        await tester.tap(find.byTooltip('Colunas e modo de leitura'));
        await tester.pumpAndSettle();

        expect(find.text('Paginado'), findsOneWidget);
        expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);
      },
    );

    testWidgets(
      'celular paisagem limita a 2 colunas mesmo se preferencia for 4',
      (tester) async {
        tester.view.physicalSize = const Size(844, 390);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await _pump(
          tester,
          available: true,
          songOverride: longSong,
          initialPrefs: const {StorageKeys.readerColumns: 4},
        );

        expect(find.text('2 col'), findsOneWidget);
        expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);
      },
    );
  });

  group('paginacao estilo PDF (toque na borda, swipe, teclado e dialogo)', () {
    final multiPageSong = parseChordPro(
      List.generate(
        70,
        (i) => 'Linha extensa $i [Bb]para quebrar em va[Cm]rias paginas\n',
      ).join(),
    );

    testWidgets(
      'navega por botoes, toque lateral (20%), swipe, teclado e Ir para pagina',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await _pump(tester, available: true, songOverride: multiPageSong);

        final canvasFinder = find.byType(ReaderPaginatedCanvas);
        final canvas = tester.widget<ReaderPaginatedCanvas>(canvasFinder);
        expect(canvas.totalPages, greaterThanOrEqualTo(2));
        expect(find.text('1/${canvas.totalPages}'), findsOneWidget);

        final dockPage2Finder = find.descendant(
          of: find.byType(ReaderBottomDock),
          matching: find.text('2/${canvas.totalPages}'),
        );
        final dockPage1Finder = find.descendant(
          of: find.byType(ReaderBottomDock),
          matching: find.text('1/${canvas.totalPages}'),
        );

        // Botão próximo na cápsula do dock.
        await tester.tap(find.byTooltip('Próxima página'));
        await tester.pumpAndSettle();
        expect(dockPage2Finder, findsOneWidget);

        // Toque na borda esquerda (20%) volta para página 1.
        final rect = tester.getRect(canvasFinder);
        await tester.tapAt(Offset(rect.left + 20, rect.center.dy));
        await tester.pumpAndSettle();
        expect(dockPage1Finder, findsOneWidget);

        // Toque na borda direita (20%) avança para página 2.
        await tester.tapAt(Offset(rect.right - 20, rect.center.dy));
        await tester.pumpAndSettle();
        expect(dockPage2Finder, findsOneWidget);

        // Teclado ArrowLeft volta para página 1; ArrowRight avança para página 2.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(dockPage1Finder, findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(dockPage2Finder, findsOneWidget);

        // Segurar indicador volta direto para página 1.
        await tester.longPress(dockPage2Finder);
        await tester.pumpAndSettle();
        expect(dockPage1Finder, findsOneWidget);

        // Arrasto horizontal para esquerda vai para página 2 (>= threshold de 140px em tablet).
        await tester.drag(canvasFinder, const Offset(-180, 0));
        await tester.pumpAndSettle();
        expect(dockPage2Finder, findsOneWidget);

        // Tocar no indicador abre GoToPageDialog.
        await tester.tap(dockPage2Finder);
        await tester.pumpAndSettle();
        expect(find.byType(GoToPageDialog), findsOneWidget);
      },
    );
  });

  group('modo paginado por coluna', () {
    final multiPageSong = parseChordPro(
      List.generate(
        70,
        (i) => 'Linha extensa $i [Bb]para quebrar em va[Cm]rias paginas\n',
      ).join(),
    );

    testWidgets('alternar preserva a primeira coluna e avança por janela', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pump(tester, available: true, songOverride: multiPageSong);

      ReaderPaginatedCanvas canvas() =>
          tester.widget(find.byType(ReaderPaginatedCanvas));
      final pages = canvas().totalPages;
      expect(pages, greaterThanOrEqualTo(2));

      await tester.tap(find.byTooltip('Próxima página'));
      await tester.pumpAndSettle();
      expect(canvas().currentPage, 2);

      await tester.tap(find.byTooltip('Colunas e modo de leitura'));
      await tester.pumpAndSettle();
      expect(find.text('Coluna'), findsOneWidget);
      await tester.tap(find.text('Coluna'));
      await tester.pumpAndSettle();

      expect(
        _containerOf(tester)
            .read(readerLayoutPreferencesProvider)
            .paginationMode,
        ReaderPaginationMode.column,
      );
      // Página 2 em 2 colunas começa na coluna de índice 2 => janela 3.
      expect(canvas().currentPage, 3);
      expect(canvas().totalPages, greaterThan(pages));
      final windows = canvas().totalPages;

      await tester.tap(find.byTooltip('Colunas e modo de leitura'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Próxima página'));
      await tester.pumpAndSettle();
      expect(canvas().currentPage, 4);
      expect(find.text('4/$windows'), findsWidgets);
    });
  });

  group('autoscroll em execucao (C9)', () {
    final longSong = parseChordPro(
      List.generate(80, (i) => 'linha $i\n').join(),
    );

    Future<void> pumpNarrowLongSong(
      WidgetTester tester, {
      Map<String, String>? queryParams,
      bool newScope = true,
    }) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        available: true,
        songOverride: longSong,
        queryParams: queryParams,
        initialPrefs: _scrollPrefs,
        newScope: newScope,
      );
    }

    double scrollOffset(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    testWidgets('avanca o scroll com o tempo', (tester) async {
      await pumpNarrowLongSong(tester);
      final container = _containerOf(tester);

      container.read(chordAutoscrollProvider.notifier).toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));

      expect(scrollOffset(tester), greaterThan(0));

      container.read(chordAutoscrollProvider.notifier).stop();
      await tester.pump();
    });

    testWidgets('para ao chegar no fim da rolagem', (tester) async {
      await pumpNarrowLongSong(tester);
      final container = _containerOf(tester);

      container.read(chordAutoscrollProvider.notifier).setSpeed(5);
      container.read(chordAutoscrollProvider.notifier).toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(minutes: 5));

      expect(container.read(chordAutoscrollProvider).running, isFalse);
    });

    testWidgets('para ao trocar de louvor', (tester) async {
      await pumpNarrowLongSong(
        tester,
        queryParams: {'pdfId': encodePdfId(_r2Key), 'titulo': 'Louvor A'},
        newScope: false,
      );
      final container = _containerOf(tester);

      container.read(chordAutoscrollProvider.notifier).toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 200));
      expect(container.read(chordAutoscrollProvider).running, isTrue);

      await pumpNarrowLongSong(
        tester,
        queryParams: {'pdfId': encodePdfId(_r2KeyB), 'titulo': 'Louvor B'},
        newScope: false,
      );

      expect(container.read(chordAutoscrollProvider).running, isFalse);
    });

    testWidgets('rolagem manual do usuario para o autoscroll', (tester) async {
      await pumpNarrowLongSong(tester);
      final container = _containerOf(tester);

      container.read(chordAutoscrollProvider.notifier).toggle();
      await tester.pump();
      expect(container.read(chordAutoscrollProvider).running, isTrue);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -100));
      await tester.pump();

      expect(container.read(chordAutoscrollProvider).running, isFalse);
    });
  });

  group('faixas dedicadas e fullscreen (Proposta A)', () {
    testWidgets(
      'area de leitura nunca fica atras do dock dentro ou fora do fullscreen',
      (tester) async {
        await _pump(tester, available: true);
        var dockRect = tester.getRect(find.byType(ReaderBottomDock));
        var canvasRect = tester.getRect(find.byType(ReaderPaginatedCanvas));
        expect(canvasRect.bottom, lessThanOrEqualTo(dockRect.top));

        await _pump(
          tester,
          available: true,
          overrides: [
            readerFullscreenProvider.overrideWith(_FullscreenFixedNotifier.new),
            audioPlayerSessionProvider.overrideWith(
              () => _FakeAudioSession(
                const AudioPlayerSessionState(queue: [_playingTrack]),
              ),
            ),
          ],
        );
        dockRect = tester.getRect(find.byType(ReaderBottomDock));
        canvasRect = tester.getRect(find.byType(ReaderPaginatedCanvas));
        expect(canvasRect.bottom, lessThanOrEqualTo(dockRect.top));
      },
    );

    testWidgets('botão de fullscreen alterna entre tela cheia e normal', (
      tester,
    ) async {
      await _pump(tester, available: true);
      final container = _containerOf(tester);

      expect(find.byIcon(Icons.fullscreen), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
      expect(container.read(readerFullscreenProvider), isFalse);

      await tester.tap(find.byKey(chordReaderFullscreenKey));
      await tester.pumpAndSettle();

      expect(container.read(readerFullscreenProvider), isTrue);
      expect(find.byIcon(Icons.fullscreen_exit), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen), findsNothing);

      await tester.tap(find.byKey(chordReaderFullscreenKey));
      await tester.pumpAndSettle();

      expect(container.read(readerFullscreenProvider), isFalse);
      expect(find.byIcon(Icons.fullscreen), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
    });
  });
}
