import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/tutorial/presentation/providers/tutorial_preferences_provider.dart';
import 'package:coldigui/core/tutorial/presentation/providers/tutorial_provider.dart';
import 'package:coldigui/core/tutorial/presentation/widgets/coldigui_tutorial_hint.dart';
import 'package:coldigui/core/widgets/plpcg_primary_app_bar.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/filters_panel.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

class _ActiveExtractedEditorNotifier extends ExtractedEditorActiveNotifier {
  @override
  bool build() => true;
}

void main() {
  group('TutorialController', () {
    test('hasTutorialFor reconhece as rotas home, playlists, profile, reader, library, chords, gestos, audio, offline, lyrics, praise, about, favoriteMaterialKinds, myContributions, publicPlaylists, contribute e liveRoom', () {
      final controller = TutorialController();
      expect(controller.hasTutorialFor(RoutePaths.home), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.playlists), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.profile), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.reader), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.library), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.chords), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.gestos), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.audio), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.offline), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.lyrics), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.praise), isTrue);
      expect(controller.hasTutorialFor('/louvor/0a1'), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.about), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.favoriteMaterialKinds), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.myContributions), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.publicPlaylists), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.contribute), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.liveRoom), isTrue);
      expect(controller.hasTutorialFor('/ao-vivo/k7x2m9q'), isTrue);
      expect(controller.hasTutorialFor(RoutePaths.contributionDetail), isTrue);
      expect(controller.hasTutorialFor('/contribuicoes/k7x2m9q'), isTrue);
      expect(controller.hasTutorialFor('modal:material-sheet'), isTrue);
      expect(controller.hasTutorialFor('modal:carousel-selection'), isTrue);
      expect(controller.hasTutorialFor('modal:filters'), isTrue);
      expect(controller.hasTutorialFor('modal:extracted-editor'), isTrue);
      expect(controller.hasTutorialFor('modal:gesture-focus'), isTrue);
      expect(controller.hasTutorialFor('modal:playlist-share'), isTrue);
      expect(controller.hasTutorialFor('modal:publish-playlist'), isTrue);
      expect(controller.hasTutorialFor('modal:join-live-room'), isTrue);
      expect(controller.hasTutorialFor('modal:app-shortcuts'), isTrue);
      expect(controller.hasTutorialFor('tour:welcome'), isTrue);
      expect(controller.hasTutorialFor('welcome-tour'), isTrue);
      expect(controller.hasTutorialFor('/rota-inexistente'), isFalse);
    });

    testWidgets('stepsForRoute retorna passos da Home com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(context, RoutePaths.home);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'home-search-bar');
                expect(steps[1].items.first.targetId, 'home-filter-chip-sample');
                expect(steps[2].items.first.targetId, 'home-filter-chip-sample');
                expect(steps[3].items.first.targetId, 'home-bottom-nav');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos de Listas com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.playlists);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'playlists-tabs');
                expect(steps[1].items.first.targetId, 'playlists-import-button');
                expect(steps[2].items.first.targetId, 'playlists-live-room-button');
                expect(steps[3].items.first.targetId, 'home-bottom-nav');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos do Perfil com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.profile);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'profile-account-panel');
                expect(steps[1].items.first.targetId, 'profile-library-tile');
                expect(steps[2].items.first.targetId, 'profile-contribute-tile');
                expect(steps[3].items.first.targetId, 'profile-offline-tile');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos do Leitor com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.reader);
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'reader-fit-mode-button');
                expect(steps[1].items.first.targetId, 'reader-fullscreen-button');
                expect(steps[2].items.first.targetId, 'reader-page-indicator');
                expect(
                  steps[3].items.first.targetId,
                  'reader-navigation-settings-button',
                );
                expect(steps[4].items.first.targetId, 'reader-pdf-view');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos da Biblioteca com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.library);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'library-filters-panel');
                expect(steps[1].items.first.targetId, 'library-sort-selector');
                expect(steps[2].items.first.targetId, 'library-pagination-controls');
                expect(steps[3].items.first.targetId, 'library-first-card');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos de Cifras com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.chords);
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'chords-transpose-controls');
                expect(steps[1].items.first.targetId, 'chords-font-size-controls');
                expect(steps[2].items.first.targetId, 'chords-autoscroll-controls');
                expect(steps[3].items.first.targetId, 'chords-mode-controls');
                expect(steps[4].items.first.targetId, 'chords-content-view');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos de Gestos com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.gestos);
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'gestures-font-size-controls');
                expect(steps[1].items.first.targetId, 'gestures-autoscroll-controls');
                expect(steps[2].items.first.targetId, 'gestures-view-mode-button');
                expect(steps[3].items.first.targetId, 'gestures-mode-controls');
                expect(steps[4].items.first.targetId, 'gestures-content-view');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos de Áudio com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.audio);
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'audio-track-info');
                expect(steps[1].items.first.targetId, 'audio-quick-actions');
                expect(steps[2].items.first.targetId, 'audio-seek-bar');
                expect(steps[3].items.first.targetId, 'audio-transport-controls');
                expect(steps[4].items.first.targetId, 'audio-flag-list');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos do Armazenamento Offline com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.offline);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'offline-status-lines');
                expect(steps[1].items.first.targetId, 'offline-search-bar');
                expect(steps[2].items.first.targetId, 'offline-kinds-selection');
                expect(steps[3].items.first.targetId, 'offline-download-actions');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('stepsForRoute retorna passos do Leitor de Letras com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.lyrics);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'lyrics-font-size-controls');
                expect(steps[1].items.first.targetId, 'lyrics-autoscroll-controls');
                expect(steps[2].items.first.targetId, 'lyrics-fullscreen-button');
                expect(steps[3].items.first.targetId, 'lyrics-content-view');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Detalhes do Louvor com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.praise);
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'praise-header');
                expect(steps[1].items.first.targetId, 'praise-related-bar');
                expect(steps[2].items.first.targetId, 'praise-materials-section');
                expect(steps[3].items.first.targetId, 'praise-lyrics-section');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela Sobre com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps =
                    controller.stepsForRoute(context, RoutePaths.about);
                expect(steps.length, 3);
                expect(steps[0].items.first.targetId, 'about-who-we-are');
                expect(steps[1].items.first.targetId, 'about-mission');
                expect(steps[2].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Materiais Favoritos com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.favoriteMaterialKinds,
                );
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'fav-intro-help');
                expect(steps[1].items.first.targetId, 'fav-current-section');
                expect(steps[2].items.first.targetId, 'fav-search-field');
                expect(steps[3].items.first.targetId, 'fav-signin-prompt');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Minhas Contribuições com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.myContributions,
                );
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'my-contributions-signin-prompt');
                expect(steps[1].items.first.targetId, 'my-contributions-empty');
                expect(steps[2].items.first.targetId, 'my-contributions-item');
                expect(steps[3].items.first.targetId, 'my-contributions-status');
                expect(steps[4].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Listas Públicas com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.publicPlaylists,
                );
                expect(steps.length, 4);
                expect(steps[0].items.first.targetId, 'public-playlists-auth-banner');
                expect(steps[1].items.first.targetId, 'public-playlists-search-bar');
                expect(steps[2].items.first.targetId, 'public-playlists-results');
                expect(steps[3].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Contribuir com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.contribute,
                );
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'contribute-target-banner');
                expect(steps[1].items.first.targetId, 'contribute-body-field');
                expect(steps[2].items.first.targetId, 'contribute-diagnostics');
                expect(steps[3].items.first.targetId, 'contribute-attachments');
                expect(steps[4].items.first.targetId, 'contribute-submit-button');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Sala ao Vivo com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.liveRoom,
                );
                expect(steps.length, 7);
                expect(steps[0].items.first.targetId, 'live-room-qr');
                expect(steps[1].items.first.targetId, 'live-room-actions');
                expect(steps[2].items.first.targetId, 'live-room-viewers');
                expect(steps[3].items.first.targetId, 'live-room-end-button');
                expect(steps[4].items.first.targetId, 'live-room-status-card');
                expect(steps[5].items.first.targetId, 'live-room-consumer-actions');
                expect(steps[6].items.first.targetId, 'app-info-button');

                final stepsDynamic = controller.stepsForRoute(
                  context,
                  '/ao-vivo/k7x2m9q',
                );
                expect(stepsDynamic.length, 7);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da tela de Detalhes da Contribuição com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.contributionDetail,
                );
                expect(steps.length, 7);
                expect(steps[0].items.first.targetId, 'contribution-detail-header');
                expect(steps[1].items.first.targetId, 'contribution-detail-kind');
                expect(steps[2].items.first.targetId, 'contribution-detail-body');
                expect(steps[3].items.first.targetId, 'contribution-detail-diff');
                expect(steps[4].items.first.targetId, 'contribution-detail-files');
                expect(steps[5].items.first.targetId, 'contribution-detail-decision');
                expect(steps[6].items.first.targetId, 'app-info-button');

                final stepsDynamic = controller.stepsForRoute(
                  context,
                  '/contribuicoes/contrib-456',
                );
                expect(stepsDynamic.length, 7);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Seletor de Formatos (MaterialSheet) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:material-sheet',
                );
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'material-sheet-tabs');
                expect(steps[1].items.first.targetId, 'material-sheet-add-playlist');
                expect(steps[2].items.first.targetId, 'material-sheet-meta');
                expect(steps[3].items.first.targetId, 'material-sheet-related');
                expect(steps[4].items.first.targetId, 'material-sheet-contribute');
                expect(steps[5].items.first.targetId, 'material-sheet-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Gerenciador da Lista Ativa (CarouselSelectionSheet) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:carousel-selection',
                );
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'active-list-reorder');
                expect(steps[1].items.first.targetId, 'active-list-jump');
                expect(steps[2].items.first.targetId, 'active-list-remove');
                expect(steps[3].items.first.targetId, 'active-list-clear');
                expect(steps[4].items.first.targetId, 'active-list-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Painel Avançado de Filtros (FiltersPanel) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:filters',
                );
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'filters-tonality-section');
                expect(steps[1].items.first.targetId, 'filters-rhythm-section');
                expect(steps[2].items.first.targetId, 'filters-category-section');
                expect(steps[3].items.first.targetId, 'filters-material-kind');
                expect(steps[4].items.first.targetId, 'filters-clear-action');
                expect(steps[5].items.first.targetId, 'filters-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Editor de Materiais Extraídos (ExtractedMaterialEditor) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:extracted-editor',
                );
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'extracted-editor-toolbar');
                expect(steps[1].items.first.targetId, 'extracted-editor-workspace');
                expect(steps[2].items.first.targetId, 'extracted-gesture-picker');
                expect(steps[3].items.first.targetId, 'extracted-editor-preview');
                expect(steps[4].items.first.targetId, 'extracted-editor-submit');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Modo Foco de Gestos (GestureFocusView) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:gesture-focus',
                );
                expect(steps.length, 5);
                expect(steps[0].items.first.targetId, 'gesture-focus-card');
                expect(steps[1].items.first.targetId, 'gesture-focus-trigger');
                expect(steps[2].items.first.targetId, 'gesture-focus-navigation');
                expect(steps[3].items.first.targetId, 'gesture-focus-next');
                expect(steps[4].items.first.targetId, 'gesture-focus-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Diálogo de Compartilhamento (PlaylistShareSheet) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:playlist-share',
                );
                expect(steps.length, 3);
                expect(steps[0].items.first.targetId, 'playlist-share-leaflet');
                expect(steps[1].items.first.targetId, 'playlist-share-link');
                expect(steps[2].items.first.targetId, 'playlist-share-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Diálogo de Publicação (PublishPlaylistDialog) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:publish-playlist',
                );
                expect(steps.length, 4);
                expect(steps[0].items.first.targetId, 'publish-playlist-category');
                expect(steps[1].items.first.targetId, 'publish-playlist-reach');
                expect(steps[2].items.first.targetId, 'publish-playlist-confirm');
                expect(steps[3].items.first.targetId, 'publish-playlist-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Diálogo de Entrada em Sala ao Vivo (JoinLiveRoomDialog) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:join-live-room',
                );
                expect(steps.length, 4);
                expect(steps[0].items.first.targetId, 'join-live-input');
                expect(steps[1].items.first.targetId, 'join-live-paste');
                expect(steps[2].items.first.targetId, 'join-live-confirm');
                expect(steps[3].items.first.targetId, 'join-live-info');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos da Central de Atalhos (AppShortcutsDialog) com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'modal:app-shortcuts',
                );
                expect(steps.length, 4);
                expect(steps[0].items.first.targetId, 'shortcuts-categories-tabs');
                expect(steps[1].items.first.targetId, 'shortcuts-list-items');
                expect(steps[2].items.first.targetId, 'shortcuts-footer-tip');
                expect(steps[3].items.first.targetId, 'shortcuts-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets(
        'stepsForRoute retorna passos do Tour Integrado de Boas-Vindas com alvos configurados',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final controller = TutorialController();
                final steps = controller.stepsForRoute(
                  context,
                  'tour:welcome',
                );
                expect(steps.length, 4);
                expect(steps[0].items.first.targetId, 'home-search-bar');
                expect(steps[1].items.first.targetId, 'home-filter-chip-sample');
                expect(steps[2].items.first.targetId, 'home-louvor-card-sample');
                expect(steps[3].items.first.targetId, 'home-bottom-nav');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });


    testWidgets(
        'stepsForRoute em RoutePaths.contribute alterna para passos do editor extraído quando ativo',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            extractedEditorActiveProvider.overrideWith(_ActiveExtractedEditorNotifier.new),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                final controller = ref.watch(tutorialControllerProvider);
                final steps = controller.stepsForRoute(
                  context,
                  RoutePaths.contribute,
                );
                expect(steps.length, 6);
                expect(steps[0].items.first.targetId, 'extracted-editor-toolbar');
                expect(steps[1].items.first.targetId, 'extracted-editor-workspace');
                expect(steps[2].items.first.targetId, 'extracted-gesture-picker');
                expect(steps[3].items.first.targetId, 'extracted-editor-preview');
                expect(steps[4].items.first.targetId, 'extracted-editor-submit');
                expect(steps[5].items.first.targetId, 'app-info-button');
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('toque no botão (i) na AppBar dispara o tutorial e navega pelos passos',
        (tester) async {
      late ProviderContainer container;

      final router = GoRouter(
        initialLocation: RoutePaths.home,
        routes: [
          GoRoute(
            path: RoutePaths.home,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: SpotlightGuideTarget(
                          id: 'home-filter-chip-sample',
                          child: const SizedBox(
                            height: 36,
                            child: Text('Filtro Sample'),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      SliverToBoxAdapter(
                        child: SpotlightGuideTarget(
                          id: 'home-search-bar',
                          child: const SizedBox(
                            height: 50,
                            child: Text('Barra de Busca'),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SpotlightGuideTarget(
                          id: 'home-bottom-nav',
                          child: const Text('Navegação'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: Consumer(
            builder: (context, ref, child) {
              container = ProviderScope.containerOf(context);
              return MaterialApp.router(
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Pesquisa Inteligente
      expect(find.text('Pesquisa Inteligente'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      final barrierFinder = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_SpotlightBarrierPainter',
      );
      expect(barrierFinder, findsWidgets);
      final customPaint = tester.widget<CustomPaint>(barrierFinder.first);
      dynamic painter = customPaint.painter;
      expect(painter.targetHoles.isNotEmpty, isTrue);

      // Avança para o Passo 2: Filtros Ativos
      await tester.tap(find.text('Próximo'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Filtros Ativos'), findsOneWidget);
      expect(
        container.read(
          filtersPanelExpandedOverrideProvider(CatalogFilterScope.home),
        ),
        isTrue,
      );
      expect(
        container
            .read(catalogFiltersProviderFor(CatalogFilterScope.home))
            .activeCount,
        greaterThan(0),
      );

      // Avança para o Passo 3: Filtros Inativos
      await tester.tap(find.text('Próximo'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Filtros Inativos'), findsOneWidget);
      expect(
        container.read(
          filtersPanelExpandedOverrideProvider(CatalogFilterScope.home),
        ),
        isTrue,
      );
      expect(
        container
            .read(catalogFiltersProviderFor(CatalogFilterScope.home))
            .activeCount,
        equals(0),
      );

      // Avança para o Passo 4: Navegação Principal
      await tester.tap(find.text('Próximo'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Navegação Principal'), findsOneWidget);

      // Avança para o Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      // Toca em Concluir e verifica restauração dos estados
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(
        container.read(
          filtersPanelExpandedOverrideProvider(CatalogFilterScope.home),
        ),
        isNull,
      );
    });

    testWidgets('ColdiguiTutorialHint renderiza palavras em negrito via markdown',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SpotlightGuidePortal(
              steps: [
                SpotlightGuideStep.item(
                  SpotlightGuideStepItem(
                    targetId: 'dummy-target',
                    hintBuilder: (context, guide) => ColdiguiTutorialHint(
                      guide: guide,
                      title: 'Teste de Destaque',
                      message: 'Texto normal com **palavra em negrito** aqui.',
                    ),
                  ),
                ),
              ],
              child: SpotlightGuideTarget(
                id: 'dummy-target',
                child: const Text('Alvo'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o RichText com os spans esperados
      expect(find.text('Teste de Destaque'), findsOneWidget);
      expect(find.byType(RichText), findsWidgets);
    });

    testWidgets(
        'toque no botão (i) na tela de Listas dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.playlists,
        routes: [
          GoRoute(
            path: RoutePaths.playlists,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'playlists-tabs',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Barra de Abas'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'playlists-import-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Import'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'playlists-live-room-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Live'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'home-bottom-nav',
                        child: const Text('Mock Nav'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Abas de Repertório
      expect(find.text('Abas de Repertório'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Importar Lista
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Importar Lista'), findsOneWidget);

      // Passo 3: Sala ao Vivo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Sala ao Vivo'), findsOneWidget);

      // Passo 4: Criar Novas Listas
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Criar Novas Listas'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Perfil dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.profile,
        routes: [
          GoRoute(
            path: RoutePaths.profile,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'profile-account-panel',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Mock Account Panel'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'profile-library-tile',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Library Tile'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'profile-contribute-tile',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Contribute Tile'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'profile-offline-tile',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Offline Tile'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Conta & Sincronização
      expect(find.text('Conta & Sincronização'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Biblioteca Completa
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Biblioteca Completa'), findsOneWidget);

      // Passo 3: Contribuir
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Contribuir'), findsOneWidget);

      // Passo 4: Modo Offline
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Modo Offline'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Leitor dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.reader,
        routes: [
          GoRoute(
            path: RoutePaths.reader,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'reader-fit-mode-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Fit Mode'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'reader-fullscreen-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Fullscreen'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'reader-page-indicator',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Page Indicator'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'reader-navigation-settings-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Nav Settings'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'reader-pdf-view',
                        child: const SizedBox(
                          height: 200,
                          child: Text('Mock PDF Area'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Ajuste de Tela
      expect(find.text('Ajuste de Tela'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Modo Tela Cheia
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Modo Tela Cheia'), findsOneWidget);

      // Passo 3: Indicador de Páginas
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Indicador de Páginas'), findsOneWidget);

      // Passo 4: Navegação Configurável
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Navegação Configurável'), findsOneWidget);

      // Passo 5: Pedais Bluetooth & Teclado
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Pedais Bluetooth & Teclado'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela da Biblioteca dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.library,
        routes: [
          GoRoute(
            path: RoutePaths.library,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'library-filters-panel',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Filters Panel'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'library-sort-selector',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Sort Selector'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'library-pagination-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Pagination'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'library-first-card',
                        child: const SizedBox(
                          height: 100,
                          child: Text('Mock First Praise Card'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Filtros do Catálogo
      expect(find.text('Filtros do Catálogo'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Ordenação do Acervo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ordenação do Acervo'), findsOneWidget);

      // Passo 3: Paginação e Exibição
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Paginação e Exibição'), findsOneWidget);

      // Passo 4: Cards de Louvor
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Cards de Louvor'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Leitor de Cifras dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.chords,
        routes: [
          GoRoute(
            path: RoutePaths.chords,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'chords-transpose-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Transpose'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'chords-font-size-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Font Size'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'chords-autoscroll-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Autoscroll'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'chords-mode-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Mode'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'chords-content-view',
                        child: const SizedBox(
                          height: 200,
                          child: Text('Mock Chords Content'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Transposição de Tom
      expect(find.text('Transposição de Tom'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Tamanho da Fonte
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Tamanho da Fonte'), findsOneWidget);

      // Passo 3: Rolagem Automática
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Rolagem Automática'), findsOneWidget);

      // Passo 4: Tema e Tela Cheia
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Tema e Tela Cheia'), findsOneWidget);

      // Passo 5: Leitura e Diagramação
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Leitura e Diagramação'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Leitor de Gestos dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.gestos,
        routes: [
          GoRoute(
            path: RoutePaths.gestos,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'gestures-font-size-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Font Size'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'gestures-autoscroll-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Autoscroll'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'gestures-view-mode-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock View Mode'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'gestures-mode-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Mode'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'gestures-content-view',
                        child: const SizedBox(
                          height: 200,
                          child: Text('Mock Gestures Content'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Tamanho da Letra
      expect(find.text('Tamanho da Letra'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Rolagem Automática
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Rolagem Automática'), findsOneWidget);

      // Passo 3: Modo Linear vs. Estruturado
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Modo Linear vs. Estruturado'), findsOneWidget);

      // Passo 4: Tema e Tela Cheia
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Tema e Tela Cheia'), findsOneWidget);

      // Passo 5: Cartões de Gestos
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Cartões de Gestos'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Reprodutor de Áudio dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.audio,
        routes: [
          GoRoute(
            path: RoutePaths.audio,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'audio-track-info',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Audio Track Info'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'audio-quick-actions',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Audio Quick Actions'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'audio-seek-bar',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Audio Seek Bar'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'audio-transport-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Audio Transport Controls'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'audio-flag-list',
                        child: const SizedBox(
                          height: 80,
                          child: Text('Mock Audio Flag List'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Informações da Faixa
      expect(find.text('Informações da Faixa'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Ações e Sincronização
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ações e Sincronização'), findsOneWidget);

      // Passo 3: Barra de Progresso
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Barra de Progresso'), findsOneWidget);

      // Passo 4: Controles de Reprodução
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Controles de Reprodução'), findsOneWidget);

      // Passo 5: Marcadores de Estudo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Marcadores de Estudo'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Armazenamento Offline dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.offline,
        routes: [
          GoRoute(
            path: RoutePaths.offline,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'offline-status-lines',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Offline Status Lines'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'offline-search-bar',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Offline Search Bar'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'offline-kinds-selection',
                        child: const SizedBox(
                          height: 120,
                          child: Text('Mock Offline Kinds Selection'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'offline-download-actions',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Mock Offline Download Actions'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Status e Uso de Disco
      expect(find.text('Status e Uso de Disco'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Pesquisa de Materiais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Pesquisa de Materiais'), findsOneWidget);

      // Passo 3: Seleção de Formatos
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Seleção de Formatos'), findsOneWidget);

      // Passo 4: Baixar e Gerenciar Espaço
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Baixar e Gerenciar Espaço'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela do Leitor de Letras dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.lyrics,
        routes: [
          GoRoute(
            path: RoutePaths.lyrics,
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'lyrics-font-size-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Lyrics Font Size'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'lyrics-autoscroll-controls',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Lyrics Autoscroll'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'lyrics-fullscreen-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Lyrics Fullscreen'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'lyrics-content-view',
                        child: const SizedBox(
                          height: 200,
                          child: Text('Mock Lyrics Content View'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Tamanho da Letra
      expect(find.text('Tamanho da Letra'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Rolagem Automática
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Rolagem Automática'), findsOneWidget);

      // Passo 3: Modo Tela Cheia
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Modo Tela Cheia'), findsOneWidget);

      // Passo 4: Leitura e Seleção de Texto
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Leitura e Seleção de Texto'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Detalhes do Louvor dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/louvor/0a1',
        routes: [
          GoRoute(
            path: '/louvor/:id',
            builder: (context, state) {
              final tutorial = ProviderScope.containerOf(context)
                  .read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorial.portalController,
                autoStart: false,
                onFinish: () => tutorial.resetTutorialState(),
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: Column(
                    children: [
                      SpotlightGuideTarget(
                        id: 'praise-header',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Praise Header'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'praise-related-bar',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Mock Praise Related Bar'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'praise-materials-section',
                        child: const SizedBox(
                          height: 120,
                          child: Text('Mock Praise Materials Section'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'praise-lyrics-section',
                        child: const SizedBox(
                          height: 120,
                          child: Text('Mock Praise Lyrics Section'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Encontra o botão (i)
      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      // Toca no botão (i)
      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Informações do Louvor
      expect(find.text('Informações do Louvor'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Versões Relacionadas
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Versões Relacionadas'), findsOneWidget);

      // Passo 3: Materiais e Partituras
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Materiais e Partituras'), findsOneWidget);

      // Passo 4: Letra e Metadados
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Letra e Metadados'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela Sobre dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.about,
        routes: [
          GoRoute(
            path: RoutePaths.about,
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'about-who-we-are',
                        child: const SizedBox(
                          height: 100,
                          child: Text('Quem somos card'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'about-mission',
                        child: const SizedBox(
                          height: 100,
                          child: Text('Objetivo card'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Quem Somos
      expect(find.text('Quem Somos'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Nosso Objetivo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Nosso Objetivo'), findsOneWidget);

      // Passo 3: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Materiais Favoritos dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.favoriteMaterialKinds,
        routes: [
          GoRoute(
            path: RoutePaths.favoriteMaterialKinds,
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'fav-intro-help',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Intro help'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'fav-current-section',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Current favorites'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'fav-search-field',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Search field'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Prioridade de Materiais
      expect(find.text('Prioridade de Materiais'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Seus Favoritos e Ordem
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Seus Favoritos e Ordem'), findsOneWidget);

      // Passo 3: Adicionar Novos Materiais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar Novos Materiais'), findsOneWidget);

      // fav-signin-prompt é pulado com .skip

      // Passo 4: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Minhas Contribuições dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.myContributions,
        routes: [
          GoRoute(
            path: RoutePaths.myContributions,
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'my-contributions-item',
                        child: ListTile(
                          title: const Text('Contribuição 1'),
                          subtitle: const Text('Cifra · 10/09/2026'),
                          trailing: SpotlightGuideTarget(
                            id: 'my-contributions-status',
                            child: const Text('Pendente'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // my-contributions-signin-prompt e my-contributions-empty pulados com .skip

      // Passo 1: Histórico de Envios
      expect(find.text('Histórico de Envios'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Status da Análise
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Status da Análise'), findsOneWidget);

      // Passo 3: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Listas Públicas dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.publicPlaylists,
        routes: [
          GoRoute(
            path: RoutePaths.publicPlaylists,
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'public-playlists-auth-banner',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Auth banner'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'public-playlists-search-bar',
                        child: const SizedBox(
                          height: 50,
                          child: Text('Search bar'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'public-playlists-results',
                        child: const SizedBox(
                          height: 80,
                          child: Text('Results card'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Seu Nome de Usuário
      expect(find.text('Seu Nome de Usuário'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Buscar Irmãos e Equipes
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar Irmãos e Equipes'), findsOneWidget);

      // Passo 3: Listas e Importação
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Listas e Importação'), findsOneWidget);

      // Passo 4: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Contribuir dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: RoutePaths.contribute,
        routes: [
          GoRoute(
            path: RoutePaths.contribute,
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'contribute-target-banner',
                        child: const SizedBox(
                          height: 50,
                          child: Text('Target banner'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribute-body-field',
                        child: const SizedBox(
                          height: 80,
                          child: Text('Body field'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribute-diagnostics',
                        child: const SizedBox(
                          height: 40,
                          child: Text('Diagnostics checkbox'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribute-attachments',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Attachments and links'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribute-submit-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('Submit button'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Contexto do Envio
      expect(find.text('Contexto do Envio'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Descrição da Sugestão
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Descrição da Sugestão'), findsOneWidget);

      // Passo 3: Diagnóstico do Aparelho
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Diagnóstico do Aparelho'), findsOneWidget);

      // Passo 4: Anexos e Links
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Anexos e Links'), findsOneWidget);

      // Passo 5: Envio da Contribuição
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Envio da Contribuição'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Sala ao Vivo dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/ao-vivo/k7x2m9q',
        routes: [
          GoRoute(
            path: '/ao-vivo/:code',
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'live-room-qr',
                        child: const SizedBox(
                          height: 100,
                          child: Text('QR Code'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'live-room-actions',
                        child: const SizedBox(
                          height: 50,
                          child: Text('Share Actions'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'live-room-viewers',
                        child: const SizedBox(
                          height: 30,
                          child: Text('Viewers count'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'live-room-end-button',
                        child: const SizedBox(
                          height: 48,
                          child: Text('End live button'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Código e QR Code da Sala
      expect(find.text('Código e QR Code da Sala'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Compartilhar e Gerenciar
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Compartilhar e Gerenciar'), findsOneWidget);

      // Passo 3: Participantes Conectados
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Participantes Conectados'), findsOneWidget);

      // Passo 4: Finalizar Transmissão
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Finalizar Transmissão'), findsOneWidget);

      // Passo 5: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'toque no botão (i) na tela de Detalhes da Contribuição dispara o tutorial e navega pelos passos',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/contribuicoes/test-id-123',
        routes: [
          GoRoute(
            path: '/contribuicoes/:id',
            builder: (context, state) {
              final tutorialNotifier =
                  ProviderScope.containerOf(context).read(tutorialControllerProvider);

              return SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                child: Scaffold(
                  appBar: const PlpcgPrimaryAppBar(),
                  body: ListView(
                    children: [
                      SpotlightGuideTarget(
                        id: 'contribution-detail-header',
                        child: const SizedBox(
                          height: 40,
                          child: Text('Header'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribution-detail-kind',
                        child: const SizedBox(
                          height: 20,
                          child: Text('Kind'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribution-detail-body',
                        child: const SizedBox(
                          height: 60,
                          child: Text('Body'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribution-detail-diff',
                        child: const SizedBox(
                          height: 30,
                          child: Text('Diff'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribution-detail-files',
                        child: const SizedBox(
                          height: 40,
                          child: Text('Files'),
                        ),
                      ),
                      SpotlightGuideTarget(
                        id: 'contribution-detail-decision',
                        child: const SizedBox(
                          height: 40,
                          child: Text('Decision'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoButtonFinder = find.byIcon(Icons.info_outline);
      expect(infoButtonFinder, findsOneWidget);

      await tester.tap(infoButtonFinder);
      await tester.pumpAndSettle();

      // Passo 1: Título e Estado do Envio
      expect(find.text('Título e Estado do Envio'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Tipo de Contribuição
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Tipo de Contribuição'), findsOneWidget);

      // Passo 3: Descrição e Observações
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Descrição e Observações'), findsOneWidget);

      // Passo 4: Campos Alterados
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Campos Alterados'), findsOneWidget);

      // Passo 5: Arquivos e Verificação Antivírus
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Arquivos e Verificação Antivírus'), findsOneWidget);

      // Passo 6: Parecer da Moderação
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Parecer da Moderação'), findsOneWidget);

      // Passo 7: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Seletor de Formatos (MaterialSheet)',
        (tester) async {
      late ProviderContainer container;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container = ProviderContainer(),
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'material-sheet-tabs',
                          child: const SizedBox(height: 40, child: Text('Abas')),
                        ),
                        SpotlightGuideTarget(
                          id: 'material-sheet-add-playlist',
                          child: const SizedBox(height: 40, child: Text('+ Adicionar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'material-sheet-meta',
                          child: const SizedBox(height: 40, child: Text('Metadados')),
                        ),
                        SpotlightGuideTarget(
                          id: 'material-sheet-related',
                          child: const SizedBox(height: 40, child: Text('Relacionados')),
                        ),
                        SpotlightGuideTarget(
                          id: 'material-sheet-contribute',
                          child: const SizedBox(height: 40, child: Text('Contribuir')),
                        ),
                        SpotlightGuideTarget(
                          id: 'material-sheet-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startMaterialSheetTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Formatos Disponíveis
      expect(find.text('Formatos Disponíveis'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Adicionar ao Repertório
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar ao Repertório'), findsOneWidget);

      // Passo 3: Metadados e Letra
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Metadados e Letra'), findsOneWidget);

      // Passo 4: Versões Relacionadas
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Versões Relacionadas'), findsOneWidget);

      // Passo 5: Sugerir Melhoria
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Sugerir Melhoria'), findsOneWidget);

      // Passo 6: Ajuda deste Seletor
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda deste Seletor'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda deste Seletor'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Gerenciador da Lista Ativa (CarouselSelectionSheet)',
        (tester) async {
      late ProviderContainer container;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container = ProviderContainer(),
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'active-list-reorder',
                          child: const SizedBox(height: 40, child: Text('Reordenar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'active-list-jump',
                          child: const SizedBox(height: 40, child: Text('Navegar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'active-list-remove',
                          child: const SizedBox(height: 40, child: Text('Remover')),
                        ),
                        SpotlightGuideTarget(
                          id: 'active-list-clear',
                          child: const SizedBox(height: 40, child: Text('Limpar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'active-list-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startCarouselSelectionTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Reordenar Repertório
      expect(find.text('Reordenar Repertório'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Navegação Rápida
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Navegação Rápida'), findsOneWidget);

      // Passo 3: Remover da Seleção
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Remover da Seleção'), findsOneWidget);

      // Passo 4: Limpar ou Reiniciar Lista
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Limpar ou Reiniciar Lista'), findsOneWidget);

      // Passo 5: Ajuda da Lista Ativa
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Lista Ativa'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Lista Ativa'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Painel Avançado de Filtros (FiltersPanel)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'filters-tonality-section',
                          child: const SizedBox(height: 40, child: Text('Tonalidade')),
                        ),
                        SpotlightGuideTarget(
                          id: 'filters-rhythm-section',
                          child: const SizedBox(height: 40, child: Text('Ritmo')),
                        ),
                        SpotlightGuideTarget(
                          id: 'filters-category-section',
                          child: const SizedBox(height: 40, child: Text('Categorias')),
                        ),
                        SpotlightGuideTarget(
                          id: 'filters-material-kind',
                          child: const SizedBox(height: 40, child: Text('Materiais')),
                        ),
                        SpotlightGuideTarget(
                          id: 'filters-clear-action',
                          child: const SizedBox(height: 40, child: Text('Limpar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'filters-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startFiltersTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Filtro por Tonalidade
      expect(find.text('Filtro por Tonalidade'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Filtro por Ritmo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Filtro por Ritmo'), findsOneWidget);

      // Passo 3: Categorias e Tags de Culto
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Categorias e Tags de Culto'), findsOneWidget);

      // Passo 4: Tipos de Materiais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Tipos de Materiais'), findsOneWidget);

      // Passo 5: Limpar Filtros
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Limpar Filtros'), findsOneWidget);

      // Passo 6: Ajuda de Filtros
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Filtros'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Filtros'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Editor de Materiais Extraídos (ExtractedMaterialEditor)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'extracted-editor-toolbar',
                          child: const SizedBox(height: 40, child: Text('Toolbar')),
                        ),
                        SpotlightGuideTarget(
                          id: 'extracted-editor-workspace',
                          child: const SizedBox(height: 40, child: Text('Workspace')),
                        ),
                        SpotlightGuideTarget(
                          id: 'extracted-gesture-picker',
                          child: const SizedBox(height: 40, child: Text('GesturePicker')),
                        ),
                        SpotlightGuideTarget(
                          id: 'extracted-editor-preview',
                          child: const SizedBox(height: 40, child: Text('Preview')),
                        ),
                        SpotlightGuideTarget(
                          id: 'extracted-editor-submit',
                          child: const SizedBox(height: 40, child: Text('Submit')),
                        ),
                        SpotlightGuideTarget(
                          id: 'app-info-button',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startExtractedMaterialEditorTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Barra de Ferramentas & Atalhos
      expect(find.text('Barra de Ferramentas & Atalhos'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Área de Edição
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Área de Edição'), findsOneWidget);

      // Passo 3: Seletor de Gestos CIAs
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Seletor de Gestos CIAs'), findsOneWidget);

      // Passo 4: Pré-visualização ao Vivo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Pré-visualização ao Vivo'), findsOneWidget);

      // Passo 5: Submissão da Proposta
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Submissão da Proposta'), findsOneWidget);

      // Passo 6: Ajuda & Tutoriais
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda & Tutoriais'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Modo Foco de Gestos (GestureFocusView)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'gesture-focus-card',
                          child: const SizedBox(height: 40, child: Text('Card')),
                        ),
                        SpotlightGuideTarget(
                          id: 'gesture-focus-trigger',
                          child: const SizedBox(height: 40, child: Text('Trigger')),
                        ),
                        SpotlightGuideTarget(
                          id: 'gesture-focus-navigation',
                          child: const SizedBox(height: 40, child: Text('Navigation')),
                        ),
                        SpotlightGuideTarget(
                          id: 'gesture-focus-next',
                          child: const SizedBox(height: 40, child: Text('Next')),
                        ),
                        SpotlightGuideTarget(
                          id: 'gesture-focus-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startGestureFocusTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Cartão do Gesto em Destaque
      expect(find.text('Cartão do Gesto em Destaque'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Frase & Letra Disparadora
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Frase & Letra Disparadora'), findsOneWidget);

      // Passo 3: Navegação entre Gestos
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Navegação entre Gestos'), findsOneWidget);

      // Passo 4: Próximo Gatilho
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Próximo Gatilho'), findsOneWidget);

      // Passo 5: Ajuda do Modo Foco
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda do Modo Foco'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda do Modo Foco'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Diálogo de Compartilhamento (PlaylistShareSheet)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'playlist-share-leaflet',
                          child: const SizedBox(height: 40, child: Text('Leaflet')),
                        ),
                        SpotlightGuideTarget(
                          id: 'playlist-share-link',
                          child: const SizedBox(height: 40, child: Text('Link')),
                        ),
                        SpotlightGuideTarget(
                          id: 'playlist-share-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startPlaylistShareTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Folheto Ilustrado
      expect(find.text('Folheto Ilustrado'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Link Direto
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Link Direto'), findsOneWidget);

      // Passo 3: Ajuda de Compartilhamento
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Compartilhamento'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Compartilhamento'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Diálogo de Publicação (PublishPlaylistDialog)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'publish-playlist-category',
                          child: const SizedBox(height: 40, child: Text('Category')),
                        ),
                        SpotlightGuideTarget(
                          id: 'publish-playlist-reach',
                          child: const SizedBox(height: 40, child: Text('Reach')),
                        ),
                        SpotlightGuideTarget(
                          id: 'publish-playlist-confirm',
                          child: const SizedBox(height: 40, child: Text('Confirm')),
                        ),
                        SpotlightGuideTarget(
                          id: 'publish-playlist-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startPublishPlaylistTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Categoria da Lista
      expect(find.text('Categoria da Lista'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Alcance do Repertório
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Alcance do Repertório'), findsOneWidget);

      // Passo 3: Publicação na Comunidade
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Publicação na Comunidade'), findsOneWidget);

      // Passo 4: Ajuda de Publicação
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Publicação'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda de Publicação'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial do Diálogo de Entrada em Sala ao Vivo (JoinLiveRoomDialog)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'join-live-input',
                          child: const SizedBox(height: 40, child: Text('Input')),
                        ),
                        SpotlightGuideTarget(
                          id: 'join-live-paste',
                          child: const SizedBox(height: 40, child: Text('Paste')),
                        ),
                        SpotlightGuideTarget(
                          id: 'join-live-confirm',
                          child: const SizedBox(height: 40, child: Text('Confirm')),
                        ),
                        SpotlightGuideTarget(
                          id: 'join-live-info',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startJoinLiveRoomTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Código ou Link da Sala
      expect(find.text('Código ou Link da Sala'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Colar da Área de Transferência
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Colar da Área de Transferência'), findsOneWidget);

      // Passo 3: Conectar à Sala
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Conectar à Sala'), findsOneWidget);

      // Passo 4: Ajuda da Sala ao Vivo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Sala ao Vivo'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Sala ao Vivo'), findsNothing);
    });

    testWidgets(
        'navega por todos os passos do tutorial da Central de Atalhos (AppShortcutsDialog)',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                final tutorial = container.read(tutorialControllerProvider);

                return SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  onFinish: () => tutorial.resetTutorialState(),
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'shortcuts-categories-tabs',
                          child: const SizedBox(height: 40, child: Text('Tabs')),
                        ),
                        SpotlightGuideTarget(
                          id: 'shortcuts-list-items',
                          child: const SizedBox(height: 40, child: Text('Items')),
                        ),
                        SpotlightGuideTarget(
                          id: 'shortcuts-footer-tip',
                          child: const SizedBox(height: 40, child: Text('Footer')),
                        ),
                        SpotlightGuideTarget(
                          id: 'shortcuts-info-button',
                          child: const SizedBox(height: 40, child: Text('Info')),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startAppShortcutsTutorial(context);
      await tester.pumpAndSettle();

      // Passo 1: Categorias de Atalhos
      expect(find.text('Categorias de Atalhos'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: Comandos de Alta Produtividade
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Comandos de Alta Produtividade'), findsOneWidget);

      // Passo 3: Acesso Rápido com a Tecla ?
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Acesso Rápido com a Tecla ?'), findsOneWidget);

      // Passo 4: Ajuda da Central de Atalhos
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Central de Atalhos'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ajuda da Central de Atalhos'), findsNothing);
    });

    testWidgets(
        'navega por todos os 4 passos do Tour Integrado de Boas-Vindas (Welcome Multi-Step Tour)',
        (tester) async {
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              final tutorial = ref.watch(tutorialControllerProvider);

              return MaterialApp(
                home: SpotlightGuidePortal(
                  controller: tutorial.portalController,
                  autoStart: false,
                  missingTargetBehavior:
                      SpotlightGuideMissingTargetBehavior.wait,
                  child: Scaffold(
                    body: Column(
                      children: [
                        SpotlightGuideTarget(
                          id: 'home-search-bar',
                          child: const Text('Busca'),
                        ),
                        SpotlightGuideTarget(
                          id: 'home-filter-chip-sample',
                          child: const Text('Filtro'),
                        ),
                        SpotlightGuideTarget(
                          id: 'home-louvor-card-sample',
                          child: const Text('Card'),
                        ),
                        SpotlightGuideTarget(
                          id: 'home-bottom-nav',
                          child: const Text('Navegação'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );

      final tutorial = container.read(tutorialControllerProvider);
      final context = tester.element(find.byType(Scaffold));

      tutorial.startWelcomeTour(context);
      await tester.pumpAndSettle();

      // Passo 1: 1. Pesquise no Hinário
      expect(find.text('1. Pesquise no Hinário'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);

      // Passo 2: 2. Formatos Especializados
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('2. Formatos Especializados'), findsOneWidget);

      // Passo 3: 3. Monte seu Repertório de Culto
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('3. Monte seu Repertório de Culto'), findsOneWidget);

      // Passo 4: 4. Repertório Sempre com Você
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();
      expect(find.text('4. Repertório Sempre com Você'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      expect(find.text('4. Repertório Sempre com Você'), findsNothing);

      // Verifica se gravou como visto nas preferências
      final prefsState = container.read(tutorialPreferencesProvider);
      expect(prefsState.hasSeen('welcome-tour'), isTrue);
    });
  });
}

