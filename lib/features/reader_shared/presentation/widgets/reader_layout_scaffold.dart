import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../audio_player/presentation/providers/audio_player_session_provider.dart';
import '../../../autoscroll/presentation/widgets/autoscroll_speed_slider_bar.dart';
import '../../../offline/domain/entities/offline_reader_material.dart';
import '../../../offline/presentation/widgets/reader_offline_button.dart';
import '../../../pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import '../../domain/entities/reader_layout_settings.dart';
import '../providers/reader_layout_preferences_provider.dart';
import 'reader_bottom_dock.dart';

/// Estrutura vertical estrita de faixas para os leitores (Proposta A):
///
/// 1. `SafeArea` superior (apenas em tela cheia, protegendo o topo do iPadOS).
/// 2. `Expanded` com `SafeArea` lateral (100% livre para leitura; nunca fica
///    atrás do dock).
/// 3. Slider de velocidade do autoscroll opcional (apenas em scroll infinito).
/// 4. [ReaderBottomDock] dedicado abaixo da área de leitura.
/// 5. `SafeArea` inferior (protegendo o Home Indicator, sem duplicar quando o
///    `MiniPlayerBar` do shell já consome a base fora de tela cheia).
class ReaderLayoutScaffold extends ConsumerStatefulWidget {
  const ReaderLayoutScaffold({
    required this.backgroundColor,
    required this.dockPalette,
    required this.fontSize,
    required this.isDark,
    required this.currentPage,
    required this.totalPages,
    required this.autoscrollRunning,
    required this.showSpeedSlider,
    required this.autoscrollSpeed,
    required this.onSpeedChanged,
    required this.onCloseSpeedSlider,
    required this.onToggleAutoscroll,
    required this.onToggleSpeedSlider,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onOpenGoToPage,
    required this.onJumpToFirstPage,
    required this.onDecreaseFont,
    required this.onIncreaseFont,
    required this.onToggleTheme,
    required this.decreaseFontTooltip,
    required this.increaseFontTooltip,
    required this.toggleThemeTooltip,
    required this.bodyBuilder,
    this.transpose,
    this.gestureMode,
    this.appearanceExtra,
    this.paginationModeConfig,
    this.offlineMaterial,
    this.onReport,
    this.speedSliderBuilder,
    this.autoscrollKey,
    this.speedKey,
    this.fullscreenKey,
    this.themeKey,
    this.autoscrollSpotlightId,
    this.fontSizeSpotlightId,
    this.fullscreenSpotlightId,
    super.key,
  });

  final Color backgroundColor;
  final ReaderDockPalette dockPalette;
  final double fontSize;
  final bool isDark;
  final int currentPage;
  final int totalPages;
  final bool autoscrollRunning;
  final bool showSpeedSlider;
  final int autoscrollSpeed;
  final ValueChanged<int> onSpeedChanged;
  final VoidCallback onCloseSpeedSlider;
  final VoidCallback onToggleAutoscroll;
  final VoidCallback onToggleSpeedSlider;

  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final VoidCallback onOpenGoToPage;
  final VoidCallback onJumpToFirstPage;

  final VoidCallback? onDecreaseFont;
  final VoidCallback? onIncreaseFont;
  final VoidCallback onToggleTheme;

  final String decreaseFontTooltip;
  final String increaseFontTooltip;
  final String toggleThemeTooltip;

  final Widget Function(
    BuildContext context,
    BoxConstraints readingConstraints,
    int effectiveColumns,
    bool isPaginated,
  )
  bodyBuilder;

  final ReaderTransposeConfig? transpose;
  final ReaderGestureModeConfig? gestureMode;

  /// Switch opcional do popover "Aa" (exclusivo do leitor de cifras).
  final ReaderAppearanceExtraConfig? appearanceExtra;

  /// Toggle página/coluna no popover de colunas (exclusivo de Cifras aqui).
  final ReaderPaginationModeConfig? paginationModeConfig;
  final OfflineReaderMaterial? offlineMaterial;
  final VoidCallback? onReport;

  /// Construtor opcional da barra de slider de velocidade (permite observar
  /// a velocidade localmente sem reconstruir o leitor inteiro ao arrastar).
  final Widget Function(BuildContext context, ReaderDockPalette palette)?
  speedSliderBuilder;

  final Key? autoscrollKey;
  final Key? speedKey;
  final Key? fullscreenKey;
  final Key? themeKey;

  final String? autoscrollSpotlightId;
  final String? fontSizeSpotlightId;
  final String? fullscreenSpotlightId;

