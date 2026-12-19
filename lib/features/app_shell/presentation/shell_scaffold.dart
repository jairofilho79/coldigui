import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/providers/feature_flags_provider.dart';
import '../../../core/routing/route_paths.dart';
import '../../../core/routing/shell_navigation.dart';
import '../../../core/theme/color_extensions.dart';
import '../../../core/tutorial/presentation/providers/tutorial_provider.dart';
import '../../../core/widgets/degraded_storage_banner.dart';
import '../../../core/widgets/plpcg_primary_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../audio_player/domain/entities/audio_track.dart';
import '../../audio_player/presentation/providers/audio_player_session_provider.dart';
import '../../audio_player/presentation/widgets/mini_player_bar.dart';
import '../../auth/presentation/providers/auth_state_provider.dart';
import '../../carousel/presentation/widgets/carousel_chips.dart';
import '../../catalog/presentation/providers/legacy_material_ids_normalizer_provider.dart';
import '../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../contributions/presentation/utils/open_contribute.dart';
import '../../contributions/presentation/utils/screen_capture_service.dart';
import '../../live/presentation/widgets/live_lifecycle_listener.dart';
import '../../live/presentation/widgets/live_session_banner.dart';
import '../../material_kind_prefs/presentation/providers/material_kind_prefs_sync_provider.dart';
import '../../offline/presentation/widgets/offline_lifecycle_listener.dart';
import '../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import '../../pdf_reader/presentation/providers/reader_route_params_provider.dart';
import '../../playlists/presentation/providers/playlist_sync_provider.dart';
import 'utils/browser_title.dart';
import 'widgets/app_shortcuts.dart';
import 'widgets/plpcg_sidebar.dart';
import 'widgets/stage_wakelock.dart';

/// UC-14 — Shell unificado com menu lateral retrátil (Drawer no mobile,
/// sidebar compacta expansível em overlay no tablet médio e sidebar retrátil
/// inline no tablet grande/desktop).
///
/// Header compartilhado: [CarouselChips] no topo (creme) e [MiniPlayerBar] na
/// base (escuro). Em rotas imersivas (`/leitor`, `/cifra`, `/gestos`,
/// `/partitura`, `/letra`), a navegação lateral fica oculta; em fullscreen
/// ([readerFullscreenProvider]), **todas** as barras são ocultadas.
class ShellScaffold extends ConsumerStatefulWidget {
  const ShellScaffold({required this.navigationShell, super.key});

  /// Pilha indexada das branches do shell — preserva estado ao trocar aba.
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends ConsumerState<ShellScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _desktopSidebarExpanded = true;
  bool _tabletOverlayExpanded = false;
  bool _fullscreenResetScheduled = false;

  bool _isImmersiveMediaRoute(String path) {
    return path == RoutePaths.reader ||
        path == RoutePaths.audio ||
        path == RoutePaths.chords ||
        path == RoutePaths.gestos ||
        path == RoutePaths.partitura ||
        path == RoutePaths.lyrics;
  }

  bool _isRootRoute(String path) {
    return path == RoutePaths.home ||
        path == RoutePaths.playlists ||
        path == RoutePaths.events ||
        path == RoutePaths.profile;
  }

  String _tabLabel(String path, AppLocalizations l10n) {
    return switch (path) {
      RoutePaths.events => l10n.tabEvents,
      RoutePaths.home => l10n.tabSearch,
      RoutePaths.profile => l10n.tabProfile,
      RoutePaths.about => l10n.tabAbout,
      RoutePaths.offline => l10n.offlineTitle,
      RoutePaths.favoriteMaterialKinds => l10n.favoriteMaterialKindsTitle,
      RoutePaths.playlists => l10n.tabPlaylists,
      RoutePaths.publicPlaylists => l10n.tabPublicPlaylists,
      RoutePaths.audio => l10n.audioMaterialSection,
      String p when p.startsWith('/louvor/') => l10n.tabPraise,
      _ => 'PLPCG',
    };
  }

  Map<String, String> _readerParams(
    BuildContext context,
    bool isReaderRoute,
  ) {
    if (!isReaderRoute) return const {};
    final fromRouter = GoRouterState.of(context).uri.queryParameters;
    if (fromRouter.isNotEmpty) return fromRouter;
    return ref.watch(readerRouteParamsProvider);
  }

