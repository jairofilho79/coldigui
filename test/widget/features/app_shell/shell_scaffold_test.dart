import '../../../helpers/legacy_ids_normalizer_test_helpers.dart';
import '../../../support/fakes/fake_active_editor.dart';

import 'dart:io';

import 'package:coldigui/core/database/collections/playlist.dart';
import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/widgets/plpcg_primary_app_bar.dart';
import 'package:coldigui/features/app_shell/presentation/shell_scaffold.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/plpcg_sidebar.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/stage_wakelock.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/mini_player_bar.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import 'package:coldigui/features/playlists/domain/entities/playlist_entry.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/playlists/presentation/providers/playlist_sync_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sessão de mentira: só o que o shell precisa (`currentTrack`, fila).
class _FakeAudioSession extends AudioPlayerSessionNotifier {
  _FakeAudioSession(this._state);

  final AudioPlayerSessionState _state;

  @override
  AudioPlayerSessionState build() => _state;
}

/// Sem sync real: nem auth, nem conectividade.
class _FixedPlaylistSync extends PlaylistSyncNotifier {
  @override
  PlaylistSyncState build() => const PlaylistSyncState();
}

/// Deslogado, sem tocar no SDK do Google.
class _FixedAuthNotifier extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => null;
}

/// Fullscreen sempre ligado — não chama `SystemChrome`.
class _FixedFullscreenNotifier extends ReaderFullscreenNotifier {
  @override
  bool build() => true;
}

