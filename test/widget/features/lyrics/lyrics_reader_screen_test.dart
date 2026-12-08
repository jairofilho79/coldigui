import 'package:coldigui/core/constants/storage_keys.dart';
import 'package:coldigui/core/database/collections/coldigom_praise_cache.dart';
import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/network/device_connectivity.dart';
import 'package:coldigui/core/providers/device_connectivity_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/coldigom/data/datasources/coldigom_catalog_local_datasource.dart';
import 'package:coldigui/features/coldigom/data/providers/coldigom_catalog_data_providers.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/features/lyrics/domain/entities/lyrics_reader_font_size.dart';
import 'package:coldigui/features/lyrics/presentation/pages/lyrics_reader_screen.dart';
import 'package:coldigui/features/lyrics/presentation/providers/lyrics_reader_mode_provider.dart';
import 'package:coldigui/features/lyrics/presentation/theme/lyrics_reader_theme.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_route_params_provider.dart';
import 'package:coldigui/features/reader_shared/presentation/widgets/reader_bottom_dock.dart';
import 'package:coldigui/features/reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/pump_app.dart';

class _NoConnection implements DeviceConnectivity {
  const _NoConnection();

  @override
  Future<bool> hasConnection() async => false;
}

class _MemoryCatalog extends ColdigomCatalogLocalDatasource {
  const _MemoryCatalog(this.rows) : super(null);

  final Map<String, ColdigomPraiseCache> rows;

  @override
  ColdigomPraiseCache? findByPraiseIdSync(String praiseId) => rows[praiseId];
}

class _SeededMemoryCatalog extends ColdigomInMemoryCatalogNotifier {
  _SeededMemoryCatalog(this._rows);

  final List<ColdigomPraiseCache> _rows;

  @override
  List<ColdigomPraiseCache> build() => _rows;
}

const _scrollPrefs = <String, Object>{
  StorageKeys.readerColumns: 1,
  StorageKeys.readerSingleColumnPaginated: false,
};

ColdigomPraiseCache _row(String lyrics) => ColdigomPraiseCache()
  ..praiseId = 'p1'
  ..number = '001'
  ..name = 'Ainda há tempo'
  ..author = ''
  ..rhythm = ''
  ..tonality = ''
  ..tags = const []
  ..lyrics = lyrics
  ..materialsJson = '[]'
  ..searchTokens = '';

Future<SharedPreferences> _pump(
  WidgetTester tester, {
  required String lyrics,
  Map<String, String>? queryParams,
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  await pumpApp(
    tester,
    LyricsReaderScreen(
      queryParams:
          queryParams ?? {'praiseId': 'p1', 'titulo': 'Ainda há tempo'},
    ),
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      coldigomCatalogLocalDatasourceProvider.overrideWithValue(
        _MemoryCatalog({'p1': _row(lyrics)}),
      ),
    ],
  );
  await tester.pump();
  return prefs;
}

