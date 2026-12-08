import 'dart:convert';

import 'package:coldigui/core/constants/storage_keys.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/catalog/presentation/pages/home_screen.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filters_sheet.dart';
import 'package:coldigui/features/library/presentation/pages/library_screen.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

/// Filtros gravados (C13) restringem a busca da página inicial mesmo sem
/// nada na URL — o painel não pode escondê-los colapsado e mudo.
Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...catalogIndexOverrides(
          catalogIndexOf([
            catalogGroup(
              praiseId: 'p1',
              number: '001',
              name: 'Aleluia',
              tonality: 'G',
              tags: const ['PES'],
            ),
          ]),
        ),
        connectivityStreamProvider.overrideWith(
          (ref) => const Stream<bool>.empty(),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: Scaffold(body: screen),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void _persistFilters() {
  final payload = jsonEncode({
    'v': 2,
    'tonalities': ['G'],
    'tags': ['PES'],
  });
  SharedPreferences.setMockInitialValues({
    StorageKeys.catalogFilters: payload,
    StorageKeys.libraryCatalogFilters: payload,
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'página inicial com filtros gravados: exibe «Filtros (2)» e pílulas removíveis sem bloquear a tela',
    (tester) async {
      _persistFilters();

      await _pump(tester, const HomeScreen());

      expect(find.byType(CatalogFiltersSheet), findsNothing);
      expect(find.text('Filtros (2)'), findsOneWidget);
      expect(find.text('Tom: G'), findsOneWidget);
      expect(find.text('PES'), findsOneWidget);
      expect(find.text('Limpar filtros'), findsOneWidget);
    },
  );

  testWidgets('/biblioteca com filtros gravados: exibe contagem e pílulas ativas', (
    tester,
  ) async {
    _persistFilters();

    await _pump(tester, const LibraryScreen());

    expect(find.byType(CatalogFiltersSheet), findsNothing);
    expect(find.text('Filtros (2)'), findsOneWidget);
    expect(find.text('Tom: G'), findsOneWidget);
    expect(find.text('PES'), findsOneWidget);
  });

  testWidgets('sem filtros: barra compacta sem pílulas ativas', (
    tester,
  ) async {
    await _pump(tester, const HomeScreen());

    expect(find.byType(CatalogFiltersSheet), findsNothing);
    expect(find.text('Filtros'), findsOneWidget);
    expect(find.textContaining('Filtros ('), findsNothing);
    expect(find.text('Limpar filtros'), findsNothing);
  });
}
