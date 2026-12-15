import 'dart:async';

import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/utils/url_sync_params.dart';
import 'package:coldigui/features/app_shell/presentation/shell_scaffold.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/stage_wakelock.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor_group.dart';
import 'package:coldigui/features/catalog/presentation/pages/home_screen.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/home_library_mode_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_paginated_swipe_view.dart';
import 'package:coldigui/features/catalog/presentation/widgets/louvor_group_card.dart';
import 'package:coldigui/features/coldigom/data/providers/coldigom_providers.dart';
import 'package:coldigui/features/coldigom/domain/repositories/coldigom_search_repository.dart';
import 'package:coldigui/features/catalog/domain/ports/search_cancellation.dart';
import 'package:coldigui/features/library/presentation/providers/library_view_settings_provider.dart';
import 'package:coldigui/features/playlists/presentation/providers/playlist_sync_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart' hide SearchBar;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';
import '../../../helpers/legacy_ids_normalizer_test_helpers.dart';

class _EmptyRemoteColdigomRepo implements ColdigomSearchRepository {
  @override
  Future<ColdigomSearchResult> search(
    String query, {
    int page = 1,
    SearchCancellation? cancellation,
  }) async {
    return ColdigomSearchResult(
      groups: const [],
      louvores: const [],
      page: page,
      hasNextPage: false,
    );
  }
}

class _FixedAuthNotifier extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => null;
}

class _FixedPlaylistSync extends PlaylistSyncNotifier {
  @override
  PlaylistSyncState build() => const PlaylistSyncState();
}

