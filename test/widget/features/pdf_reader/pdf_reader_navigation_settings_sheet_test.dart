import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/pdf_reader/domain/entities/pdf_reader_preferences.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/pdf_reader_view_settings_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/widgets/pdf_reader_navigation_settings_sheet.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  testWidgets(
    'sheet impõe exclusividade entre deslize e rolagem, exige ao menos 1 modo ativo e usa ícones no diagrama',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('pt'),
            home: const Scaffold(body: PdfReaderNavigationSettingsSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Usa ícones Flutter no diagrama de zonas (sem símbolos Unicode/emojis).
      expect(find.byIcon(Icons.chevron_left_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(2));
      expect(find.textContaining('◀'), findsNothing);
      expect(find.textContaining('▶'), findsNothing);

      // Defaults: swipe desligado, vertical ligado (travado por ser o único), toque desativado.
      expect(find.text(l10n.readerNavigationSettingsTitle), findsOneWidget);
      expect(find.text(l10n.readerNavigationKeepOneActiveHint), findsOneWidget);

      // Tentar desligar a rolagem vertical sozinha não altera o estado.
      await tester.tap(find.text(l10n.readerVerticalScrollTitle));
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isTrue,
      );

      // Ligar deslize horizontal desliga automaticamente a rolagem vertical.
      await tester.tap(find.text(l10n.readerHorizontalSwipeTitle));
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isTrue,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isFalse,
      );

      // Seleciona modo de toque 25% / 25% combinando com deslize horizontal.
      await tester.tap(find.text(l10n.readerTapNavigationQuarters));
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
        PdfPageTapMode.quarters,
      );
      expect(find.text(l10n.readerNavigationKeepOneActiveHint), findsNothing);

      // Com toque ativo, agora permite desligar deslize horizontal (modo somente toque).
      await tester.tap(find.text(l10n.readerHorizontalSwipeTitle));
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isFalse,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isFalse,
      );

      // Com apenas toque ativo, tentar selecionar Desativado não funciona.
      expect(
        find.text(l10n.readerTapDisableRequiresGestureHint),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.readerTapNavigationDisabled));
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
        PdfPageTapMode.quarters,
      );

      // Pode alternar para 50% / 50% e combinar novamente com rolagem vertical.
      final halvesFinder = find.text(l10n.readerTapNavigationHalves);
      await tester.ensureVisible(halvesFinder);
      await tester.pumpAndSettle();
      await tester.tap(halvesFinder);
      await tester.pumpAndSettle();

      final verticalFinder = find.text(l10n.readerVerticalScrollTitle);
      await tester.ensureVisible(verticalFinder);
      await tester.pumpAndSettle();
      await tester.tap(verticalFinder);
      await tester.pumpAndSettle();
      expect(
        container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
        PdfPageTapMode.halves,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
        isTrue,
      );
      expect(
        container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
        isFalse,
      );
    },
  );
}
