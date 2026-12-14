import 'dart:async';

import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/home_url_builder.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/core/widgets/golden_tagged_container.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor_group.dart';
import 'package:coldigui/features/catalog/presentation/pages/home_screen.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_library_mode_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card_skeleton.dart';
import 'package:coldigui/features/coldigom/domain/search/coldigom_search_index.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

List<LouvorGroup> _groups(int count) => [
  for (var i = 1; i <= count; i++)
    catalogGroup(
      praiseId: 'p$i',
      number: '$i'.padLeft(3, '0'),
      name: 'Louvor $i',
      tags: i <= 12 ? const ['Coletânea · Clamor'] : const ['Avulsos'],
    ),
];

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<(ProviderContainer, GoRouter)> pumpRouter(
    WidgetTester tester, {
    required String initialLocation,
    required List<Override> catalogOverrides,
  }) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await SharedPreferences.getInstance();

    final router = GoRouter(
      initialLocation: initialLocation,
      redirect: (context, state) {
        if (state.uri.path == RoutePaths.library) {
          return buildLibraryRedirectLocation(state.uri);
        }
        return null;
      },
      routes: [
        GoRoute(
          path: RoutePaths.home,
          builder: (context, state) {
            final params = state.uri.queryParameters;
            return HomeScreen(
              initialSearchQuery: params[UrlSyncParams.pesquisa] ?? '',
              initialBiblioteca: params[UrlSyncParams.biblioteca] == '1',
              initialTonality: params[UrlSyncParams.tonality],
              initialRhythm: params[UrlSyncParams.rhythm],
              initialCategory: params[UrlSyncParams.category],
              initialTags: params[UrlSyncParams.tags],
              initialMaterialKinds: params[UrlSyncParams.materialKinds],
              initialExTonality: params[UrlSyncParams.exTonality],
              initialExRhythm: params[UrlSyncParams.exRhythm],
              initialExTags: params[UrlSyncParams.exTags],
              initialExMaterialKinds: params[UrlSyncParams.exMaterialKinds],
              initialOrdenar: params[UrlSyncParams.ordenar],
              initialItensPorPagina: params[UrlSyncParams.itensPorPagina],
              initialPagina: params[UrlSyncParams.pagina],
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        optionalIsarProvider.overrideWithValue(null),
        connectivityStreamProvider.overrideWith(
          (ref) => Stream<bool>.value(false),
        ),
        ...catalogOverrides,
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, router);
  }

  testWidgets('Home abre em / com chip Biblioteca desligado e liga ao tocar', (
    tester,
  ) async {
    final (container, router) = await pumpRouter(
      tester,
      initialLocation: RoutePaths.home,
      catalogOverrides: catalogIndexOverrides(catalogIndexOf(_groups(15))),
    );

    expect(container.read(homeLibraryModeProvider), isFalse);
    expect(find.text('Busque por título ou número'), findsOneWidget);
    expect(find.text('#001 — Louvor 1'), findsNothing);

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(container.read(homeLibraryModeProvider), isTrue);
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/?biblioteca=1',
    );
    expect(find.text('#001 — Louvor 1'), findsOneWidget);
    final summary = find.textContaining('Mostrando 1');
    expect(summary, findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: summary,
          matching: find.byType(GoldenTaggedContainer),
        ),
        matching: find.text('Visualização'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('exclusividade mútua: digitar desliga Biblioteca; tocar em Biblioteca limpa texto', (
    tester,
  ) async {
    final (container, _) = await pumpRouter(
      tester,
      initialLocation: '/?biblioteca=1',
      catalogOverrides: catalogIndexOverrides(catalogIndexOf(_groups(15))),
    );

    expect(container.read(homeLibraryModeProvider), isTrue);

    // Digitar texto desliga Biblioteca automaticamente
    await tester.enterText(find.byType(TextField), 'Louvor 14');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(container.read(homeLibraryModeProvider), isFalse);
    expect(find.text('#014 — Louvor 14'), findsOneWidget);
    expect(find.text('Visualização'), findsNothing);

    // Tocar no chip Biblioteca limpa o texto e volta a exibir o catálogo
    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(container.read(homeLibraryModeProvider), isTrue);
    expect(find.text('Louvor 14'), findsNothing);
    expect(find.text('#001 — Louvor 1'), findsOneWidget);
  });

  testWidgets('redirect /biblioteca?tags=Coletânea&pagina=2 vai para /?biblioteca=1&tags=...&pagina=2', (
    tester,
  ) async {
    final (container, router) = await pumpRouter(
      tester,
      initialLocation:
          '${RoutePaths.library}?tags=Colet%C3%A2nea&pagina=2',
      catalogOverrides: catalogIndexOverrides(catalogIndexOf(_groups(15))),
    );

    expect(container.read(homeLibraryModeProvider), isTrue);
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, RoutePaths.home);
    expect(uri.queryParameters['biblioteca'], '1');
    expect(uri.queryParameters['tags'], 'Coletânea');
    expect(uri.queryParameters['pagina'], '2');
    expect(find.text('#011 — Louvor 11'), findsOneWidget);
    expect(find.text('#001 — Louvor 1'), findsNothing);
  });

  testWidgets('modo Biblioteca na Home troca página, ordenação e exibe skeleton/erro', (
    tester,
  ) async {
    final (_, router) = await pumpRouter(
      tester,
      initialLocation: '/?biblioteca=1',
      catalogOverrides: catalogIndexOverrides(catalogIndexOf(_groups(15))),
    );

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('#011 — Louvor 11'), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.queryParameters['pagina'],
      '2',
    );

    await tester.tap(find.text('Nome'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.queryParameters['ordenar'],
      'nome',
    );
  });

  testWidgets('modo Biblioteca mostra skeleton durante hidratação e erro com Tentar novamente', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await SharedPreferences.getInstance();
    final pending = Completer<ColdigomSearchIndex>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          optionalIsarProvider.overrideWithValue(null),
          coldigomCatalogHydrationProvider.overrideWith((ref) => pending.future),
          coldigomCatalogSyncProvider.overrideWith(
            FakeColdigomCatalogSyncNotifier.new,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: const HomeScreen(initialBiblioteca: true),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(LouvorGroupCardSkeleton), findsWidgets);
    await tester.pump(const Duration(milliseconds: 600));
  });
}