class _NoopWakelock implements StageWakelockController {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

List<LouvorGroup> _makeGroups(int count) => [
  for (var i = 1; i <= count; i++)
    catalogGroup(
      praiseId: 'p$i',
      number: '$i'.padLeft(3, '0'),
      name: i == 1 ? 'Zebra Louvor 01' : 'Louvor ${'$i'.padLeft(2, '0')}',
      tonality: i <= 12 ? 'C' : 'G',
      tags: i <= 5 ? const ['Alfa'] : const ['Avulsos'],
    ),
];

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<(ProviderContainer, GoRouter)> pumpHomeRouter(
    WidgetTester tester, {
    required Size size,
    String initialLocation = RoutePaths.home,
    List<LouvorGroup>? groups,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await SharedPreferences.getInstance();

    final router = GoRouter(
      initialLocation: initialLocation,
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
        coldigomSearchRepositoryProvider.overrideWithValue(
          _EmptyRemoteColdigomRepo(),
        ),
        ...catalogIndexOverrides(catalogIndexOf(groups ?? _makeGroups(25))),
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

  testWidgets(
    'swipe esquerda e direita vira página e sincroniza ?pagina=N',
    (tester) async {
      final (container, router) = await pumpHomeRouter(
        tester,
        size: const Size(800, 1200),
        initialLocation: '/?biblioteca=1',
      );

      expect(container.read(libraryViewSettingsProvider).page, 1);
      expect(find.textContaining('#001'), findsOneWidget);
      expect(find.textContaining('#011'), findsNothing);

      // Arrasta para a esquerda -> avança para página 2
      await tester.drag(
        find.byType(CatalogPaginatedSwipeView),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 2);
      expect(
        router.routerDelegate.currentConfiguration.uri.queryParameters['pagina'],
        '2',
      );
      expect(find.textContaining('#011'), findsOneWidget);

      // Arrasta para a direita -> volta para página 1
      await tester.drag(
        find.byType(CatalogPaginatedSwipeView),
        const Offset(500, 0),
      );
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 1);
      expect(
        router.routerDelegate.currentConfiguration.uri.queryParameters['pagina'],
        isNull,
      );
      expect(find.textContaining('#001'), findsOneWidget);
    },
  );

  testWidgets(
    'mobile <600px: Visualização rola junto com a lista; swipe vira página e nova página começa no topo do scroll',
    (tester) async {
      final (container, router) = await pumpHomeRouter(
        tester,
        size: const Size(500, 700),
        initialLocation: '/?biblioteca=1',
      );

      // No mobile os controles de Visualização vivem dentro da lista
      // rolável (primeiro item da página 1), não fixos acima dela.
      expect(
        find.descendant(
          of: find.byType(CatalogPaginatedSwipeView),
          matching: find.text('Visualização'),
        ),
        findsOneWidget,
      );

      // Rola a lista da página 1 para baixo: o card Visualização sai da tela.
      final listFinder = find.descendant(
        of: find.byType(CatalogPaginatedSwipeView),
        matching: find.byType(ListView),
      );
      await tester.drag(listFinder.first, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.text('Visualização'), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);

      // Swipe horizontal a partir dos cards avança para a página 2.
      await tester.drag(
        find.byType(CatalogPaginatedSwipeView),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 2);
      expect(
        router.routerDelegate.currentConfiguration.uri.queryParameters['pagina'],
        '2',
      );
      expect(find.textContaining('#011'), findsOneWidget);

      // Scroll da página 2 começa no topo (pixels == 0): a página 2 não
      // exibe o cabeçalho rolável, começa direto nos cards.
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(CatalogPaginatedSwipeView),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(scrollable.position.pixels, 0);
    },
  );

  testWidgets(
    'busca textual multipágina permite swipe; busca com <= 1 página oculta controles e desativa swipe',
    (tester) async {
      final (container, router) = await pumpHomeRouter(
        tester,
        size: const Size(800, 1200),
        initialLocation: RoutePaths.home,
      );

      // 25 grupos contêm "Louvor" (Louvor 02..25 + Zebra Louvor 01) -> 3 páginas
      await tester.enterText(find.byType(TextField), 'Louvor');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Visualização'), findsNothing);
      expect(find.text('Mostrando 1–10 de 25 resultados'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(find.byType(DropdownButton<int>), findsOneWidget);

      final multiPageView = tester.widget<PageView>(find.byType(PageView));
      expect(multiPageView.physics, isA<PageScrollPhysics>());

      await tester.drag(
        find.byType(CatalogPaginatedSwipeView),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 2);
      expect(
        router.routerDelegate.currentConfiguration.uri.queryParameters['pagina'],
        '2',
      );
      expect(find.text('Mostrando 11–20 de 25 resultados'), findsOneWidget);

      // Agora busca com <= 10 resultados ("Zebra" tem 1 resultado)
      await tester.enterText(find.byType(TextField), 'Zebra');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 1);
      expect(find.text('Mostrando 1–1 de 1 resultados'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(find.byType(DropdownButton<int>), findsNothing);

      final singlePageView = tester.widget<PageView>(find.byType(PageView));
      expect(singlePageView.physics, isA<NeverScrollableScrollPhysics>());
    },
  );

  testWidgets(
    'trocar query, filtro, ordenação, itensPorPagina ou chip Biblioteca reseta página para 1',
    (tester) async {
      final (container, _) = await pumpHomeRouter(
        tester,
        size: const Size(800, 1200),
        initialLocation: '/?biblioteca=1&pagina=2',
      );

      expect(container.read(libraryViewSettingsProvider).page, 2);

      // 1. Trocar ordenação reseta página para 1
      await tester.tap(find.text('Nome'));
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 1);

      // Volta para página 2 e muda itensPorPagina -> reseta para 1
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 2);

      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('25 por página').last);
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 1);

      // Ajusta para 10 e vai à página 2, aplica filtro -> reseta para 1
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10 por página').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 2);

      container
          .read(catalogFiltersProvider.notifier)
          .toggleTonality('C');
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 1);

      // Vai à página 2, desliga Biblioteca -> reseta para 1
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(container.read(libraryViewSettingsProvider).page, 2);

      await tester.tap(find.text('Biblioteca'));
      await tester.pumpAndSettle();
      expect(container.read(homeLibraryModeProvider), isFalse);
      expect(container.read(libraryViewSettingsProvider).page, 1);
    },
  );

