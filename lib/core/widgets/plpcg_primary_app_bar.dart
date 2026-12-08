import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../l10n/app_localizations.dart';
import '../routing/route_paths.dart';
import '../routing/shell_navigation.dart';
import '../theme/color_extensions.dart';
import '../tutorial/presentation/providers/tutorial_provider.dart';
import 'plpcg_app_bar_title.dart';

/// Barra superior PLPCG — título central e divisor dourado.
///
/// Usada como `appBar` do [ShellScaffold] — compartilhada por todas as rotas,
/// inclusive `/leitor`.
/// Ação de tutorial `(i)` à direita dispara o guia de uso da tela atual.
/// Toque no título → [RoutePaths.home] via `go` (limpa a pilha de `push`).
/// Em `/leitor`, `/audio`, `/cifra`, `/gestos`, `/letra`, `/listas/publicas`,
/// `/biblioteca`, `/offline`, `/sobre` e `/materiais-favoritos`, exibe voltar
/// (pop → raiz da aba dona) para padronizar.
class PlpcgPrimaryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const PlpcgPrimaryAppBar({
    this.showMenuButton = false,
    this.onMenuPressed,
    this.showInfoButton = true,
    super.key,
  });

  final bool showMenuButton;
  final VoidCallback? onMenuPressed;
  final bool showInfoButton;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.maybeOf(context);
    final path = router == null ? null : GoRouterState.of(context).uri.path;
    // Rotas empilhadas sobre uma aba: seta volta com `pop`; sem pilha (deep
    // link direto), cai na raiz da aba dona.
    final backFallback = switch (path) {
      RoutePaths.reader ||
      RoutePaths.audio ||
      RoutePaths.chords ||
      RoutePaths.gestos ||
      RoutePaths.partitura ||
      RoutePaths.lyrics => RoutePaths.home,
      String p when p.startsWith('/louvor/') => RoutePaths.home,
      RoutePaths.publicPlaylists => RoutePaths.playlists,
      String p when p.startsWith('/ao-vivo/') => RoutePaths.playlists,
      RoutePaths.library ||
      RoutePaths.offline ||
      RoutePaths.about ||
      RoutePaths.contribute ||
      RoutePaths.myContributions ||
      RoutePaths.favoriteMaterialKinds => RoutePaths.profile,
      String p when p.startsWith('/contribuicoes/') =>
        RoutePaths.myContributions,
      _ => null,
    };

    // O sheet preservado sob o leitor não é uma página anterior da Home.
    final canPop = router != null
        ? path != RoutePaths.home && router.canPop()
        : Navigator.of(context).canPop();

    final hasBack = backFallback != null || canPop;

    Widget? leading;
    if (hasBack) {
      leading = IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: l10n?.backTooltip ?? 'Voltar',
        onPressed: () {
          if (canPop) {
            if (router != null) {
              router.pop();
            } else {
              Navigator.of(context).pop();
            }
          } else if (backFallback != null) {
            goToShellDestination(context, backFallback);
          }
        },
      );
    } else if (showMenuButton && onMenuPressed != null) {
      leading = SpotlightGuideTarget(
        id: 'home-bottom-nav',
        child: IconButton(
          icon: const Icon(Icons.menu),
          tooltip: l10n?.sidebarOpenMenu ?? 'Abrir menu',
          onPressed: onMenuPressed,
        ),
      );
    }

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.sidebarSurface,
      leading: leading,
      // ponytail: go (não push) — descarta /leitor, /audio e sub-rotas do shell
      title: Tooltip(
        message: l10n?.homeTooltip ?? 'Início',
        child: InkWell(
          onTap: () {
            if (GoRouter.maybeOf(context) != null) {
              goToShellDestination(context, RoutePaths.home);
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: const PlpcgAppBarTitle(),
        ),
      ),
      actions: [
        if (showInfoButton)
          SpotlightGuideTarget(
            id: 'app-info-button',
            child: IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: l10n?.tutorialHowToUseScreen ?? 'Como usar esta tela',
              onPressed: () {
                try {
                  final container =
                      ProviderScope.containerOf(context, listen: false);
                  container
                      .read(tutorialControllerProvider)
                      .startTutorialForRoute(context, path);
                } catch (_) {
                  // Em testes unitários sem ProviderScope, no-op seguro.
                }
              },
            ),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: 1,
          color: AppColors.gold.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