  @override
  ConsumerState<ReaderLayoutScaffold> createState() =>
      _ReaderLayoutScaffoldState();
}

class _ReaderLayoutScaffoldState extends ConsumerState<ReaderLayoutScaffold> {
  final ValueNotifier<ReaderDockPopover?> _activePopover =
      ValueNotifier<ReaderDockPopover?>(null);

  @override
  void dispose() {
    _activePopover.dispose();
    super.dispose();
  }

  void _togglePopover(ReaderDockPopover popover) {
    _activePopover.value = _activePopover.value == popover ? null : popover;
  }

  void _dismissPopover() {
    if (_activePopover.value == null) return;
    _activePopover.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isFullscreen = ref.watch(readerFullscreenProvider);
    final hasMiniPlayer = ref.watch(
      audioPlayerSessionProvider.select((s) => s.currentTrack != null),
    );
    final layoutSettings = ref.watch(readerLayoutPreferencesProvider);
    final layoutNotifier = ref.read(readerLayoutPreferencesProvider.notifier);

    final screenSize = MediaQuery.sizeOf(context);
    final maxColumns = ReaderLayoutSettings.maxColumnsForViewport(screenSize);
    final effectiveColumns = layoutSettings.effectiveColumnsFor(screenSize);
    final isPaginated = layoutSettings.isPaginatedFor(screenSize);
    final pal = widget.dockPalette;

    return Material(
      color: widget.backgroundColor,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Faixa 1: SafeArea topo apenas em fullscreen (protege ••• do iPadOS).
              if (isFullscreen)
                const SafeArea(
                  top: true,
                  bottom: false,
                  left: false,
                  right: false,
                  child: SizedBox.shrink(),
                ),
              // Faixa 2: Área útil de leitura (100% livre, nunca atrás do dock).
              Expanded(
                child: RepaintBoundary(
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    left: true,
                    right: true,
                    child: LayoutBuilder(
                      builder: (context, constraints) => widget.bodyBuilder(
                        context,
                        constraints,
                        effectiveColumns,
                        isPaginated,
                      ),
                    ),
                  ),
                ),
              ),
              // Faixa 3: Slider de velocidade (somente modo scroll infinito).
              if (!isPaginated && widget.showSpeedSlider)
                widget.speedSliderBuilder != null
                    ? widget.speedSliderBuilder!(context, pal)
                    : AutoscrollSpeedSliderBar(
                        speed: widget.autoscrollSpeed,
                        onSpeedChanged: widget.onSpeedChanged,
                        onClose: widget.onCloseSpeedSlider,
                        backgroundColor: pal.trayBackground,
                        foregroundColor: pal.foreground,
                        activeColor: pal.accent,
                        inactiveColor: pal.muted.withValues(alpha: 0.35),
                        dividerColor: pal.border,
                      ),
              // Faixa 4: Bandeja dedicada do dock (Proposta A).
              ValueListenableBuilder<ReaderDockPopover?>(
                valueListenable: _activePopover,
                builder: (context, activePopover, _) => ReaderBottomDock(
                  palette: pal,
                  layoutSettings: layoutSettings,
                  effectiveColumns: effectiveColumns,
                  maxColumns: maxColumns,
                  isPaginated: isPaginated,
                  currentPage: widget.currentPage,
                  totalPages: widget.totalPages,
                  autoscrollRunning: widget.autoscrollRunning,
                  showSpeedSlider: widget.showSpeedSlider,
                  fontSize: widget.fontSize,
                  isDark: widget.isDark,
                  isFullscreen: isFullscreen,
                  activePopover: activePopover,
                  onTogglePopover: _togglePopover,
                  onPreviousPage: () {
                    _dismissPopover();
                    widget.onPreviousPage();
                  },
                  onNextPage: () {
                    _dismissPopover();
                    widget.onNextPage();
                  },
                  onOpenGoToPage: () {
                    _dismissPopover();
                    widget.onOpenGoToPage();
                  },
                  onJumpToFirstPage: () {
                    _dismissPopover();
                    widget.onJumpToFirstPage();
                  },
                  onToggleAutoscroll: () {
                    _dismissPopover();
                    widget.onToggleAutoscroll();
                  },
                  onToggleSpeedSlider: () {
                    _dismissPopover();
                    widget.onToggleSpeedSlider();
                  },
                  onSelectColumns: (cols) {
                    _dismissPopover();
                    layoutNotifier.setColumns(cols);
                  },
                  onSelectSingleScroll: () {
                    _dismissPopover();
                    layoutNotifier.selectSingleScroll();
                  },
                  onSelectSinglePaginated: () {
                    _dismissPopover();
                    layoutNotifier.selectSinglePaginated();
                  },
                  onToggleSinglePaginated: () {
                    _dismissPopover();
                    layoutNotifier.toggleSingleColumnPaginated();
                  },
                  onDecreaseFont: widget.onDecreaseFont,
                  onIncreaseFont: widget.onIncreaseFont,
                  onToggleTheme: widget.onToggleTheme,
                  onToggleFullscreen: () {
                    _dismissPopover();
                    ref.read(toggleReaderFullscreenProvider).call();
                  },
                  transpose: widget.transpose,
                  gestureMode: widget.gestureMode,
                  showMoreButton:
                      widget.offlineMaterial != null || widget.onReport != null,
                  autoscrollKey: widget.autoscrollKey,
                  speedKey: widget.speedKey,
                  fullscreenKey: widget.fullscreenKey,
                  themeKey: widget.themeKey,
                  autoscrollSpotlightId: widget.autoscrollSpotlightId,
                  fontSizeSpotlightId: widget.fontSizeSpotlightId,
                  fullscreenSpotlightId: widget.fullscreenSpotlightId,
                ),
              ),
              // Faixa 5: SafeArea inferior abaixo do dock (Home Indicator).
              if (isFullscreen || !hasMiniPlayer)
                ColoredBox(
                  color: pal.trayBackground,
                  child: const SafeArea(
                    top: false,
                    left: false,
                    right: false,
                    bottom: true,
                    child: SizedBox.shrink(),
                  ),
                ),
            ],
          ),
          // Overlay de popovers flutuando acima da bandeja do dock.
          ValueListenableBuilder<ReaderDockPopover?>(
            valueListenable: _activePopover,
            builder: (context, activePopover, _) {
              if (activePopover == null) return const SizedBox.shrink();
              return Stack(
                children: [
                  Positioned.fill(
                    bottom: kReaderDockTrayHeight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _dismissPopover,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom:
                        kReaderDockTrayHeight +
                        ((isFullscreen || !hasMiniPlayer)
                            ? MediaQuery.viewPaddingOf(context).bottom
                            : 0) +
                        8,
                    child: Center(
                      child: _DockPopoverCard(
                        popover: activePopover,
                        palette: pal,
                        fontSize: widget.fontSize,
                        isDark: widget.isDark,
                        effectiveColumns: effectiveColumns,
                        maxColumns: maxColumns,
                        isPaginated: isPaginated,
                        transpose: widget.transpose,
                        appearanceExtra: widget.appearanceExtra,
                        paginationModeConfig: widget.paginationModeConfig,
                        offlineMaterial: widget.offlineMaterial,
                        onReport: widget.onReport,
                        onDecreaseFont: widget.onDecreaseFont,
                        onIncreaseFont: widget.onIncreaseFont,
                        onToggleTheme: widget.onToggleTheme,
                        decreaseFontTooltip: widget.decreaseFontTooltip,
                        increaseFontTooltip: widget.increaseFontTooltip,
                        toggleThemeTooltip: widget.toggleThemeTooltip,
                        themeKey: widget.themeKey,
                        onSelectColumns: (cols) {
                          _dismissPopover();
                          layoutNotifier.setColumns(cols);
                        },
                        onSelectSingleScroll: () {
                          _dismissPopover();
                          layoutNotifier.selectSingleScroll();
                        },
                        onSelectSinglePaginated: () {
                          _dismissPopover();
                          layoutNotifier.selectSinglePaginated();
                        },
                        onClose: _dismissPopover,
                        l10n: l10n,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DockPopoverCard extends StatelessWidget {
  const _DockPopoverCard({
    required this.popover,
    required this.palette,
    required this.fontSize,
    required this.isDark,
    required this.effectiveColumns,
    required this.maxColumns,
    required this.isPaginated,
    required this.onDecreaseFont,
    required this.onIncreaseFont,
    required this.onToggleTheme,
    required this.decreaseFontTooltip,
    required this.increaseFontTooltip,
    required this.toggleThemeTooltip,
    required this.onSelectColumns,
    required this.onSelectSingleScroll,
    required this.onSelectSinglePaginated,
    required this.onClose,
    required this.l10n,
    this.transpose,
    this.appearanceExtra,
    this.paginationModeConfig,
    this.offlineMaterial,
    this.onReport,
    this.themeKey,
  });

  final ReaderDockPopover popover;
  final ReaderDockPalette palette;
  final double fontSize;
  final bool isDark;
  final int effectiveColumns;
  final int maxColumns;
  final bool isPaginated;
  final ReaderTransposeConfig? transpose;
  final ReaderAppearanceExtraConfig? appearanceExtra;
  final ReaderPaginationModeConfig? paginationModeConfig;
  final OfflineReaderMaterial? offlineMaterial;
  final VoidCallback? onReport;
  final VoidCallback? onDecreaseFont;
  final VoidCallback? onIncreaseFont;
  final VoidCallback onToggleTheme;
  final String decreaseFontTooltip;
  final String increaseFontTooltip;
  final String toggleThemeTooltip;
  final Key? themeKey;
  final ValueChanged<int> onSelectColumns;
  final VoidCallback onSelectSingleScroll;
  final VoidCallback onSelectSinglePaginated;
  final VoidCallback onClose;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.surface,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 1.2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: switch (popover) {
            ReaderDockPopover.appearance => _buildAppearance(),
            ReaderDockPopover.columns => _buildColumns(),
            ReaderDockPopover.keyPicker => _buildKeyPicker(),
            ReaderDockPopover.more => _buildMore(),
          },
        ),
      ),
    );
  }

  Widget _buildAppearance() {
    final extra = appearanceExtra;
    final displaySize = extra?.displayFontSize ?? fontSize;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.readerAppearanceTooltip,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: palette.muted,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${displaySize.round()} pt',
              style: AppTypography.label.copyWith(
                color: palette.foreground,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: decreaseFontTooltip,
                child: OutlinedButton(
                  onPressed: onDecreaseFont,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.foreground,
                    side: BorderSide(color: palette.border),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'a −',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                '${displaySize.round()}',
                style: AppTypography.label.copyWith(
                  color: palette.foreground,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Expanded(
              child: Tooltip(
                message: increaseFontTooltip,
                child: OutlinedButton(
                  onPressed: onIncreaseFont,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.foreground,
                    side: BorderSide(color: palette.border),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'A +',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (extra != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      extra.label,
                      style: AppTypography.body.copyWith(
                        color: palette.foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (extra.subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          extra.subtitle!,
                          style: AppTypography.label.copyWith(
                            color: palette.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                key: extra.switchKey,
                value: extra.autoFitEnabled,
                onChanged: extra.onAutoFitChanged,
                activeThumbColor: palette.accent,
                activeTrackColor: palette.accentBackground,
                inactiveThumbColor: palette.muted,
                inactiveTrackColor: palette.border,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Divider(color: palette.border, height: 1),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ThemeOptionButton(
                key: !isDark ? null : themeKey,
                label: l10n.readerThemeLightLabel,
                icon: Icons.light_mode_outlined,
                selected: !isDark,
                palette: palette,
                tooltip: toggleThemeTooltip,
                onTap: !isDark ? () {} : onToggleTheme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ThemeOptionButton(
                key: isDark ? null : themeKey,
                label: l10n.readerThemeDarkLabel,
                icon: Icons.dark_mode_outlined,
                selected: isDark,
                palette: palette,
                tooltip: toggleThemeTooltip,
                onTap: isDark ? () {} : onToggleTheme,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildColumns() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.readerColumnsTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: palette.muted,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 18),
              color: palette.muted,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ColumnOptionChip(
              label: l10n.readerColumnSingleScroll,
              selected: effectiveColumns == 1 && !isPaginated,
              palette: palette,
              onTap: onSelectSingleScroll,
            ),
            _ColumnOptionChip(
              label: l10n.readerColumnSinglePaginated,
              selected: effectiveColumns == 1 && isPaginated,
              palette: palette,
              onTap: onSelectSinglePaginated,
            ),
            for (var c = 2; c <= maxColumns; c++)
              _ColumnOptionChip(
                label:
                    '${l10n.readerColumnCountLabel(c)} · ${l10n.readerPaginatedModeLabel}',
                selected: effectiveColumns == c,
                palette: palette,
                onTap: () => onSelectColumns(c),
              ),
          ],
        ),
        if (paginationModeConfig != null &&
            isPaginated &&
            effectiveColumns >= 2) ...[
          const SizedBox(height: 12),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: 12),
          Text(
            l10n.readerPaginationModeTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.label.copyWith(
              color: palette.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ColumnOptionChip(
                label: l10n.readerPaginationByPage,
                selected:
                    paginationModeConfig!.mode == ReaderPaginationMode.page,
                palette: palette,
                onTap: () => paginationModeConfig!.onModeChanged(
                  ReaderPaginationMode.page,
                ),
              ),
              _ColumnOptionChip(
                label: l10n.readerPaginationByColumn,
                selected:
                    paginationModeConfig!.mode == ReaderPaginationMode.column,
                palette: palette,
                onTap: () => paginationModeConfig!.onModeChanged(
                  ReaderPaginationMode.column,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildKeyPicker() {
    final config = transpose;
    if (config == null) return const SizedBox.shrink();

    const keys = [
      'C',
      'C#',
      'D',
      'Eb',
      'E',
      'F',
      'F#',
      'G',
      'Ab',
      'A',
      'Bb',
      'B',
    ];
    final orig = config.originalKeyLabel.trim();
    final isMinor = orig.endsWith('m');
    final origPitch = _pitchIndexOf(orig);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                orig.isNotEmpty
                    ? '${l10n.readerKeyPickerTitle} ($orig)'
                    : l10n.readerKeyPickerTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: palette.muted,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                config.onReset();
                onClose();
              },
              style: TextButton.styleFrom(
                foregroundColor: palette.accent,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.readerKeyOriginal,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (origPitch != null)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var idx = 0; idx < keys.length; idx++)
                () {
                  var diff = (idx - origPitch + 12) % 12;
                  if (diff > 6) diff -= 12;
                  final selected = diff == config.semitones;
                  final label = isMinor ? '${keys[idx]}m' : keys[idx];
                  return SizedBox(
                    width: 66,
                    height: 36,
                    child: OutlinedButton(
                      onPressed: () {
                        config.onSelectSemitones(diff);
                        onClose();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: selected
                            ? palette.accent
                            : palette.trayBackground,
                        foregroundColor: selected
                            ? palette.onAccent
                            : palette.foreground,
                        side: BorderSide(
                          color: selected ? palette.accent : palette.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var s = -6; s <= 6; s++)
                SizedBox(
                  width: 52,
                  height: 34,
                  child: OutlinedButton(
                    onPressed: () {
                      config.onSelectSemitones(s);
                      onClose();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: s == config.semitones
                          ? palette.accent
                          : palette.trayBackground,
                      foregroundColor: s == config.semitones
                          ? palette.onAccent
                          : palette.foreground,
                      side: BorderSide(
                        color: s == config.semitones
                            ? palette.accent
                            : palette.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      s > 0 ? '+$s' : '$s',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildMore() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offlineMaterial != null)
          Row(
            children: [
              ReaderOfflineButton(
                material: offlineMaterial!,
                color: palette.foreground,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.readerOfflineDownload,
                  style: AppTypography.body.copyWith(
                    color: palette.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        if (onReport != null)
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            leading: Icon(
              Icons.handshake_outlined,
              color: palette.foreground,
              size: 20,
            ),
            title: Text(
              l10n.contributeReportTooltip,
              style: AppTypography.body.copyWith(
                color: palette.foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () {
              onClose();
              onReport!();
            },
          ),
      ],
    );
  }

  static int? _pitchIndexOf(String rawKey) {
    if (rawKey.isEmpty) return null;
    final tonic = rawKey.endsWith('m')
        ? rawKey.substring(0, rawKey.length - 1)
        : rawKey;
    const map = {
      'C': 0,
      'B#': 0,
      'C#': 1,
      'Db': 1,
      'D': 2,
      'D#': 3,
      'Eb': 3,
      'E': 4,
      'Fb': 4,
      'F': 5,
      'E#': 5,
      'F#': 6,
      'Gb': 6,
      'G': 7,
      'G#': 8,
      'Ab': 8,
      'A': 9,
      'A#': 10,
      'Bb': 10,
      'B': 11,
      'Cb': 11,
    };
    return map[tonic];
  }
}

class _ThemeOptionButton extends StatelessWidget {
  const _ThemeOptionButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.tooltip,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ReaderDockPalette palette;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? palette.accent : palette.foreground,
        backgroundColor: selected
            ? palette.accentBackground
            : palette.trayBackground,
        side: BorderSide(color: selected ? palette.accent : palette.border),
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label, overflow: TextOverflow.ellipsis),
    );
    if (selected || tooltip.isEmpty) return button;
    return Tooltip(message: tooltip, child: button);
  }
}

class _ColumnOptionChip extends StatelessWidget {
  const _ColumnOptionChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ReaderDockPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? palette.accent : palette.foreground,
        backgroundColor: selected
            ? palette.accentBackground
            : palette.trayBackground,
        side: BorderSide(color: selected ? palette.accent : palette.border),
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      child: Text(label),
    );
  }
}
