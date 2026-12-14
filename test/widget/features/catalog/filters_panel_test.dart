import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/core/tutorial/presentation/providers/tutorial_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<(ProviderContainer, SharedPreferences)> pumpFiltersPanel(
    WidgetTester tester, {
    bool initiallyExpanded = false,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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

    final tutorialController = container.read(tutorialControllerProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: SpotlightGuidePortal(
            controller: tutorialController.portalController,
            autoStart: false,
            onFinish: () => tutorialController.resetTutorialState(),
            child: Scaffold(
              body: SingleChildScrollView(
                child: FiltersPanel(
                  initiallyExpanded: initiallyExpanded,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, prefs);
  }

  group('FiltersPanel & CatalogFiltersSheet Spotlight Tutorial Targets', () {
    testWidgets('barra compacta abre o sheet e exibe alvo filters-info no cabeçalho', (
      tester,
    ) async {
      await pumpFiltersPanel(tester);
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-info',
        ),
        findsNothing,
      );

      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();

      final infoFinder = find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'filters-info',
      );
      expect(infoFinder, findsOneWidget);

      final iconBtnFinder = find.widgetWithIcon(IconButton, Icons.info_outline);
      expect(iconBtnFinder, findsOneWidget);
    });

    testWidgets('exibe alvos de seções dentro do sheet de filtros aberto', (
      tester,
    ) async {
      await pumpFiltersPanel(tester);

      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-tonality-section',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-rhythm-section',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-category-section',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-material-kind',
        ),
        findsOneWidget,
      );
    });

    testWidgets('exibe alvo filters-clear-action na barra quando há filtros ativos', (
      tester,
    ) async {
      final (container, _) = await pumpFiltersPanel(tester);

      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-clear-action',
        ),
        findsNothing,
      );

      container.read(catalogFiltersProvider.notifier).toggleTonality('Dm');
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is SpotlightGuideTarget && w.id == 'filters-clear-action',
        ),
        findsOneWidget,
      );
    });

    testWidgets('toque no botão filters-info dentro do sheet inicia o tutorial de filtros', (
      tester,
    ) async {
      final (container, _) = await pumpFiltersPanel(tester);

      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();

      final tutorialController = container.read(tutorialControllerProvider);
      expect(tutorialController.portalController.isShowing, isFalse);

      final infoBtn = find.widgetWithIcon(IconButton, Icons.info_outline);
      await tester.tap(infoBtn);
      await tester.pumpAndSettle();

      expect(tutorialController.portalController.isShowing, isTrue);
      expect(find.text('Filtro por Tonalidade'), findsOneWidget);
    });

    testWidgets('pílulas ativas distinguem Incluir (vinho/dourado) de Ocultar (cinza + visibility_off) e removem em 1 toque', (
      tester,
    ) async {
      final (container, _) = await pumpFiltersPanel(tester);

      container.read(catalogFiltersProvider.notifier)
        ..toggleTonality('Dm')
        ..toggleTag('PES', exclude: true);
      await tester.pumpAndSettle();

      expect(find.text('Filtros (2)'), findsOneWidget);
      expect(find.text('Tom: Dm'), findsOneWidget);
      expect(find.text('PES'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      final excludedPillMaterial = tester.widget<Material>(
        find.ancestor(
          of: find.text('PES'),
          matching: find.byType(Material),
        ).first,
      );
      expect(excludedPillMaterial.color, AppColors.filterExcludeBg);

      final includedPillMaterial = tester.widget<Material>(
        find.ancestor(
          of: find.text('Tom: Dm'),
          matching: find.byType(Material),
        ).first,
      );
      expect(includedPillMaterial.color, AppColors.title);

      // Tocar na pílula Ocultar remove a exclusão em 1 toque
      await tester.tap(find.text('PES'));
      await tester.pumpAndSettle();
      expect(container.read(catalogFiltersProvider).excludedTags, isEmpty);
      expect(container.read(catalogFiltersProvider).tonalities, {'Dm'});
      expect(find.text('Filtros (1)'), findsOneWidget);
    });
  });
}