  String? _trackTitleLabel(AudioTrack? track) {
    if (track == null) return null;
    return track.numero.isNotEmpty
        ? '${track.numero} — ${track.nome}'
        : track.nome;
  }

  void _navigateFromSidebar(String route, {required bool closeOverlays}) {
    if (closeOverlays) {
      if (_scaffoldKey.currentState?.isDrawerOpen == true) {
        Navigator.of(context).pop();
      }
      if (_tabletOverlayExpanded) {
        setState(() => _tabletOverlayExpanded = false);
      }
    }
    goToShellDestination(context, route);
  }

  void _openContributeFromSidebar({required bool closeOverlays}) {
    if (closeOverlays) {
      if (_scaffoldKey.currentState?.isDrawerOpen == true) {
        Navigator.of(context).pop();
      }
      if (_tabletOverlayExpanded) {
        setState(() => _tabletOverlayExpanded = false);
      }
    }
    openContribute(context);
  }

  void _startTutorialFromSidebar(
    String path, {
    required bool closeOverlays,
  }) {
    if (closeOverlays) {
      if (_scaffoldKey.currentState?.isDrawerOpen == true) {
        Navigator.of(context).pop();
      }
      if (_tabletOverlayExpanded) {
        setState(() => _tabletOverlayExpanded = false);
      }
    }
    ref.read(tutorialControllerProvider).startTutorialForRoute(context, path);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playlistSyncProvider, (_, _) {});
    ref.listen(materialKindPrefsSyncProvider, (_, _) {});
    ref.listen(coldigomCatalogHydrationProvider, (_, _) {});
    ref.listen(coldigomCatalogSyncProvider, (_, _) {});
    ref.listen(legacyMaterialIdsNormalizerProvider, (_, _) {});

    final path = GoRouterState.of(context).uri.path;
    final isImmersive = _isImmersiveMediaRoute(path);
    final isFullscreen = ref.watch(readerFullscreenProvider);

