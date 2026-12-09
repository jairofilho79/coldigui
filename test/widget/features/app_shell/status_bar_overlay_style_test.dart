import 'dart:io';

import 'package:coldigui/app.dart';
import 'package:coldigui/core/database/collections/playlist.dart';
import 'package:coldigui/core/database/isar_provider.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/core/theme/app_theme.dart';
import 'package:coldigui/core/widgets/plpcg_primary_app_bar.dart';
import 'package:coldigui/features/app_shell/presentation/shell_scaffold.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/stage_wakelock.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/playlists/presentation/providers/playlist_sync_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/legacy_ids_normalizer_test_helpers.dart';
import '../../../support/fakes/fake_active_editor.dart';

class _EmptyAudioSession extends AudioPlayerSessionNotifier {
  @override
  AudioPlayerSessionState build() => const AudioPlayerSessionState();
}

class _FixedPlaylistSync extends PlaylistSyncNotifier {
  @override
  PlaylistSyncState build() => const PlaylistSyncState();
}

class _FixedAuthNotifier extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => null;
}

class _NoopWakelock implements StageWakelockController {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}

void main() {
  late Isar isar;
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('status_bar_style_test_');
    isar = Isar.open(schemas: [PlaylistSchema], directory: tempDir.path);
  });

  tearDownAll(() {
    isar.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Finder lightOverlayRegionFinder() => find.byWidgetPredicate(
    (widget) =>
        widget is AnnotatedRegion<SystemUiOverlayStyle> &&
        widget.value == AppTheme.systemUiOverlayStyle,
  );

  GoRouter buildTestRouter() {
    return GoRouter(
      initialLocation: RoutePaths.home,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              ShellScaffold(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.home,
                  builder: (_, _) => const Scaffold(body: Text('Home')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Future<void> pumpShellWithRootOverlay(
    WidgetTester tester, {
    required Size size,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final prefs = await SharedPreferences.getInstance();
    final router = buildTestRouter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noOpLegacyMaterialIdsNormalizerOverride(),
          sharedPreferencesProvider.overrideWithValue(prefs),
          isarInitializerProvider.overrideWith((ref) async => isar),
          playlistSyncProvider.overrideWith(_FixedPlaylistSync.new),
          authStateProvider.overrideWith(_FixedAuthNotifier.new),
          stageWakelockProvider.overrideWithValue(_NoopWakelock()),
          activePlaylistEditorProvider.overrideWith(() => FakeActiveEditor([])),
          audioPlayerSessionProvider.overrideWith(_EmptyAudioSession.new),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemUiOverlayStyle,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('AppTheme configura ícones brancos na status bar para iOS e Android', () {
    expect(AppTheme.systemUiOverlayStyle.statusBarBrightness, Brightness.dark);
    expect(
      AppTheme.systemUiOverlayStyle.statusBarIconBrightness,
      Brightness.light,
    );
    expect(
      AppTheme.light.appBarTheme.systemOverlayStyle,
      AppTheme.systemUiOverlayStyle,
    );
  });

  testWidgets('ColdiguiApp aplica AnnotatedRegion com estilo claro na raiz', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isarInitializerProvider.overrideWith((ref) async => isar),
        ],
        child: const ColdiguiApp(),
      ),
    );
    await tester.pump();

    expect(lightOverlayRegionFinder(), findsAtLeastNWidgets(1));
  });

  testWidgets('mantém status bar clara no mobile com AppBar (390x844)', (
    tester,
  ) async {
    await pumpShellWithRootOverlay(tester, size: const Size(390, 844));

    expect(find.byType(PlpcgPrimaryAppBar), findsOneWidget);
    expect(lightOverlayRegionFinder(), findsAtLeastNWidgets(1));
  });

  testWidgets('mantém status bar clara no iPad sem AppBar (1024x768)', (
    tester,
  ) async {
    await pumpShellWithRootOverlay(tester, size: const Size(1024, 768));

    expect(find.byType(PlpcgPrimaryAppBar), findsNothing);
    expect(lightOverlayRegionFinder(), findsOneWidget);
  });
}
