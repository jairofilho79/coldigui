import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/home_url_builder.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/features/catalog/presentation/pages/home_screen.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_library_mode_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<GoRouter> pumpRouter(
    WidgetTester tester, {
    required String initialLocation,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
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
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(body: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.home,
                  builder: (context, state) {
                    final params = state.uri.queryParameters;
                    return HomeScreen(
                      initialSearchQuery: params[UrlSyncParams.pesquisa] ?? '',
                      initialBiblioteca:
                          params[UrlSyncParams.biblioteca] == '1',
                      initialTonality: params[UrlSyncParams.tonality],
                      initialRhythm: params[UrlSyncParams.rhythm],
                      initialCategory: params[UrlSyncParams.category],
                      initialTags: params[UrlSyncParams.tags],
                      initialMaterialKinds: params[UrlSyncParams.materialKinds],
                      initialExTonality: params[UrlSyncParams.exTonality],
                      initialExRhythm: params[UrlSyncParams.exRhythm],
                      initialExTags: params[UrlSyncParams.exTags],
                      initialExMaterialKinds:
                          params[UrlSyncParams.exMaterialKinds],
                      initialOrdenar: params[UrlSyncParams.ordenar],
                      initialItensPorPagina:
                          params[UrlSyncParams.itensPorPagina],
                      initialPagina: params[UrlSyncParams.pagina],
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.playlists,
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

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
                tonality: 'Dm',
                tags: const ['Coletânea · Clamor'],
              ),
            ]),
          ),
          connectivityStreamProvider.overrideWith(
            (ref) => Stream<bool>.value(false),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Uri currentUri(GoRouter router) =>
      router.routerDelegate.currentConfiguration.uri;

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  testWidgets('filtro mexido na página inicial não leva para outra aba', (
    tester,
  ) async {
    final router = await pumpRouter(tester, initialLocation: RoutePaths.home);
    router.go(RoutePaths.playlists);
    await tester.pumpAndSettle();
    expect(currentUri(router).path, RoutePaths.playlists);

    containerOf(tester)
        .read(catalogFiltersProvider.notifier)
        .toggleTonality('Dm');
    await tester.pumpAndSettle();

    expect(currentUri(router).path, RoutePaths.playlists);
  });

  testWidgets(
    'redirect /biblioteca?category=Clamor vai para /?biblioteca=1, hidrata a subtag e limpa category da URL',
    (tester) async {
      final router = await pumpRouter(
        tester,
        initialLocation:
            '${RoutePaths.library}?${UrlSyncParams.category}=Clamor',
      );
      final container = containerOf(tester);
      expect(container.read(homeLibraryModeProvider), isTrue);
      expect(
        container.read(catalogFiltersProvider),
        const CatalogFilterState(tags: {'Coletânea', 'Coletânea · Clamor'}),
      );
      expect(currentUri(router).path, RoutePaths.home);
      expect(currentUri(router).queryParameters[UrlSyncParams.biblioteca], '1');

      container.read(catalogFiltersProvider.notifier).toggleTag('Coletânea');
      await tester.pumpAndSettle();

      expect(container.read(catalogFiltersProvider).isEmpty, isTrue);
      expect(currentUri(router).path, RoutePaths.home);
      expect(
        currentUri(router).queryParameters,
        isNot(contains(UrlSyncParams.category)),
      );
    },
  );

  testWidgets('params ex* de exclusão sincronizam na URL da Home', (tester) async {
    final router = await pumpRouter(tester, initialLocation: '/?biblioteca=1');
    final container = containerOf(tester);

    container.read(catalogFiltersProvider.notifier)
      ..toggleTag('Coletânea')
      ..toggleTag('Coletânea · Crianças', exclude: true)
      ..toggleTonality('G', exclude: true);
    await tester.pumpAndSettle();

    final params = currentUri(router).queryParameters;
    expect(params[UrlSyncParams.biblioteca], '1');
    expect(params[UrlSyncParams.tags], 'Coletânea');
    expect(params[UrlSyncParams.exTags], 'Coletânea · Crianças');
    expect(params[UrlSyncParams.exTonality], 'G');
  });
}