void main() {
  testWidgets('remove e reativa uma letra sem rede via menu Mais acoes, preservando o catálogo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();
    const lyrics = 'Texto de teste para leitura sem rede';
    final catalog = _MemoryCatalog({'p1': _row(lyrics)});
    Future<void> openReader() async {
      await pumpApp(
        tester,
        const LyricsReaderScreen(queryParams: {'praiseId': 'p1'}),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isarAvailableProvider.overrideWithValue(true),
          coldigomCatalogLocalDatasourceProvider.overrideWithValue(catalog),
          connectivityStreamProvider.overrideWith((ref) => Stream.value(false)),
          deviceConnectivityProvider.overrideWithValue(const _NoConnection()),
        ],
      );
      await tester.pumpAndSettle();
    }

    await openReader();
    expect(find.text(lyrics), findsOneWidget);

    await tester.tap(find.byTooltip('Mais ações'));
    await tester.pumpAndSettle();

    final saved = find.byTooltip('Disponível offline · toque para remover');
    final download = find.byTooltip('Baixar offline');
    expect(saved, findsOneWidget);

    await tester.tap(saved);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(saved, findsOneWidget);

    await tester.tap(saved);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();
    expect(download, findsOneWidget);
    expect(find.text(lyrics), findsNothing);
    expect(catalog.findByPraiseIdSync('p1')?.lyrics, lyrics);

    await prefs.reload();
    await openReader();
    await tester.tap(find.byTooltip('Mais ações'));
    await tester.pumpAndSettle();
    expect(download, findsOneWidget);
    expect(find.text(lyrics), findsNothing);

    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(saved, findsOneWidget);
    expect(find.text(lyrics), findsOneWidget);
  });

  testWidgets('mostra o texto da letra em 1 col scroll (SelectableText) e em 2 col paginado', (
    tester,
  ) async {
    await _pump(
      tester,
      lyrics: 'Primeira estrofe\nde voltar ao Senhor',
      initialPrefs: _scrollPrefs,
    );

    expect(find.text('Ainda há tempo'), findsOneWidget);
    expect(find.textContaining('de voltar ao Senhor'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LyricsReaderScreen)),
    );
    expect(container.read(readerRouteParamsProvider)['praiseId'], 'p1');

    // Em 800x600 padrão usa 2 colunas paginado sem SelectableText único.
    await _pump(tester, lyrics: 'Primeira estrofe\nde voltar ao Senhor');
    expect(find.byType(ReaderPaginatedCanvas), findsOneWidget);
    expect(find.byType(ReaderBottomDock), findsOneWidget);
    expect(find.text('de voltar ao Senhor'), findsOneWidget);
  });

  testWidgets('popover Aa ajusta tamanho da letra e alterna modo escuro com persistencia', (
    tester,
  ) async {
    final prefs = await _pump(
      tester,
      lyrics: 'texto',
      initialPrefs: _scrollPrefs,
    );

    TextStyle styleOf() =>
        tester.widget<SelectableText>(find.byType(SelectableText)).style!;
    expect(styleOf().fontSize, LyricsReaderFontSize.initial);

    await tester.tap(find.byTooltip('Aparência e tamanho da letra'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aumentar letra'));
    await tester.pump();
    expect(
      styleOf().fontSize,
      LyricsReaderFontSize.initial + LyricsReaderFontSize.step,
    );
    expect(
      prefs.getDouble(StorageKeys.lyricsReaderFontSize),
      LyricsReaderFontSize.initial + LyricsReaderFontSize.step,
    );

    await tester.tap(find.byTooltip('Diminuir letra'));
    await tester.pump();
    expect(styleOf().fontSize, LyricsReaderFontSize.initial);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LyricsReaderScreen)),
    );
    expect(container.read(lyricsReaderModeProvider), LyricsReaderMode.light);

    await tester.tap(find.byKey(lyricsReaderThemeKey));
    await tester.pumpAndSettle();
    expect(container.read(lyricsReaderModeProvider), LyricsReaderMode.dark);
    expect(prefs.getString(StorageKeys.lyricsReaderMode), 'dark');
  });

  testWidgets('praise sem letra ou desconhecido mostra o vazio', (
    tester,
  ) async {
    await _pump(tester, lyrics: '', queryParams: {'praiseId': 'zz'});

    expect(find.text('Este louvor não tem letra guardada'), findsOneWidget);
  });

  testWidgets('sem Isar lê a letra das linhas em memória', (tester) async {
    SharedPreferences.setMockInitialValues(_scrollPrefs);
    final prefs = await SharedPreferences.getInstance();
    await pumpApp(
      tester,
      const LyricsReaderScreen(queryParams: {'praiseId': 'p1'}),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        coldigomCatalogLocalDatasourceProvider.overrideWithValue(
          const ColdigomCatalogLocalDatasource.unavailable(),
        ),
        coldigomInMemoryCatalogProvider.overrideWith(
          () => _SeededMemoryCatalog([_row('Letra só em memória')]),
        ),
      ],
    );
    await tester.pump();

    expect(find.textContaining('Letra só em memória'), findsOneWidget);
    expect(find.text('Ainda há tempo'), findsOneWidget);
  });

  testWidgets('play/pause e slider magnético de velocidade no modo scroll', (
    tester,
  ) async {
    await _pump(
      tester,
      lyrics: 'Letra para rolagem',
      initialPrefs: _scrollPrefs,
    );

    expect(find.byTooltip('Iniciar rolagem automática'), findsOneWidget);

    await tester.tap(find.byTooltip('Iniciar rolagem automática'));
    await tester.pump();
    expect(find.byTooltip('Pausar rolagem automática'), findsOneWidget);

    expect(find.text('3x'), findsNothing);
    expect(find.text('8x'), findsNothing);

    expect(find.byKey(lyricsReaderSpeedKey), findsOneWidget);
    await tester.tap(find.byKey(lyricsReaderSpeedKey));
    await tester.pump();

    expect(find.text('Lento'), findsOneWidget);
    expect(find.text('Rápido'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);

    final sliderWidget = tester.widget<Slider>(find.byType(Slider));
    expect(sliderWidget.min, 1.0);
    expect(sliderWidget.max, 15.0);
    expect(sliderWidget.divisions, 14);
    expect(sliderWidget.value, 8.0);
  });

  testWidgets('botão de fullscreen alterna entre tela cheia e normal', (
    tester,
  ) async {
    await _pump(tester, lyrics: 'Letra');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LyricsReaderScreen)),
    );

    expect(find.byIcon(Icons.fullscreen), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
    expect(container.read(readerFullscreenProvider), isFalse);

    await tester.tap(find.byKey(lyricsReaderFullscreenKey));
    await tester.pumpAndSettle();

    expect(container.read(readerFullscreenProvider), isTrue);
    expect(find.byIcon(Icons.fullscreen_exit), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen), findsNothing);

    await tester.tap(find.byKey(lyricsReaderFullscreenKey));
    await tester.pumpAndSettle();

    expect(container.read(readerFullscreenProvider), isFalse);
    expect(find.byIcon(Icons.fullscreen), findsOneWidget);
    expect(find.byIcon(Icons.fullscreen_exit), findsNothing);
  });

  testWidgets('resumo bíblico expansível começa recolhido e expande ao tocar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(const {});
    final prefs = await SharedPreferences.getInstance();
    final row = _row('Ainda há tempo\nde voltar ao Senhor')
      ..biblicalSummary = 'Sl 23:1 — O Senhor é o meu pastor';

    await pumpApp(
      tester,
      const LyricsReaderScreen(
        queryParams: {'praiseId': 'p1', 'titulo': 'Ainda há tempo'},
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        coldigomCatalogLocalDatasourceProvider.overrideWithValue(
          _MemoryCatalog({'p1': row}),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Iluminação Bíblica'), findsOneWidget);
    expect(find.text('Ler tudo'), findsOneWidget);
    expect(find.text('Sl 23:1 — O Senhor é o meu pastor'), findsNothing);

    await tester.tap(find.text('Ler tudo'));
    await tester.pumpAndSettle();

    expect(find.text('Recolher'), findsOneWidget);
    expect(find.text('Sl 23:1 — O Senhor é o meu pastor'), findsOneWidget);

    await tester.tap(find.text('Recolher'));
    await tester.pumpAndSettle();
    expect(find.text('Sl 23:1 — O Senhor é o meu pastor'), findsNothing);
  });

  testWidgets('paginacao 1..4 colunas navega por swipe, teclado e seletor de colunas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final longLyrics = List.generate(
      70,
      (i) => 'Verso de louvor numero $i para preencher varias colunas',
    ).join('\n');
    await _pump(tester, lyrics: longLyrics);

    final canvasFinder = find.byType(ReaderPaginatedCanvas);
    final canvas = tester.widget<ReaderPaginatedCanvas>(canvasFinder);
    expect(canvas.totalPages, greaterThanOrEqualTo(2));
    expect(find.text('1/${canvas.totalPages}'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReaderBottomDock),
        matching: find.text('2/${canvas.totalPages}'),
      ),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReaderBottomDock),
        matching: find.text('1/${canvas.totalPages}'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Colunas e modo de leitura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4 col · Paginado'));
    await tester.pumpAndSettle();
    expect(find.text('4 col'), findsOneWidget);
  });
}
