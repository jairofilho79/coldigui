import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/catalog/domain/entities/material_kind_taxonomy.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filters_sheet.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/features/catalog/presentation/widgets/material_kind_chips.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_kind_prefs_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final sampleTaxonomy = MaterialKindTaxonomy(
    classes: const [
      MaterialKindClass(id: 'banda', label: 'Banda'),
      MaterialKindClass(id: 'metais', label: 'Metais'),
    ],
    kinds: const {
      'k-cifra': MaterialKindTaxon(name: 'Cifra', classId: 'banda', order: 10),
      'k-sax': MaterialKindTaxon(name: 'Saxofone', classId: 'metais', order: 10),
      'k-sax-alto': MaterialKindTaxon(
        name: 'Saxofone alto',
        classId: 'metais',
        parentId: 'k-sax',
        order: 20,
      ),
      'k-sax-tenor': MaterialKindTaxon(
        name: 'Saxofone tenor',
        classId: 'metais',
        parentId: 'k-sax',
        order: 30,
      ),
    },
  );

  final sampleIndex = catalogIndexOf([
    catalogGroup(
      praiseId: 'p1',
      number: '001',
      name: 'Louvor 1',
      tonality: 'D',
      rhythm: 'Básico',
      tags: const ['Coletânea 2027 · Corinhos'],
      pdfKinds: const {'k-cifra': 'Cifra', 'k-sax': 'Saxofone'},
    ),
    catalogGroup(
      praiseId: 'p2',
      number: '002',
      name: 'Louvor 2',
      tonality: 'Dm',
      rhythm: 'Balada',
      tags: const ['Coletânea 2027 · Clamor'],
      pdfKinds: const {'k-cifra': 'Cifra', 'k-sax-alto': 'Saxofone alto'},
    ),
    catalogGroup(
      praiseId: 'p3',
      number: '003',
      name: 'Louvor 3',
      tonality: 'Db',
      rhythm: 'Fox',
      tags: const ['CIAs'],
      pdfKinds: const {'k-sax-tenor': 'Saxofone tenor'},
    ),
    for (var i = 4; i <= 11; i++)
      catalogGroup(
        praiseId: 'p$i',
        number: '00$i',
        name: 'Louvor $i',
        tonality: 'G',
        rhythm: 'Ritmo Extra $i',
        tags: [if (i <= 9) 'Coletânea 2027 · Seção $i' else 'CIAs'],
        pdfKinds: const {'k-cifra': 'Cifra'},
      ),
  ]);

  Future<ProviderContainer> pumpHarness(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Map<String, int> favoriteRank = const {},
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...catalogIndexOverrides(sampleIndex),
        coldigomKindTaxonomyProvider.overrideWithValue(sampleTaxonomy),
        favoriteMaterialKindRankProvider.overrideWithValue(favoriteRank),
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
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: FiltersPanel(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('smartphone (<600px) abre Bottom Sheet; tablet (>=600px) abre Dialog', (
    tester,
  ) async {
    await pumpHarness(tester, size: const Size(390, 844));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogFiltersSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.byTooltip('Fechar filtros'));
    await tester.pumpAndSettle();

    // Tablet retrato (768x1024)
    await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogFiltersSheet), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('T2 tons: 7 notas em linha abrem bandeja de variantes e atualizam contagem ao vivo', (
    tester,
  ) async {
    final container = await pumpHarness(tester, size: const Size(390, 844));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Ver 11 louvores'), findsOneWidget);
    // Variantes de D só aparecem ao tocar na nota-base D.
    expect(find.text('Dm'), findsNothing);

    await tester.tap(find.text('D'));
    await tester.pumpAndSettle();

    expect(find.text('Variantes de D'), findsOneWidget);
    expect(find.text('Dm'), findsOneWidget);
    expect(find.text('Db'), findsOneWidget);

    await tester.tap(find.text('Dm'));
    await tester.pumpAndSettle();

    expect(container.read(catalogFiltersProvider).tonalities, {'Dm'});
    expect(find.text('Ver 1 louvor'), findsOneWidget);
  });

  testWidgets('S1 tags: drill-down na coleção com busca local e retorno limpo', (
    tester,
  ) async {
    final container = await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    // Subtags não poluem a tela principal.
    expect(find.text('Corinhos'), findsNothing);
    expect(find.text('Coletânea 2027'), findsOneWidget);

    await tester.tap(find.text('Coletânea 2027'));
    await tester.pumpAndSettle();

    expect(find.text('Toda a coleção (8)'), findsOneWidget);
    expect(find.text('Corinhos'), findsOneWidget);
    expect(find.text('Clamor'), findsOneWidget);

    // Busca local dentro das seções.
    await tester.enterText(
      find.byType(TextField),
      'corin',
    );
    await tester.pumpAndSettle();
    expect(find.text('Corinhos'), findsOneWidget);
    expect(find.text('Clamor'), findsNothing);

    await tester.tap(find.text('Corinhos'));
    await tester.pumpAndSettle();
    expect(container.read(catalogFiltersProvider).tags, {
      'Coletânea 2027 · Corinhos',
    });

    await tester.tap(find.byTooltip('Voltar aos filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Coleções e tags'), findsOneWidget);
  });

  testWidgets('Materiais: favoritos com fallback para Mais usados + Ver todos com accordions sem chips TIPO', (
    tester,
  ) async {
    // Sem favoritos -> fallback "Mais usados"
    await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Mais usados'), findsOneWidget);
    expect(find.text('Seus materiais favoritos'), findsNothing);
    await tester.tap(find.byTooltip('Fechar filtros'));
    await tester.pumpAndSettle();

    // Com favoritos -> "Seus materiais favoritos"
    final container = await pumpHarness(
      tester,
      size: const Size(768, 1024),
      favoriteRank: const {'k-sax-alto': 0, 'k-cifra': 1},
    );
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Seus materiais favoritos'), findsOneWidget);
    expect(find.text('Saxofone alto'), findsOneWidget);

    await tester.tap(find.text('Ver todos (4)'));
    await tester.pumpAndSettle();

    expect(find.text('Todos os materiais'), findsOneWidget);
    // Chips antigos de TIPO não existem mais.
    expect(find.byType(MaterialTypeChip), findsNothing);
    // Classes aparecem fechadas por padrão.
    expect(find.text('Metais'), findsOneWidget);
    expect(find.byType(MaterialKindFamilyChip), findsNothing);

    // Abre o accordion Metais e expande a família Saxofone.
    await tester.tap(find.text('Metais'));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialKindFamilyChip), findsOneWidget);

    await tester.tap(find.byTooltip('Ver variantes de Saxofone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saxofone alto'));
    await tester.pumpAndSettle();

    expect(container.read(catalogFiltersProvider).materialKindIds, {
      'k-sax-alto',
    });
  });

  testWidgets('Busca universal encontra tons, tags, materiais e ritmos simultaneamente', (
    tester,
  ) async {
    final container = await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'sax');
    await tester.pumpAndSettle();

    expect(find.textContaining('Saxofone alto'), findsOneWidget);
    await tester.tap(find.textContaining('Saxofone alto'));
    await tester.pumpAndSettle();
    expect(container.read(catalogFiltersProvider).materialKindIds, {
      'k-sax-alto',
    });
  });

  testWidgets('Ritmos: exibe principais e expande extras sob demanda', (
    tester,
  ) async {
    await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    final showMore = find.text('Ver mais (3)');
    await tester.ensureVisible(showMore);
    expect(showMore, findsOneWidget);

    await tester.tap(showMore);
    await tester.pumpAndSettle();
    expect(find.text('Ver menos'), findsOneWidget);
  });

  testWidgets('seletor [Incluir | Ocultar] alterna modo sem overflow em 360px, 768px e 1280px e funciona nas sub-views', (
    tester,
  ) async {
    for (final size in [
      const Size(360, 640),
      const Size(768, 1024),
      const Size(1280, 800),
    ]) {
      SharedPreferences.setMockInitialValues({});
      final container = await pumpHarness(tester, size: size);
      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();

      expect(find.text('Incluir'), findsOneWidget);
      expect(find.text('Ocultar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Troca para modo Ocultar
      await tester.tap(find.text('Ocultar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Toque nos itens para ocultá-los dos resultados'),
        findsOneWidget,
      );

      // Oculta um ritmo no overview
      await tester.ensureVisible(find.text('Fox'));
      await tester.tap(find.text('Fox'));
      await tester.pumpAndSettle();
      expect(container.read(catalogFiltersProvider).excludedRhythms, {'Fox'});

      // Entra na sub-view de Tags — seletor continua acessível
      await tester.ensureVisible(find.text('Coletânea 2027'));
      await tester.tap(find.text('Coletânea 2027'));
      await tester.pumpAndSettle();
      expect(find.text('Incluir'), findsOneWidget);
      expect(find.text('Ocultar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Corinhos'));
      await tester.pumpAndSettle();
      expect(container.read(catalogFiltersProvider).excludedTags, {
        'Coletânea 2027 · Corinhos',
      });

      // Volta para overview e entra em Todos os materiais
      await tester.tap(find.byTooltip('Voltar aos filtros'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ver todos (4)'));
      await tester.tap(find.text('Ver todos (4)'));
      await tester.pumpAndSettle();
      expect(find.text('Incluir'), findsOneWidget);
      expect(find.text('Ocultar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Banda'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cifra'));
      await tester.pumpAndSettle();
      expect(container.read(catalogFiltersProvider).excludedMaterialKindIds, {
        'k-cifra',
      });

      await tester.tap(find.byTooltip('Fechar filtros'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('long-press e clique direito em chips alternam Ocultar mesmo com seletor em Incluir', (
    tester,
  ) async {
    final container = await pumpHarness(tester, size: const Size(768, 1024));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    // Long-press em ritmo "Fox" estando no modo Incluir -> vai para Ocultar
    await tester.ensureVisible(find.text('Fox'));
    await tester.longPress(find.text('Fox'));
    await tester.pumpAndSettle();
    expect(container.read(catalogFiltersProvider).excludedRhythms, {'Fox'});
    expect(container.read(catalogFiltersProvider).rhythms, isEmpty);

    // Clique direito (secondary mouse button) em tom "Dm" -> vai para Ocultar
    await tester.ensureVisible(find.text('D'));
    await tester.tap(find.text('D'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dm'), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(container.read(catalogFiltersProvider).excludedTonalities, {'Dm'});

    // Clique direito novamente desmarca de Ocultar
    await tester.tap(find.text('Dm'), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(container.read(catalogFiltersProvider).excludedTonalities, isEmpty);
  });
}
