import 'package:flutter/material.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/reader_layout_settings.dart';

/// Paleta semântica do dock inferior unificado (Proposta A).
class ReaderDockPalette {
  const ReaderDockPalette({
    required this.trayBackground,
    required this.surface,
    required this.border,
    required this.foreground,
    required this.muted,
    required this.accent,
    required this.accentBackground,
    required this.onAccent,
  });

  final Color trayBackground;
  final Color surface;
  final Color border;
  final Color foreground;
  final Color muted;
  final Color accent;
  final Color accentBackground;
  final Color onAccent;
}

/// Popovers disponíveis acima da bandeja do dock.
enum ReaderDockPopover { keyPicker, columns, appearance, more }

/// Altura fixa da bandeja dedicada do dock (não sobreposta ao conteúdo).
const double kReaderDockTrayHeight = 54.0;

/// Configuração opcional da cápsula de transposição (exclusiva de Cifras).
class ReaderTransposeConfig {
  const ReaderTransposeConfig({
    required this.semitones,
    required this.keyLabel,
    required this.canTransposeDown,
    required this.canTransposeUp,
    required this.onTransposeDown,
    required this.onTransposeUp,
    required this.onReset,
    required this.onSelectSemitones,
    this.originalKeyLabel = '',
    this.spotlightId,
  });

  final int semitones;
  final String keyLabel;
  final String originalKeyLabel;
  final bool canTransposeDown;
  final bool canTransposeUp;
  final VoidCallback onTransposeDown;
  final VoidCallback onTransposeUp;
  final VoidCallback onReset;
  final ValueChanged<int> onSelectSemitones;
  final String? spotlightId;
}

/// Configuração do modo de visualização de Gestos (`Blocos` / `Linear`).
class ReaderGestureModeConfig {
  const ReaderGestureModeConfig({
    required this.isLinear,
    required this.onToggle,
    this.buttonKey,
    this.spotlightId,
  });

  final bool isLinear;
  final VoidCallback onToggle;
  final Key? buttonKey;
  final String? spotlightId;
}

/// Configuração opcional do auto-fit no popover "Aa" (exclusiva de Cifras).
///
/// Quando presente, o número exibido é [displayFontSize] (o efetivo com o
/// auto ligado) e o switch liga/desliga a expansão até a largura da coluna.
class ReaderAppearanceExtraConfig {
  const ReaderAppearanceExtraConfig({
    required this.autoFitEnabled,
    required this.onAutoFitChanged,
    required this.displayFontSize,
    required this.label,
    this.subtitle,
    this.switchKey,
  });

  final bool autoFitEnabled;
  final ValueChanged<bool> onAutoFitChanged;
  final double displayFontSize;
  final String label;
  final String? subtitle;
  final Key? switchKey;
}

/// Configuração opcional do modo de avanço paginado (exclusiva de Cifras
/// nesta entrega): página inteira ou janela deslizante de colunas.
class ReaderPaginationModeConfig {
  const ReaderPaginationModeConfig({
    required this.mode,
    required this.onModeChanged,
  });

  final ReaderPaginationMode mode;
  final ValueChanged<ReaderPaginationMode> onModeChanged;
}

/// Bandeja inferior dedicada (Proposta A) para Cifras, Letras e Gestos.
class ReaderBottomDock extends StatelessWidget {
  const ReaderBottomDock({
    required this.palette,
    required this.layoutSettings,
    required this.effectiveColumns,
    required this.maxColumns,
    required this.isPaginated,
    required this.currentPage,
    required this.totalPages,
    required this.autoscrollRunning,
    required this.showSpeedSlider,
    required this.fontSize,
    required this.isDark,
    required this.isFullscreen,
    required this.activePopover,
    required this.onTogglePopover,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onOpenGoToPage,
    required this.onJumpToFirstPage,
    required this.onToggleAutoscroll,
    required this.onToggleSpeedSlider,
    required this.onSelectColumns,
    required this.onSelectSingleScroll,
    required this.onSelectSinglePaginated,
    required this.onToggleSinglePaginated,
    required this.onDecreaseFont,
    required this.onIncreaseFont,
    required this.onToggleTheme,
    required this.onToggleFullscreen,
    this.transpose,
    this.gestureMode,
    this.showMoreButton = true,
    this.autoscrollKey,
    this.speedKey,
    this.fullscreenKey,
    this.themeKey,
    this.autoscrollSpotlightId,
    this.fontSizeSpotlightId,
    this.fullscreenSpotlightId,
    super.key,
  });

