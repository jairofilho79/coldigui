import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/domain/entities/auth_user.dart';

/// Largura da sidebar em modo compacto (somente ícones com tooltip).
const double kSidebarCompactWidth = 68;

/// Largura da sidebar em modo expandido (ícones + rótulos).
const double kSidebarExpandedWidth = 248;

/// Largura do Drawer no smartphone (`< 700 px`).
const double kSidebarDrawerWidth = 272;

/// Menu lateral unificado do PLPCG.
///
/// Compartilhado entre:
/// - `Drawer` no mobile (`< 700 px`),
/// - Sidebar compacta (`68 px`) expansível em overlay em tablets médios (`700–1023 px`),
/// - Sidebar retrátil (`248 px` / `68 px`) em tablets grandes e desktop (`>= 1024 px`).
class PlpcgSidebar extends StatelessWidget {
  const PlpcgSidebar({
    required this.expanded,
    required this.currentPath,
    required this.showEvents,
    required this.user,
    required this.onSelectRoute,
    required this.onOpenContribute,
    required this.onOpenShortcuts,
    required this.onStartTutorial,
    this.isDrawer = false,
    this.onToggleExpanded,
    this.onCloseDrawer,
    this.attachInfoTutorialTarget = false,
    this.attachNavTutorialTarget = false,
    super.key,
  });

  final bool expanded;
  final bool isDrawer;
  final String currentPath;
  final bool showEvents;
  final AuthUser? user;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback onOpenContribute;
  final VoidCallback onOpenShortcuts;
  final VoidCallback onStartTutorial;
  final VoidCallback? onToggleExpanded;
  final VoidCallback? onCloseDrawer;

  /// `true` quando a AppBar global foi absorvida (`>= 700 px` nas rotas raiz),
  /// movendo o alvo `app-info-button` para o botão de Ajuda no rodapé.
  final bool attachInfoTutorialTarget;

  /// `true` para anexar o alvo `home-bottom-nav` no bloco principal da sidebar.
  final bool attachNavTutorialTarget;

