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

  testWidgets('sheet exibe defaults e persiste alterações de navegação', (
    tester,
  ) async {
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

    // Defaults: swipe desligado, vertical ligado, toque desativado.
    expect(find.text(l10n.readerNavigationSettingsTitle), findsOneWidget);
    expect(
      container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
      isFalse,
    );
    expect(
      container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
      isTrue,
    );
    expect(
      container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
      PdfPageTapMode.disabled,
    );

    // Liga swipe horizontal.
    await tester.tap(find.text(l10n.readerHorizontalSwipeTitle));
    await tester.pumpAndSettle();
    expect(
      container.read(pdfReaderViewSettingsProvider).horizontalSwipeEnabled,
      isTrue,
    );

    // Desliga rolagem vertical contínua.
    await tester.tap(find.text(l10n.readerVerticalScrollTitle));
    await tester.pumpAndSettle();
    expect(
      container.read(pdfReaderViewSettingsProvider).verticalScrollEnabled,
      isFalse,
    );

    // Seleciona modo de toque 25% / 25%.
    await tester.tap(find.text(l10n.readerTapNavigationQuarters));
    await tester.pumpAndSettle();
    expect(
      container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
      PdfPageTapMode.quarters,
    );

    // Seleciona modo de toque 50% / 50%.
    await tester.tap(find.text(l10n.readerTapNavigationHalves));
    await tester.pumpAndSettle();
    expect(
      container.read(pdfReaderViewSettingsProvider).tapNavigationMode,
      PdfPageTapMode.halves,
    );
  });
}
