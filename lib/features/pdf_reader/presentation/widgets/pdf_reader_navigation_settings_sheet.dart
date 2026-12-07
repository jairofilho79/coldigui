import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/pdf_reader_preferences.dart';
import '../providers/pdf_reader_view_settings_provider.dart';

/// Abre o painel de configurações de navegação do leitor de PDF.
Future<void> showPdfReaderNavigationSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const PdfReaderNavigationSettingsSheet(),
  );
}

/// Painel rápido de configuração das formas de navegação do leitor PDF:
/// swipe horizontal, rolagem vertical contínua e toque na tela.
class PdfReaderNavigationSettingsSheet extends ConsumerWidget {
  const PdfReaderNavigationSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(pdfReaderViewSettingsProvider);
    final notifier = ref.read(pdfReaderViewSettingsProvider.notifier);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n?.readerNavigationSettingsTitle ?? 'Navegação do leitor',
                style: const TextStyle(
                  color: AppColors.title,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n?.readerNavigationSettingsSubtitle ??
                    'Deslize horizontal e rolagem vertical são excludentes entre si. Mantenha pelo menos um modo de navegação ativo.',
                style: TextStyle(
                  color: AppColors.title.withValues(alpha: 0.72),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              _ToggleSettingCard(
                icon: Icons.swipe_rounded,
                title: l10n?.readerHorizontalSwipeTitle ?? 'Deslize horizontal',
                subtitle:
                    l10n?.readerHorizontalSwipeSubtitle ??
                    'Arraste para os lados para avançar ou voltar uma página por vez.',
                lockedHint: !settings.canDisableHorizontalSwipe
                    ? (l10n?.readerNavigationKeepOneActiveHint ??
                          'Ative outro modo de navegação antes de desativar este.')
                    : null,
                value: settings.horizontalSwipeEnabled,
                onChanged: !settings.canDisableHorizontalSwipe
                    ? null
                    : notifier.setHorizontalSwipeEnabled,
              ),
              const SizedBox(height: 10),
              _ToggleSettingCard(
                icon: Icons.swap_vert_rounded,
                title:
                    l10n?.readerVerticalScrollTitle ??
                    'Rolagem vertical contínua',
                subtitle:
                    l10n?.readerVerticalScrollSubtitle ??
                    'Role livremente para cima e para baixo entre as páginas.',
                lockedHint: !settings.canDisableVerticalScroll
                    ? (l10n?.readerNavigationKeepOneActiveHint ??
                          'Ative outro modo de navegação antes de desativar este.')
                    : null,
                value: settings.verticalScrollEnabled,
                onChanged: !settings.canDisableVerticalScroll
                    ? null
                    : notifier.setVerticalScrollEnabled,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.touch_app_rounded,
                    size: 18,
                    color: AppColors.title,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n?.readerTapNavigationTitle ??
                          'Toque na tela para trocar de página',
                      style: const TextStyle(
                        color: AppColors.title,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _TapModeOptionCard(
                mode: PdfPageTapMode.disabled,
                selected: settings.tapNavigationMode == PdfPageTapMode.disabled,
                enabled: settings.canDisableTapNavigation,
                title: l10n?.readerTapNavigationDisabled ?? 'Desativado',
                subtitle: settings.canDisableTapNavigation
                    ? (l10n?.readerTapNavigationDisabledSubtitle ??
                          'Tocar na partitura não muda de página.')
                    : (l10n?.readerTapDisableRequiresGestureHint ??
                          'Ative o deslize horizontal ou a rolagem vertical para desativar o toque.'),
                onTap: settings.canDisableTapNavigation
                    ? () =>
                          notifier.setTapNavigationMode(PdfPageTapMode.disabled)
                    : null,
              ),
              const SizedBox(height: 8),
              _TapModeOptionCard(
                mode: PdfPageTapMode.quarters,
                selected: settings.tapNavigationMode == PdfPageTapMode.quarters,
                title:
                    l10n?.readerTapNavigationQuarters ??
                    'Bordas laterais (25% / 25%)',
                subtitle:
                    l10n?.readerTapNavigationQuartersSubtitle ??
                    '25% esquerda volta · 50% centro neutro · 25% direita avança.',
                diagram: const _TapZoneDiagram.quarters(),
                onTap: () =>
                    notifier.setTapNavigationMode(PdfPageTapMode.quarters),
              ),
              const SizedBox(height: 8),
              _TapModeOptionCard(
                mode: PdfPageTapMode.halves,
                selected: settings.tapNavigationMode == PdfPageTapMode.halves,
                title:
                    l10n?.readerTapNavigationHalves ??
                    'Metades da tela (50% / 50%)',
                subtitle:
                    l10n?.readerTapNavigationHalvesSubtitle ??
                    '50% esquerda volta · 50% direita avança.',
                diagram: const _TapZoneDiagram.halves(),
                onTap: () =>
                    notifier.setTapNavigationMode(PdfPageTapMode.halves),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleSettingCard extends StatelessWidget {
  const _ToggleSettingCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.lockedHint,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? lockedHint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: value
              ? AppColors.gold.withValues(alpha: 0.75)
              : AppColors.title.withValues(alpha: 0.14),
          width: value ? 1.3 : 1,
        ),
      ),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        secondary: Icon(icon, color: AppColors.title),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.title,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              style: TextStyle(
                color: AppColors.title.withValues(alpha: 0.72),
                fontSize: 12.5,
              ),
            ),
            if (lockedHint != null) ...[
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.title.withValues(alpha: 0.65),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      lockedHint!,
                      style: TextStyle(
                        color: AppColors.title.withValues(alpha: 0.65),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        activeThumbColor: AppColors.card,
        activeTrackColor: AppColors.title,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _TapModeOptionCard extends StatelessWidget {
  const _TapModeOptionCard({
    required this.mode,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
    this.diagram,
  });

  final PdfPageTapMode mode;
  final bool selected;
  final bool enabled;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? diagram;

  @override
  Widget build(BuildContext context) {
    final textAlpha = enabled ? 1.0 : 0.48;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: Material(
        color: selected
            ? AppColors.title.withValues(alpha: 0.08)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected
                ? AppColors.title
                : AppColors.title.withValues(alpha: 0.14),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: selected
                          ? AppColors.title
                          : AppColors.title.withValues(
                              alpha: enabled ? 0.45 : 0.25,
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: AppColors.title.withValues(
                                alpha: textAlpha,
                              ),
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: AppColors.title.withValues(
                                alpha: enabled ? 0.72 : 0.52,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (diagram != null) ...[
                  const SizedBox(height: 10),
                  diagram!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TapZoneDiagram extends StatelessWidget {
  const _TapZoneDiagram.quarters() : _isQuarters = true;

  const _TapZoneDiagram.halves() : _isQuarters = false;

  final bool _isQuarters;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 24,
        child: Row(
          children: _isQuarters
              ? [
                  _zone(
                    flex: 1,
                    label: '25%',
                    active: true,
                    leadingIcon: Icons.chevron_left_rounded,
                  ),
                  _zone(flex: 2, label: '50%', active: false),
                  _zone(
                    flex: 1,
                    label: '25%',
                    active: true,
                    trailingIcon: Icons.chevron_right_rounded,
                  ),
                ]
              : [
                  _zone(
                    flex: 1,
                    label: '50%',
                    active: true,
                    leadingIcon: Icons.chevron_left_rounded,
                  ),
                  Container(width: 1, color: AppColors.card),
                  _zone(
                    flex: 1,
                    label: '50%',
                    active: true,
                    trailingIcon: Icons.chevron_right_rounded,
                  ),
                ],
        ),
      ),
    );
  }

  Widget _zone({
    required int flex,
    required String label,
    required bool active,
    IconData? leadingIcon,
    IconData? trailingIcon,
  }) {
    final foreground = active
        ? AppColors.textLight
        : AppColors.title.withValues(alpha: 0.65);

    return Expanded(
      flex: flex,
      child: ColoredBox(
        color: active
            ? AppColors.title.withValues(alpha: 0.85)
            : AppColors.title.withValues(alpha: 0.12),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null)
                Icon(leadingIcon, size: 15, color: foreground),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (trailingIcon != null)
                Icon(trailingIcon, size: 15, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}