  final ReaderDockPalette palette;
  final ReaderLayoutSettings layoutSettings;
  final int effectiveColumns;
  final int maxColumns;
  final bool isPaginated;
  final int currentPage;
  final int totalPages;
  final bool autoscrollRunning;
  final bool showSpeedSlider;
  final double fontSize;
  final bool isDark;
  final bool isFullscreen;
  final ReaderDockPopover? activePopover;
  final ValueChanged<ReaderDockPopover> onTogglePopover;

  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final VoidCallback onOpenGoToPage;
  final VoidCallback onJumpToFirstPage;

  final VoidCallback onToggleAutoscroll;
  final VoidCallback onToggleSpeedSlider;

  final ValueChanged<int> onSelectColumns;
  final VoidCallback onSelectSingleScroll;
  final VoidCallback onSelectSinglePaginated;
  final VoidCallback onToggleSinglePaginated;

  final VoidCallback? onDecreaseFont;
  final VoidCallback? onIncreaseFont;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleFullscreen;

  final ReaderTransposeConfig? transpose;
  final ReaderGestureModeConfig? gestureMode;
  final bool showMoreButton;

  final Key? autoscrollKey;
  final Key? speedKey;
  final Key? fullscreenKey;
  final Key? themeKey;

  final String? autoscrollSpotlightId;
  final String? fontSizeSpotlightId;
  final String? fullscreenSpotlightId;