  bool _isSelected(String route) {
    if (route == RoutePaths.home) return currentPath == RoutePaths.home;
    if (route == RoutePaths.playlists) {
      return currentPath == RoutePaths.playlists ||
          currentPath.startsWith('/listas/');
    }
    if (route == RoutePaths.myContributions) {
      return currentPath == RoutePaths.myContributions ||
          currentPath.startsWith('/contribuicoes/');
    }
    return currentPath == route;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final hairline = AppColors.gold.withValues(alpha: 0.26);

    final mainItems = [
      (
        icon: Icons.search,
        label: l10n.tabSearch,
        route: RoutePaths.home,
      ),
      (
        icon: Icons.playlist_play,
        label: l10n.tabPlaylists,
        route: RoutePaths.playlists,
      ),
      if (showEvents)
        (
          icon: Icons.event,
          label: l10n.tabEvents,
          route: RoutePaths.events,
        ),
    ];

    final archiveItems = [
      (
        icon: Icons.library_books,
        label: l10n.libraryTitle,
        route: RoutePaths.library,
        onTap: () => onSelectRoute(RoutePaths.library),
      ),
      (
        icon: Icons.cloud_download,
        label: l10n.offlineTitle,
        route: RoutePaths.offline,
        onTap: () => onSelectRoute(RoutePaths.offline),
      ),
      (
        icon: Icons.handshake_outlined,
        label: l10n.contributeTitle,
        route: RoutePaths.contribute,
        onTap: onOpenContribute,
      ),
      if (user != null) ...[
        (
          icon: Icons.star_outline,
          label: l10n.favoriteMaterialKindsTitle,
          route: RoutePaths.favoriteMaterialKinds,
          onTap: () => onSelectRoute(RoutePaths.favoriteMaterialKinds),
        ),
        (
          icon: Icons.inbox_outlined,
          label: l10n.myContributionsTitle,
          route: RoutePaths.myContributions,
          onTap: () => onSelectRoute(RoutePaths.myContributions),
        ),
      ],
    ];

    final navList = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (expanded)
            _SectionLabel(label: l10n.sidebarNavSection),
          for (final item in mainItems)
            _SidebarNavItem(
              icon: item.icon,
              label: item.label,
              expanded: expanded,
              selected: _isSelected(item.route),
              onTap: () => onSelectRoute(item.route),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, thickness: 1, color: hairline),
          ),
          if (expanded)
            _SectionLabel(label: l10n.sidebarArchiveSection),
          for (final item in archiveItems)
            _SidebarNavItem(
              icon: item.icon,
              label: item.label,
              expanded: expanded,
              selected: _isSelected(item.route),
              onTap: item.onTap,
            ),
        ],
      ),
    );

    final wrappedNav = attachNavTutorialTarget
        ? SpotlightGuideTarget(id: 'home-bottom-nav', child: navList)
        : navList;

    final helpButton = _FooterActionButton(
      icon: Icons.info_outline,
      label: l10n.sidebarHelp,
      tooltip: l10n.tutorialHowToUseScreen,
      expanded: expanded,
      onTap: onStartTutorial,
    );

    return ColoredBox(
      color: AppColors.sidebarSurface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: isDrawer ? 0 : viewPadding.left,
                top: isDrawer ? 0 : viewPadding.top,
                bottom: isDrawer ? 0 : viewPadding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SidebarHeader(
                    expanded: expanded,
                    isDrawer: isDrawer,
                    hairline: hairline,
                    onToggleExpanded: onToggleExpanded,
                    onCloseDrawer: onCloseDrawer,
                    onLogoTap: () => onSelectRoute(RoutePaths.home),
                  ),
                  Expanded(child: wrappedNav),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: hairline, width: 1)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (expanded)
                          Row(
                            children: [
                              Expanded(
                                child: attachInfoTutorialTarget
                                    ? SpotlightGuideTarget(
                                        id: 'app-info-button',
                                        child: helpButton,
                                      )
                                    : helpButton,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _FooterActionButton(
                                  icon: Icons.keyboard_outlined,
                                  label: l10n.shortcutsTitle,
                                  tooltip: l10n.shortcutsTitle,
                                  expanded: true,
                                  onTap: onOpenShortcuts,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          attachInfoTutorialTarget
                              ? SpotlightGuideTarget(
                                  id: 'app-info-button',
                                  child: helpButton,
                                )
                              : helpButton,
                          const SizedBox(height: 2),
                          _FooterActionButton(
                            icon: Icons.keyboard_outlined,
                            label: l10n.shortcutsTitle,
                            tooltip: l10n.shortcutsTitle,
                            expanded: false,
                            onTap: onOpenShortcuts,
                          ),
                        ],
                        const SizedBox(height: 6),
                        _ProfileFooterButton(
                          user: user,
                          expanded: expanded,
                          selected: _isSelected(RoutePaths.profile),
                          fallbackLabel: l10n.tabProfile,
                          onTap: () => onSelectRoute(RoutePaths.profile),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!isDrawer) VerticalDivider(width: 1, thickness: 1, color: hairline),
        ],
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({
    required this.expanded,
    required this.isDrawer,
    required this.hairline,
    required this.onLogoTap,
    this.onToggleExpanded,
    this.onCloseDrawer,
  });

  final bool expanded;
  final bool isDrawer;
  final Color hairline;
  final VoidCallback onLogoTap;
  final VoidCallback? onToggleExpanded;
  final VoidCallback? onCloseDrawer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: hairline, width: 1)),
      ),
      child: expanded
          ? Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onLogoTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            'assets/branding/logo_colorido_no_bg_logo_only.svg',
                            width: 28,
                            height: 28,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'PLPCG',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.displayPlcpg.copyWith(
                                fontSize: 21,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isDrawer ? Icons.close : Icons.menu_open,
                    color: AppColors.card.withValues(alpha: 0.85),
                    size: 20,
                  ),
                  tooltip: isDrawer ? l10n.cancel : l10n.sidebarCollapse,
                  onPressed: isDrawer ? onCloseDrawer : onToggleExpanded,
                ),
              ],
            )
          : Center(
              child: IconButton(
                icon: const Icon(
                  Icons.menu,
                  color: AppColors.placeholder,
                  size: 22,
                ),
                tooltip: l10n.sidebarExpand,
                onPressed: onToggleExpanded,
              ),
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
      child: Text(
        label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.label.copyWith(
          fontSize: 11,
          letterSpacing: 0.9,
          color: AppColors.card.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.goldLight
        : AppColors.card.withValues(alpha: 0.86);
    final bg = selected
        ? AppColors.gold.withValues(alpha: 0.16)
        : Colors.transparent;

    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashColor: AppColors.gold.withValues(alpha: 0.18),
          child: SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (selected)
                  Positioned(
                    left: 0,
                    top: 8,
                    bottom: 8,
                    child: Container(
                      width: 3,
                      decoration: const BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: expanded ? 12 : 0,
                  ),
                  child: Row(
                    mainAxisAlignment: expanded
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 20, color: fg),
                      if (expanded) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              fontSize: 13.5,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (expanded) return tile;
    return Tooltip(message: label, child: tile);
  }
}

class _FooterActionButton extends StatelessWidget {
  const _FooterActionButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.expanded,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.card.withValues(alpha: 0.82);

    final child = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              if (expanded) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      fontSize: 12,
                      color: fg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Tooltip(message: tooltip, child: child);
  }
}

class _ProfileFooterButton extends StatelessWidget {
  const _ProfileFooterButton({
    required this.user,
    required this.expanded,
    required this.selected,
    required this.fallbackLabel,
    required this.onTap,
  });

  final AuthUser? user;
  final bool expanded;
  final bool selected;
  final String fallbackLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayName = user?.displayFirstName ?? fallbackLabel;
    final String? subtitle = user == null
        ? null
        : (user!.hasUsername ? '@${user!.username}' : fallbackLabel);
    final pictureUrl = user?.pictureUrl;

    final avatar = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold.withValues(alpha: 0.24),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.55),
          width: 1,
        ),
      ),
      child: ClipOval(
        child: pictureUrl != null
            ? Image.network(
                pictureUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person,
                  size: 18,
                  color: AppColors.goldLight,
                ),
              )
            : const Icon(
                Icons.person,
                size: 18,
                color: AppColors.goldLight,
              ),
      ),
    );

    final button = Material(
      color: selected
          ? AppColors.gold.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? 10 : 0,
            vertical: 8,
          ),
          child: Row(
            mainAxisAlignment: expanded
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              avatar,
              if (expanded) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          fontSize: 12.5,
                          color: AppColors.textLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontSize: 12,
                            color: AppColors.placeholder.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.card.withValues(alpha: 0.65),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (expanded) return button;
    return Tooltip(message: displayName, child: button);
  }
}