/// Registra em vez de falar com o plugin de wakelock.
class _NoopWakelock implements StageWakelockController {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

void main() {
  const track = AudioTrack(
    audioId: 'aud-1',
    r2Key: 'assets/praises/p1/a.mp3',
    nome: 'Louvor',
    numero: '12',
    groupId: 'p1',
    categoria: 'Áudio',
    classificacao: 'Coro',
  );
  const pdfEntry = PlaylistEntry(id: 'pdf-1', kind: MaterialKind.pdf);
  const audioEntry = PlaylistEntry(id: 'aud-1', kind: MaterialKind.audio);

  late Isar isar;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('shell_scaffold_test_');
    isar = Isar.open(schemas: [PlaylistSchema], directory: dir.path);
  });

  tearDownAll(() {
    isar.close();
  });

  // Branches principais (FF_EVENTS=false): playlists, home, profile.
  GoRouter buildRouter({String initialLocation = RoutePaths.home}) {
    return GoRouter(
      initialLocation: initialLocation,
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
                  builder: (_, _) => const Scaffold(body: Text('Home')),
                  routes: [
                    GoRoute(
                      path: 'leitor',
                      builder: (_, _) => const Scaffold(body: Text('Leitor')),
                    ),
                  ],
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
  }

  Future<void> pumpShell(
    WidgetTester tester, {
    required List<Override> overrides,
    String initialLocation = RoutePaths.home,
  }) async {
    final router = buildRouter(initialLocation: initialLocation);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noOpLegacyMaterialIdsNormalizerOverride(),
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          isarInitializerProvider.overrideWith((ref) async => isar),
          playlistSyncProvider.overrideWith(_FixedPlaylistSync.new),
          authStateProvider.overrideWith(_FixedAuthNotifier.new),
          stageWakelockProvider.overrideWithValue(_NoopWakelock()),
          ...overrides,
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
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('com faixa e face PDF, o mini-player aparece no shell', (
    tester,
  ) async {
    await pumpShell(
      tester,
      overrides: [
        activePlaylistEditorProvider.overrideWith(
          () => FakeActiveEditor([pdfEntry]),
        ),
        audioPlayerSessionProvider.overrideWith(
          () =>
              _FakeAudioSession(const AudioPlayerSessionState(queue: [track])),
        ),
      ],
    );

    expect(find.byType(MiniPlayerBar), findsOneWidget);
    // Mini-player ancorado abaixo do conteúdo principal (na base do Column).
    final shellRect = tester.getRect(find.byType(StatefulNavigationShell));
    final barRect = tester.getRect(find.byType(MiniPlayerBar));
    expect(barRect.top, greaterThanOrEqualTo(shellRect.bottom));
  });

  testWidgets(
    'com faixa corrente e PDFs na lista, o mini-player aparece (não há mais face de áudio)',
    (tester) async {
      await pumpShell(
        tester,
        overrides: [
          activePlaylistEditorProvider.overrideWith(
            () => FakeActiveEditor([pdfEntry, audioEntry]),
          ),
          audioPlayerSessionProvider.overrideWith(
            () => _FakeAudioSession(
              const AudioPlayerSessionState(queue: [track]),
            ),
          ),
        ],
      );

      expect(find.byType(MiniPlayerBar), findsOneWidget);
    },
  );

  testWidgets(
    'com lista só de áudio e faixa corrente, o mini-player aparece (antes a '
    'face de áudio cobria)',
    (tester) async {
      await pumpShell(
        tester,
        overrides: [
          activePlaylistEditorProvider.overrideWith(
            () => FakeActiveEditor([audioEntry]),
          ),
          audioPlayerSessionProvider.overrideWith(
            () => _FakeAudioSession(
              const AudioPlayerSessionState(queue: [track]),
            ),
          ),
        ],
      );

      expect(find.byType(MiniPlayerBar), findsOneWidget);
    },
  );

  testWidgets(
    'em fullscreen, nenhuma barra aparece (nem mini-player nem carousel)',
    (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 90, bottom: 60);
      addTearDown(tester.view.reset);

      await pumpShell(
        tester,
        initialLocation: '${RoutePaths.home}leitor',
        overrides: [
          readerFullscreenProvider.overrideWith(_FixedFullscreenNotifier.new),
          activePlaylistEditorProvider.overrideWith(
            () => FakeActiveEditor([pdfEntry]),
          ),
          audioPlayerSessionProvider.overrideWith(
            () => _FakeAudioSession(
              const AudioPlayerSessionState(queue: [track]),
            ),
          ),
        ],
      );

      expect(find.byType(MiniPlayerBar), findsNothing);
      expect(find.byType(PlpcgSidebar), findsNothing);
      expect(find.byType(PlpcgPrimaryAppBar), findsNothing);

      final shellFinder = find.byType(StatefulNavigationShell);
      expect(tester.getTopLeft(shellFinder).dy, 0);
    },
  );

  group('Navegação responsiva unificada (Drawer / Compacta / Expandida)', () {
    testWidgets(
      'em desktop (1280 px), mostra PlpcgSidebar expandida e absorve AppBar na raiz',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpShell(tester, overrides: []);

        final sidebar = tester.widget<PlpcgSidebar>(find.byType(PlpcgSidebar));
        expect(sidebar.expanded, isTrue);
        expect(sidebar.isDrawer, isFalse);
        expect(find.byType(PlpcgPrimaryAppBar), findsNothing);
        expect(tester.getSize(find.byType(PlpcgSidebar)).width, kSidebarExpandedWidth);
      },
    );

    testWidgets(
      'em iPad 11" retrato (834 px), mostra PlpcgSidebar compacta (68 px) que abre em overlay',
      (tester) async {
        tester.view.physicalSize = const Size(834, 1194);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpShell(tester, overrides: []);

        final sidebar = tester.widget<PlpcgSidebar>(find.byType(PlpcgSidebar));
        expect(sidebar.expanded, isFalse);
        expect(find.byType(PlpcgPrimaryAppBar), findsNothing);
        expect(tester.getSize(find.byType(PlpcgSidebar)).width, kSidebarCompactWidth);

        // Botão de expandir abre a versão expandida em overlay.
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        final sidebars = tester.widgetList<PlpcgSidebar>(find.byType(PlpcgSidebar)).toList();
        expect(sidebars.any((s) => s.expanded), isTrue);
      },
    );

    testWidgets(
      'em mobile (390 px), esconde sidebar fixa e abre Drawer pelo botão hambúrguer',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpShell(tester, overrides: []);

        expect(find.byType(PlpcgSidebar), findsNothing);
        expect(find.byType(PlpcgPrimaryAppBar), findsOneWidget);
        expect(find.byIcon(Icons.menu), findsOneWidget);

        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();

        final drawerSidebar = tester.widget<PlpcgSidebar>(find.byType(PlpcgSidebar));
        expect(drawerSidebar.isDrawer, isTrue);
        expect(drawerSidebar.expanded, isTrue);
      },
    );

    testWidgets(
      'selecionar item na sidebar navega para a rota correspondente',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpShell(tester, overrides: []);
        expect(find.text('Home'), findsOneWidget);

        await tester.tap(find.text('Listas'));
        await tester.pumpAndSettle();
        expect(find.text('Listas'), findsWidgets);

        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();
        expect(find.text('Perfil'), findsWidgets);
      },
    );
  });
}
