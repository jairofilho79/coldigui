import 'dart:convert';

import 'package:coldigui/core/constants/storage_keys.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filters_sheet.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/features/library/presentation/providers/library_view_settings_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<(ProviderContainer, SharedPreferences)> pumpPanel(
    WidgetTester tester, {
    bool initiallyExpanded = false,
    Map<String, Object> prefsValues = const {},
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...catalogIndexOverrides(
          catalogIndexOf([
            catalogGroup(
              praiseId: 'p1',
              number: '001',
              name: 'Aleluia',
              tonality: 'Dm',
              rhythm: 'Fox',
              tags: const ['PES'],
            ),
          ]),
        ),
        connectivityStreamProvider.overrideWith(
          (ref) => const Stream<bool>.empty(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FiltersPanel(
                initiallyExpanded: initiallyExpanded,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, prefs);
  }

  testWidgets('sem filtros ativos: botão de limpar não é renderizado', (
    tester,
  ) async {
    await pumpPanel(tester);

    expect(find.text('Limpar filtros'), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets(
    'com filtros ativos: exibe pílula removível e botão de limpar com borda dourada',
    (tester) async {
      final (container, _) = await pumpPanel(tester);

      container.read(catalogFiltersProvider.notifier).toggleTonality('Dm');
      await tester.pumpAndSettle();

      expect(find.text('Tom: Dm'), findsOneWidget);
      final clearFinder = find.widgetWithText(OutlinedButton, 'Limpar filtros');
      expect(clearFinder, findsOneWidget);

      final button = tester.widget<OutlinedButton>(clearFinder);
      final style = button.style;
      expect(style, isNotNull);

      expect(style!.foregroundColor?.resolve({}), AppColors.textLight);
      final side = style.side?.resolve({});
      expect(side?.color, AppColors.gold);
      expect(side?.width, 1.5);
      final shape = style.shape?.resolve({});
      expect(shape, isA<RoundedRectangleBorder>());
      final border = shape as RoundedRectangleBorder;
      expect(border.borderRadius, BorderRadius.circular(24));
    },
  );

  testWidgets(
    'tocar na pílula ativa remove apenas aquele filtro sem abrir o sheet',
    (tester) async {
      final (container, _) = await pumpPanel(
        tester,
        prefsValues: {
          StorageKeys.catalogFilters: jsonEncode({
            'v': 3,
            'tonalities': ['Dm'],
            'rhythms': ['Fox'],
          }),
        },
      );

      expect(find.byType(CatalogFiltersSheet), findsNothing);
      expect(find.text('Filtros (2)'), findsOneWidget);
      expect(find.text('Tom: Dm'), findsOneWidget);
      expect(find.text('Ritmo: Fox'), findsOneWidget);

      await tester.tap(find.text('Tom: Dm'));
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).tonalities, isEmpty);
      expect(container.read(catalogFiltersProvider).rhythms, {'Fox'});
      expect(find.text('Filtros (1)'), findsOneWidget);
      expect(find.byType(CatalogFiltersSheet), findsNothing);
    },
  );

  testWidgets(
    'tocar no botão de limpar na barra esvazia os filtros e não abre o sheet',
    (tester) async {
      final (container, prefs) = await pumpPanel(
        tester,
        prefsValues: {
          StorageKeys.catalogFilters: jsonEncode({
            'v': 3,
            'tonalities': ['Dm'],
          }),
        },
      );

      expect(find.byType(CatalogFiltersSheet), findsNothing);
      expect(find.text('Filtros (1)'), findsOneWidget);
      expect(find.text('Limpar filtros'), findsOneWidget);

      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).isEmpty, isTrue);
      expect(prefs.getString(StorageKeys.catalogFilters), isNull);
      expect(find.text('Limpar filtros'), findsNothing);
      expect(find.text('Filtros'), findsOneWidget);
      expect(find.byType(CatalogFiltersSheet), findsNothing);
    },
  );

  testWidgets(
    'tocar no botão de limpar dentro do sheet esvazia os filtros e mantém o sheet aberto',
    (tester) async {
      final (container, _) = await pumpPanel(tester);

      container.read(catalogFiltersProvider.notifier).toggleRhythm('Fox');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Filtros (1)'));
      await tester.pumpAndSettle();

      expect(find.byType(CatalogFiltersSheet), findsOneWidget);
      final sheetClear = find.descendant(
        of: find.byType(CatalogFiltersSheet),
        matching: find.text('Limpar filtros'),
      );
      expect(sheetClear, findsOneWidget);

      await tester.tap(sheetClear);
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).isEmpty, isTrue);
      expect(sheetClear, findsNothing);
      expect(find.byType(CatalogFiltersSheet), findsOneWidget);
    },
  );

  testWidgets(
    'limpar filtros reseta a página da visualização para 1',
    (tester) async {
      final (container, prefs) = await pumpPanel(
        tester,
        initiallyExpanded: true,
      );

      container.read(catalogFiltersProvider.notifier).toggleRhythm('Fox');
      container.read(libraryViewSettingsProvider.notifier).setPage(3);
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).rhythms, {'Fox'});
      expect(container.read(libraryViewSettingsProvider).page, 3);

      await tester.tap(find.text('Limpar filtros'));
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).isEmpty, isTrue);
      expect(container.read(libraryViewSettingsProvider).page, 1);
      expect(prefs.getString(StorageKeys.catalogFilters), isNull);
    },
  );
}
