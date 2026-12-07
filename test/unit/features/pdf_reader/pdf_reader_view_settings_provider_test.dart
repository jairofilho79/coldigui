import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/pdf_reader/domain/entities/pdf_reader_preferences.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/pdf_reader_view_settings_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FullscreenFixedNotifier extends ReaderFullscreenNotifier {
  _FullscreenFixedNotifier(this._value);

  final bool _value;

  @override
  bool build() => _value;
}

class _SettingsFixedNotifier extends PdfReaderViewSettingsNotifier {
  _SettingsFixedNotifier(this._settings);

  final PdfReaderViewSettings _settings;

  @override
  PdfReaderViewSettings build() => _settings;
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ProviderContainer buildContainer({
    required bool fullscreen,
    required PdfReaderViewSettings settings,
  }) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        readerFullscreenProvider.overrideWith(
          () => _FullscreenFixedNotifier(fullscreen),
        ),
        pdfReaderViewSettingsProvider.overrideWith(
          () => _SettingsFixedNotifier(settings),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('pdfReaderEffectiveFitModeProvider', () {
    test('fora do fullscreen usa a preferência salva', () {
      final container = buildContainer(
        fullscreen: false,
        settings: const PdfReaderViewSettings(fitMode: PdfFitMode.pageFit),
      );

      expect(
        container.read(pdfReaderEffectiveFitModeProvider),
        PdfFitMode.pageFit,
      );
    });

    test('em fullscreen força page-width mesmo com preferência page-fit', () {
      final container = buildContainer(
        fullscreen: true,
        settings: const PdfReaderViewSettings(fitMode: PdfFitMode.pageFit),
      );

      expect(
        container.read(pdfReaderEffectiveFitModeProvider),
        PdfFitMode.pageWidth,
      );
    });
  });

  // Important 1 (onda 4): pdfrx 2.4.4 só enquadra UMA página por vez
  // (`calcMatrixFitWidthForPage`/`calcMatrixFitHeightForPage` — não existe
  // `calcMatrixFitWidthForRect`/equivalente para a linha nesta versão).
  // Enquanto o fit efetivo for `pageWidth`, o spread some (a 2ª página do
  // par ficaria fora da viewport); volta assim que o fit efetivo for
  // `pageFit`. Onda 4.1: sem preferência do usuário — automático.
  group('pdfReaderEffectiveSpreadEnabledProvider', () {
    test('fit page-fit fica ativo', () {
      final container = buildContainer(
        fullscreen: false,
        settings: const PdfReaderViewSettings(fitMode: PdfFitMode.pageFit),
      );

      expect(container.read(pdfReaderEffectiveSpreadEnabledProvider), isTrue);
    });

    test('fit page-width fica desativado '
        '(page-width enquadraria só 1 página do par)', () {
      final container = buildContainer(
        fullscreen: false,
        settings: const PdfReaderViewSettings(fitMode: PdfFitMode.pageWidth),
      );

      expect(container.read(pdfReaderEffectiveSpreadEnabledProvider), isFalse);
    });

    test('fit page-fit, mas fullscreen força page-width -> desativado', () {
      final container = buildContainer(
        fullscreen: true,
        settings: const PdfReaderViewSettings(fitMode: PdfFitMode.pageFit),
      );

      expect(container.read(pdfReaderEffectiveSpreadEnabledProvider), isFalse);
    });

    test('rolagem vertical desativada -> spread desativado mesmo em page-fit', () {
      final container = buildContainer(
        fullscreen: false,
        settings: const PdfReaderViewSettings(
          fitMode: PdfFitMode.pageFit,
          verticalScrollEnabled: false,
        ),
      );

      expect(container.read(pdfReaderEffectiveSpreadEnabledProvider), isFalse);
    });
  });

  group('PdfReaderViewSettingsNotifier persistência de navegação', () {
    test('defaults: vertical ligado, swipe horizontal e toque desligados', () {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final state = container.read(pdfReaderViewSettingsProvider);
      expect(state.fitMode, PdfFitMode.pageFit);
      expect(state.horizontalSwipeEnabled, isFalse);
      expect(state.verticalScrollEnabled, isTrue);
      expect(state.tapNavigationMode, PdfPageTapMode.disabled);
    });

    test('salva e restaura swipe horizontal, rolagem vertical e toque', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(pdfReaderViewSettingsProvider.notifier);
      // Ligar deslize horizontal desliga automaticamente a rolagem vertical.
      expect(await notifier.setHorizontalSwipeEnabled(true), isTrue);
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isTrue,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isFalse,
      );

      expect(
        await notifier.setTapNavigationMode(PdfPageTapMode.quarters),
        isTrue,
      );

      final updated = container.read(pdfReaderViewSettingsProvider);
      expect(updated.horizontalSwipeEnabled, isTrue);
      expect(updated.verticalScrollEnabled, isFalse);
      expect(updated.tapNavigationMode, PdfPageTapMode.quarters);

      // Novo container simulando reabertura do app lê do SharedPreferences.
      final reloadedContainer = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(reloadedContainer.dispose);

      final reloaded = reloadedContainer.read(pdfReaderViewSettingsProvider);
      expect(reloaded.horizontalSwipeEnabled, isTrue);
      expect(reloaded.verticalScrollEnabled, isFalse);
      expect(reloaded.tapNavigationMode, PdfPageTapMode.quarters);
    });

    test('deslize horizontal e rolagem vertical são mutuamente exclusivos', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(pdfReaderViewSettingsProvider.notifier);

      // Padrão: vertical=true, horizontal=false.
      expect(await notifier.setHorizontalSwipeEnabled(true), isTrue);
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isTrue,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isFalse,
      );

      // Ligar rolagem vertical desliga automaticamente o deslize horizontal.
      expect(await notifier.setVerticalScrollEnabled(true), isTrue);
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isTrue,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isFalse,
      );
    });

    test('impede desativar o único modo de navegação ativo', () async {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(pdfReaderViewSettingsProvider.notifier);

      // Apenas rolagem vertical ativa -> não pode desligar.
      expect(await notifier.setVerticalScrollEnabled(false), isFalse);
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isTrue,
      );

      // Troca para deslize horizontal -> agora não pode desligar o deslize.
      expect(await notifier.setHorizontalSwipeEnabled(true), isTrue);
      expect(await notifier.setHorizontalSwipeEnabled(false), isFalse);
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isTrue,
      );

      // Ativa toque -> agora permite desligar deslize (fica só toque).
      expect(
        await notifier.setTapNavigationMode(PdfPageTapMode.halves),
        isTrue,
      );
      expect(await notifier.setHorizontalSwipeEnabled(false), isTrue);
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isFalse,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isFalse,
      );

      // Com apenas toque ativo -> não pode desativar o toque.
      expect(
        await notifier.setTapNavigationMode(PdfPageTapMode.disabled),
        isFalse,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
        PdfPageTapMode.halves,
      );
    });

    test('normaliza preferências salvas inválidas ao carregar', () async {
      // Ambos true -> mantém horizontal e desliga vertical.
      SharedPreferences.setMockInitialValues({
        'pdfHorizontalSwipeEnabled': true,
        'pdfVerticalScrollEnabled': true,
        'pdfTapNavigationMode': 'disabled',
      });
      final bothTruePrefs = await SharedPreferences.getInstance();
      final c1 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(bothTruePrefs)],
      );
      addTearDown(c1.dispose);
      final s1 = c1.read(pdfReaderViewSettingsProvider);
      expect(s1.horizontalSwipeEnabled, isTrue);
      expect(s1.verticalScrollEnabled, isFalse);

      // Todos desligados -> reverte para rolagem vertical ligada.
      SharedPreferences.setMockInitialValues({
        'pdfHorizontalSwipeEnabled': false,
        'pdfVerticalScrollEnabled': false,
        'pdfTapNavigationMode': 'disabled',
      });
      final allOffPrefs = await SharedPreferences.getInstance();
      final c2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(allOffPrefs)],
      );
      addTearDown(c2.dispose);
      final s2 = c2.read(pdfReaderViewSettingsProvider);
      expect(s2.horizontalSwipeEnabled, isFalse);
      expect(s2.verticalScrollEnabled, isTrue);
      expect(s2.tapNavigationMode, PdfPageTapMode.disabled);
    });
  });
}
