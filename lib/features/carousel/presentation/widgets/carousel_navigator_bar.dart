import 'package:coldigui/features/carousel/domain/entities/carousel_item.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_bar_action_button.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_louvor_chip.dart';
import 'package:coldigui/features/carousel/presentation/widgets/chip_parts/chip_nav_zone.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';

/// Barra da lista ativa: chip-carrossel unificado (toque abre a Lista) + grupo
/// «louvor» opcional à direita (`Abrir` em telas `>= 700 px` e/ou `Material`).
///
/// Embutida em `CarouselBarShell` no shell (`CarouselChips`), em toda rota.
///
/// [onChipTap] — abre o Bottom Sheet da Lista (fallback para [onOpenSelection]);
/// permanece ativo mesmo durante [loading] (D2/D6).
///
/// [onOpen] — abrir o item focado (leitor ou player); omitido no mobile e no
/// leitor.
///
/// [swapMaterial] — `CarouselSwapMaterialButton`, omitido quando o louvor não
/// tem alternativa. Sem [onOpen] e sem [swapMaterial], o grupo «louvor» não
/// é desenhado.
///
/// [showLabels] — legendas sob os ícones (barra ≥ `carouselBarLabelsMinWidth`).
class CarouselNavigatorBar extends StatelessWidget {
  const CarouselNavigatorBar({
    required this.item,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onOpenSelection,
    this.showLabels = true,
    this.compactNavZones = false,
    this.chipVariant = CarouselLouvorChipVariant.topBar,
    this.currentIndex,
    this.totalCount,
    this.listName,
    this.showListName = false,
    this.isLive = false,
    this.onPrevious,
    this.onNext,
    this.onChipTap,
    this.onOpen,
    this.swapMaterial,
    this.loading = false,
    this.onAdd,
    this.isAdded = false,
    super.key,
  });

  final CarouselItem item;
  final CarouselLouvorChipVariant chipVariant;
  final bool canGoPrevious;
  final bool canGoNext;
  final bool showLabels;
  final bool compactNavZones;
  final int? currentIndex;
  final int? totalCount;
  final String? listName;
  final bool showListName;
  final bool isLive;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// Propagado para [CarouselLouvorChip.onTap]; se nulo, usa [onOpenSelection].
  final VoidCallback? onChipTap;

  /// Ação «Abrir» do item focado — omitida (`null`) quando indisponível.
  ///
  /// No shell abre `/leitor` em `>= 700 px`; ausente no mobile e no leitor.
  final VoidCallback? onOpen;

  /// Botão «Material» (trocar material). Omitido se o louvor não tem
  /// alternativa.
  final Widget? swapMaterial;

  /// Abre modal com louvores da seleção atual.
  final VoidCallback onOpenSelection;

  /// Desabilita setas/abrir/adicionar; abrir a Lista via chip permanece habilitado.
  final bool loading;

  /// Adicionar item à lista ativa quando não estiver nela.
  final VoidCallback? onAdd;
  final bool isAdded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasLouvorGroup = onOpen != null || swapMaterial != null;
    final navZoneWidth = compactNavZones
        ? chipNavZoneWidthCompact
        : chipNavZoneWidthExpanded;
    final navIconSize = compactNavZones
        ? chipNavIconSizeCompact
        : chipNavIconSizeExpanded;

    return Row(
      children: [
        Expanded(
          child: CarouselLouvorChip(
            item: item,
            variant: chipVariant,
            showNavArrows: true,
            navZoneWidth: navZoneWidth,
            navIconSize: navIconSize,
            swipeDisabled: loading,
            canGoPrevious: canGoPrevious,
            canGoNext: canGoNext,
            currentIndex: currentIndex,
            totalCount: totalCount,
            listName: listName,
            showListName: showListName,
            isLive: isLive,
            onPrevious: loading ? null : onPrevious,
            onNext: loading ? null : onNext,
            onTap: onChipTap ?? onOpenSelection,
            onAdd: loading ? null : onAdd,
            isAdded: isAdded,
          ),
        ),
        if (hasLouvorGroup) ...[
          const SizedBox(width: 6),
          CarouselBarActionGroup(
            tint: CarouselBarActionGroup.louvorTint,
            children: [
              if (onOpen != null)
                CarouselBarActionButton(
                  icon: Icons.file_open_outlined,
                  label: l10n?.carouselOpen ?? 'Abrir',
                  showLabel: showLabels,
                  onPressed: loading ? null : onOpen,
                ),
              ?swapMaterial,
            ],
          ),
        ],
      ],
    );
  }
}