  testWidgets(
    'lista é sempre 1 coluna (abaixo e acima de 1024px), limitada a 896px',
    (tester) async {
      // < 1024 px -> 1 coluna
      await pumpHomeRouter(
        tester,
        size: const Size(900, 1000),
        initialLocation: '/?biblioteca=1',
      );

      final narrowCard1 = tester.getTopLeft(find.textContaining('#001'));
      final narrowCard2 = tester.getTopLeft(find.textContaining('#002'));
      expect(narrowCard2.dy, greaterThan(narrowCard1.dy));
      expect(narrowCard2.dx, equals(narrowCard1.dx));

      // >= 1024 px -> continua 1 coluna, sem esticar aos antigos 1140px:
      // 896 de conteúdo menos os 24px de padding horizontal de cada lado.
      await pumpHomeRouter(
        tester,
        size: const Size(1200, 1000),
        initialLocation: '/?biblioteca=1&itensPorPagina=10',
      );

      final wideCard1 = tester.getTopLeft(find.textContaining('#001'));
      final wideCard2 = tester.getTopLeft(find.textContaining('#002'));
      expect(wideCard2.dy, greaterThan(wideCard1.dy));
      expect(wideCard2.dx, equals(wideCard1.dx));

      final firstCardWidth = tester
          .getRect(find.byType(LouvorGroupCard).first)
          .width;
      expect(firstCardWidth, lessThanOrEqualTo(896 - 48));
      expect(firstCardWidth, greaterThan(800));
    },
  );

  testWidgets(
    'mobile 360px no ShellScaffold: borda esquerda abre Drawer sem virar página; centro volta para página 1',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = await SharedPreferences.getInstance();

      final router = GoRouter(
        initialLocation: '/?biblioteca=1&pagina=2',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) =>
                ShellScaffold(navigationShell: navigationShell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: RoutePaths.playlists,
                    builder: (_, _) => const Scaffold(body: Text('Listas')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: RoutePaths.home,
                    builder: (context, state) {
                      final params = state.uri.queryParameters;
                      return HomeScreen(
                        initialSearchQuery:
                            params[UrlSyncParams.pesquisa] ?? '',
                        initialBiblioteca:
                            params[UrlSyncParams.biblioteca] == '1',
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
                    path: RoutePaths.profile,
                    builder: (_, _) => const Scaffold(body: Text('Perfil')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer(
        overrides: [
          noOpLegacyMaterialIdsNormalizerOverride(),
          sharedPreferencesProvider.overrideWithValue(prefs),
          isarInitializerProvider.overrideWith(
            (ref) => Completer<Isar>().future,
          ),
          optionalIsarProvider.overrideWithValue(null),
          connectivityStreamProvider.overrideWith(
            (ref) => Stream<bool>.value(false),
          ),
          playlistSyncProvider.overrideWith(_FixedPlaylistSync.new),
          authStateProvider.overrideWith(_FixedAuthNotifier.new),
          stageWakelockProvider.overrideWithValue(_NoopWakelock()),
          coldigomSearchRepositoryProvider.overrideWithValue(
            _EmptyRemoteColdigomRepo(),
          ),
          ...catalogIndexOverrides(catalogIndexOf(_makeGroups(25))),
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

      expect(container.read(libraryViewSettingsProvider).page, 2);

      final swipeRect = tester.getRect(find.byType(CatalogPaginatedSwipeView));
      final swipeY = swipeRect.center.dy;

      // Arraste a partir da borda esquerda (x = 8) abre o Drawer sem trocar de página
      await tester.dragFrom(Offset(8, swipeY), const Offset(220, 0));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsOneWidget);
      expect(container.read(libraryViewSettingsProvider).page, 2);

      // Fecha o Drawer tocando no scrim à direita
      await tester.tapAt(const Offset(340, 420));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsNothing);

      // Arraste para a direita no centro da lista volta para a página 1
      await tester.dragFrom(Offset(swipeRect.center.dx, swipeY), const Offset(220, 0));
      await tester.pumpAndSettle();

      expect(container.read(libraryViewSettingsProvider).page, 1);
      expect(find.textContaining('#001'), findsOneWidget);
    },
  );
}