  Widget _wrapSpotlight(String? id, Widget child) {
    if (id == null) return child;
    return SpotlightGuideTarget(id: id, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      height: kReaderDockTrayHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.trayBackground,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (transpose != null) ...[
              _wrapSpotlight(
                transpose!.spotlightId,
                _TransposeCapsule(
                  config: transpose!,
                  palette: palette,
                  active: activePopover == ReaderDockPopover.keyPicker,
                  onTapCenter: () =>
                      onTogglePopover(ReaderDockPopover.keyPicker),
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: 6),
            ],
            _wrapSpotlight(
              autoscrollSpotlightId,
              isPaginated
                  ? _PaginationCapsule(
                      palette: palette,
                      currentPage: currentPage,
                      totalPages: totalPages,
                      onPreviousPage: onPreviousPage,
                      onNextPage: onNextPage,
                      onTapIndicator: onOpenGoToPage,
                      onLongPressIndicator: onJumpToFirstPage,
                      l10n: l10n,
                    )
                  : _AutoscrollCapsule(
                      palette: palette,
                      running: autoscrollRunning,
                      showSpeedSlider: showSpeedSlider,
                      onToggle: onToggleAutoscroll,
                      onToggleSpeed: onToggleSpeedSlider,
                      autoscrollKey: autoscrollKey,
                      speedKey: speedKey,
                      l10n: l10n,
                    ),
            ),
            const SizedBox(width: 6),
            if (gestureMode != null) ...[
              _wrapSpotlight(
                gestureMode!.spotlightId,
                _DockPillButton(
                  key: gestureMode!.buttonKey,
                  palette: palette,
                  tooltip: gestureMode!.isLinear
                      ? l10n.gesturesReaderStructured
                      : l10n.gesturesReaderLinear,
                  onPressed: gestureMode!.onToggle,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        gestureMode!.isLinear
                            ? Icons.view_agenda_outlined
                            : Icons.account_tree_outlined,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        gestureMode!.isLinear
                            ? l10n.gesturesModeLinearLabel
                            : l10n.gesturesModeBlocksLabel,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            _ColumnsControlButton(
              palette: palette,
              effectiveColumns: effectiveColumns,
              maxColumns: maxColumns,
              isPaginated: isPaginated,
              active: activePopover == ReaderDockPopover.columns,
              onTogglePopover: () => onTogglePopover(ReaderDockPopover.columns),
              onToggleSinglePaginated: onToggleSinglePaginated,
              l10n: l10n,
            ),
            const SizedBox(width: 6),
            _wrapSpotlight(
              fontSizeSpotlightId,
              _DockPillButton(
                palette: palette,
                active: activePopover == ReaderDockPopover.appearance,
                tooltip: l10n.readerAppearanceTooltip,
                onPressed: () => onTogglePopover(ReaderDockPopover.appearance),
                child: const Text(
                  'Aa',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _wrapSpotlight(
              fullscreenSpotlightId,
              _DockIconButton(
                key: fullscreenKey,
                palette: palette,
                tooltip: isFullscreen
                    ? l10n.readerExitFullscreenTooltip
                    : l10n.readerFullscreenTooltip,
                icon: isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                onPressed: onToggleFullscreen,
              ),
            ),
            if (showMoreButton) ...[
              const SizedBox(width: 4),
              _DockIconButton(
                palette: palette,
                active: activePopover == ReaderDockPopover.more,
                tooltip: l10n.readerMoreActionsTooltip,
                icon: Icons.more_horiz,
                onPressed: () => onTogglePopover(ReaderDockPopover.more),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TransposeCapsule extends StatelessWidget {
  const _TransposeCapsule({
    required this.config,
    required this.palette,
    required this.active,
    required this.onTapCenter,
    required this.l10n,
  });

  final ReaderTransposeConfig config;
  final ReaderDockPalette palette;
  final bool active;
  final VoidCallback onTapCenter;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final semitones = config.semitones;
    final keyPart = config.keyLabel.isNotEmpty
        ? config.keyLabel
        : (semitones > 0 ? '+$semitones' : '$semitones');
    final deltaPart = (config.keyLabel.isNotEmpty && semitones != 0)
        ? ' (${semitones > 0 ? '+$semitones' : '$semitones'})'
        : '';
    final label = '${l10n.readerKeyPrefix} $keyPart$deltaPart';

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: palette.accentBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accent, width: active ? 1.8 : 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.chordReaderTransposeDown,
            onPressed: config.canTransposeDown ? config.onTransposeDown : null,
            style: IconButton.styleFrom(
              foregroundColor: palette.accent,
              disabledForegroundColor: palette.accent.withValues(alpha: 0.35),
              minimumSize: const Size(38, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Text(
              '♭',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 68),
            child: TextButton(
              onPressed: onTapCenter,
              style: TextButton.styleFrom(
                foregroundColor: palette.accent,
                minimumSize: const Size(68, 38),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                label,
                style: AppTypography.label.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.chordReaderTransposeUp,
            onPressed: config.canTransposeUp ? config.onTransposeUp : null,
            style: IconButton.styleFrom(
              foregroundColor: palette.accent,
              disabledForegroundColor: palette.accent.withValues(alpha: 0.35),
              minimumSize: const Size(38, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Text(
              '♯',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginationCapsule extends StatelessWidget {
  const _PaginationCapsule({
    required this.palette,
    required this.currentPage,
    required this.totalPages,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onTapIndicator,
    required this.onLongPressIndicator,
    required this.l10n,
  });

  final ReaderDockPalette palette;
  final int currentPage;
  final int totalPages;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final VoidCallback onTapIndicator;
  final VoidCallback onLongPressIndicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.readerPreviousPageTooltip,
            onPressed: currentPage > 1 ? onPreviousPage : null,
            style: IconButton.styleFrom(
              foregroundColor: palette.foreground,
              disabledForegroundColor: palette.foreground.withValues(
                alpha: 0.32,
              ),
              minimumSize: const Size(36, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.chevron_left, size: 20),
          ),
          Tooltip(
            message: l10n.readerPageIndicatorTooltip,
            child: InkWell(
              onTap: totalPages > 1 ? onTapIndicator : null,
              onLongPress: currentPage > 1 ? onLongPressIndicator : null,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(minWidth: 42, minHeight: 38),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '$currentPage/$totalPages',
                  style: AppTypography.label.copyWith(
                    color: palette.foreground,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.readerNextPageTooltip,
            onPressed: currentPage < totalPages ? onNextPage : null,
            style: IconButton.styleFrom(
              foregroundColor: palette.foreground,
              disabledForegroundColor: palette.foreground.withValues(
                alpha: 0.32,
              ),
              minimumSize: const Size(36, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.chevron_right, size: 20),
          ),
        ],
      ),
    );
  }
}

class _AutoscrollCapsule extends StatelessWidget {
  const _AutoscrollCapsule({
    required this.palette,
    required this.running,
    required this.showSpeedSlider,
    required this.onToggle,
    required this.onToggleSpeed,
    required this.l10n,
    this.autoscrollKey,
    this.speedKey,
  });

  final ReaderDockPalette palette;
  final bool running;
  final bool showSpeedSlider;
  final VoidCallback onToggle;
  final VoidCallback onToggleSpeed;
  final AppLocalizations l10n;
  final Key? autoscrollKey;
  final Key? speedKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: autoscrollKey,
            tooltip: running
                ? l10n.chordAutoscrollPause
                : l10n.chordAutoscrollPlay,
            onPressed: onToggle,
            style: IconButton.styleFrom(
              foregroundColor: running ? palette.accent : palette.foreground,
              minimumSize: const Size(38, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(
              running ? Icons.pause_circle_outline : Icons.play_circle_outline,
              size: 20,
            ),
          ),
          IconButton(
            key: speedKey,
            tooltip: l10n.autoscrollSpeedTooltip,
            onPressed: onToggleSpeed,
            style: IconButton.styleFrom(
              foregroundColor: showSpeedSlider
                  ? palette.accent
                  : palette.foreground,
              minimumSize: const Size(36, 38),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.speed, size: 19),
          ),
        ],
      ),
    );
  }
}

class _ColumnsControlButton extends StatelessWidget {
  const _ColumnsControlButton({
    required this.palette,
    required this.effectiveColumns,
    required this.maxColumns,
    required this.isPaginated,
    required this.active,
    required this.onTogglePopover,
    required this.onToggleSinglePaginated,
    required this.l10n,
  });

  final ReaderDockPalette palette;
  final int effectiveColumns;
  final int maxColumns;
  final bool isPaginated;
  final bool active;
  final VoidCallback onTogglePopover;
  final VoidCallback onToggleSinglePaginated;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    if (maxColumns == 1) {
      return _DockPillButton(
        palette: palette,
        active: isPaginated,
        tooltip: l10n.readerColumnsTooltip,
        onPressed: onToggleSinglePaginated,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPaginated
                  ? Icons.auto_stories_outlined
                  : Icons.view_day_outlined,
              size: 16,
            ),
            const SizedBox(width: 5),
            Text(
              isPaginated
                  ? l10n.readerPaginatedModeLabel
                  : l10n.readerScrollModeLabel,
            ),
          ],
        ),
      );
    }

    final label = effectiveColumns >= 2
        ? l10n.readerColumnCountLabel(effectiveColumns)
        : (isPaginated
              ? l10n.readerColumnSinglePaginated
              : l10n.readerColumnSingleScroll);

    return _DockPillButton(
      palette: palette,
      active: active || isPaginated,
      tooltip: l10n.readerColumnsTooltip,
      onPressed: onTogglePopover,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            effectiveColumns >= 2
                ? Icons.view_column_outlined
                : (isPaginated
                      ? Icons.auto_stories_outlined
                      : Icons.view_day_outlined),
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(label),
          const SizedBox(width: 2),
          const Icon(Icons.arrow_drop_down, size: 16),
        ],
      ),
    );
  }
}

class _DockPillButton extends StatelessWidget {
  const _DockPillButton({
    required this.palette,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.active = false,
    super.key,
  });

  final ReaderDockPalette palette;
  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: active ? palette.accent : palette.foreground,
          backgroundColor: active ? palette.accentBackground : palette.surface,
          side: BorderSide(color: active ? palette.accent : palette.border),
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: AppTypography.label.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  const _DockIconButton({
    required this.palette,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
    super.key,
  });

  final ReaderDockPalette palette;
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: active ? palette.accent : palette.foreground,
        backgroundColor: active ? palette.accentBackground : palette.surface,
        side: BorderSide(color: active ? palette.accent : palette.border),
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon, size: 20),
    );
  }
}