    if (!isImmersive && isFullscreen && !_fullscreenResetScheduled) {
      _fullscreenResetScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fullscreenResetScheduled = false;
        if (mounted) {
          ref.read(readerFullscreenProvider.notifier).exit();
        }
      });
    }

    final hideChrome = isImmersive && isFullscreen;
    final currentTrack = ref.watch(
      audioPlayerSessionProvider.select((s) => s.currentTrack),
    );

    final isReaderRoute =
        path == RoutePaths.reader || path == RoutePaths.chords;
    final l10n = AppLocalizations.of(context)!;
    final title = browserTitle(
      l10n: l10n,
      readerParams: _readerParams(context, isReaderRoute),
      trackTitle: path == RoutePaths.audio
          ? _trackTitleLabel(currentTrack)
          : null,
      tabLabel: _tabLabel(path, l10n),
    );

    final showMiniPlayer = !hideChrome && currentTrack != null;
    final width = MediaQuery.sizeOf(context).width;
    final navMode = shellNavigationModeFor(width);
    final isRootRoute = _isRootRoute(path);
    final showSidebar = !isImmersive && navMode != ShellNavigationMode.drawer;
    final showAppBar =
        !hideChrome &&
        (navMode == ShellNavigationMode.drawer || !isRootRoute || isImmersive);

    final user = ref.watch(authStateProvider.select((s) => s.asData?.value));
    final showEvents = ref.watch(featureFlagsProvider.select((f) => f.events));
    final tutorialNotifier = ref.watch(tutorialControllerProvider);

    final bodyColumn = Column(
      children: [
        const DegradedStorageBanner(),
        const LiveSessionBanner(),
        const CarouselChips(),
        Expanded(child: widget.navigationShell),
        if (showMiniPlayer) const MiniPlayerBar(),
      ],
    );

    Widget buildSidebarWidget({
      required bool expanded,
      required bool isDrawer,
      required bool attachTargets,
      VoidCallback? onToggle,
    }) {
      return PlpcgSidebar(
        expanded: expanded,
        isDrawer: isDrawer,
        currentPath: path,
        showEvents: showEvents,
        user: user,
        onToggleExpanded: onToggle,
        onCloseDrawer: isDrawer ? () => Navigator.of(context).pop() : null,
        onSelectRoute: (route) =>
            _navigateFromSidebar(route, closeOverlays: true),
        onOpenContribute: () => _openContributeFromSidebar(closeOverlays: true),
        onStartTutorial: () =>
            _startTutorialFromSidebar(path, closeOverlays: true),
        attachInfoTutorialTarget: attachTargets && !showAppBar,
        attachNavTutorialTarget: attachTargets,
      );
    }

    Widget shellBody;
    if (hideChrome) {
      shellBody = widget.navigationShell;
    } else if (!showSidebar) {
      shellBody = SafeArea(
        top: !showAppBar,
        bottom: false,
        child: bodyColumn,
      );
    } else if (navMode == ShellNavigationMode.compactSidebar) {
      shellBody = Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: kSidebarCompactWidth +
                    MediaQuery.viewPaddingOf(context).left,
                child: buildSidebarWidget(
                  expanded: false,
                  isDrawer: false,
                  attachTargets: !_tabletOverlayExpanded,
                  onToggle: () => setState(() => _tabletOverlayExpanded = true),
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: !showAppBar,
                  bottom: false,
                  left: false,
                  child: bodyColumn,
                ),
              ),
            ],
          ),
          if (_tabletOverlayExpanded) ...[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _tabletOverlayExpanded = false),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.5),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: kSidebarExpandedWidth +
                  MediaQuery.viewPaddingOf(context).left,
              child: Material(
                elevation: 16,
                color: AppColors.sidebarSurface,
                child: buildSidebarWidget(
                  expanded: true,
                  isDrawer: false,
                  attachTargets: true,
                  onToggle: () =>
                      setState(() => _tabletOverlayExpanded = false),
                ),
              ),
            ),
          ],
        ],
      );
    } else {
      final sidebarWidth =
          (_desktopSidebarExpanded
              ? kSidebarExpandedWidth
              : kSidebarCompactWidth) +
          MediaQuery.viewPaddingOf(context).left;
      shellBody = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: sidebarWidth,
            child: ClipRect(
              child: RepaintBoundary(
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  minWidth: sidebarWidth,
                  maxWidth: sidebarWidth,
                  child: buildSidebarWidget(
                    expanded: _desktopSidebarExpanded,
                    isDrawer: false,
                    attachTargets: true,
                    onToggle: () => setState(
                      () => _desktopSidebarExpanded = !_desktopSidebarExpanded,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: !showAppBar,
              bottom: false,
              left: false,
              child: bodyColumn,
            ),
          ),
        ],
      );
    }

    return LiveLifecycleListener(
      child: OfflineLifecycleListener(
        child: StageWakelockListener(
          path: path,
          child: AppShortcuts(
            path: path,
            child: Title(
              color: Theme.of(context).colorScheme.primary,
              title: title,
              child: SpotlightGuidePortal(
                controller: tutorialNotifier.portalController,
                autoStart: false,
                missingTargetBehavior: SpotlightGuideMissingTargetBehavior.wait,
                barrier: const SpotlightGuideBarrierStyle(
                  color: Color(0x99000000),
                  blurSigma: 0,
                ),
                barrierDismissBehavior: SpotlightGuideDismissBehavior.anytime,
                onBarrierTap: (c) => tutorialNotifier.hide(),
                onFinish: () => tutorialNotifier.resetTutorialState(),
                child: RepaintBoundary(
                  key: appScreenCaptureKey,
                  child: Scaffold(
                    key: _scaffoldKey,
                  appBar: showAppBar
                      ? PlpcgPrimaryAppBar(
                          showMenuButton:
                              !isImmersive &&
                              navMode == ShellNavigationMode.drawer,
                          onMenuPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                        )
                      : null,
                  drawer: !isImmersive && navMode == ShellNavigationMode.drawer
                      ? Drawer(
                          width: kSidebarDrawerWidth,
                          backgroundColor: AppColors.sidebarSurface,
                          child: SafeArea(
                            child: buildSidebarWidget(
                              expanded: true,
                              isDrawer: true,
                              attachTargets: false,
                            ),
                          ),
                        )
                      : null,
                  drawerEdgeDragWidth:
                      !isImmersive && navMode == ShellNavigationMode.drawer
                          ? 32 + MediaQuery.paddingOf(context).left
                          : null,
                  body: shellBody,
                ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
