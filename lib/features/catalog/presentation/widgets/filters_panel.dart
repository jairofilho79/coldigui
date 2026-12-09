import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/domain/utils/catalog_tag_hierarchy.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filter_options_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filters_sheet.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// Notifier para override programático de estado do painel de filtros
/// (mantido para compatibilidade com o controlador de tutoriais).
class FiltersPanelExpandedNotifier extends Notifier<bool?> {
  FiltersPanelExpandedNotifier(this.scope);

  final CatalogFilterScope scope;

  @override
  bool? build() => null;

  void set(bool? value) => state = value;
}

/// Override programático para o painel de filtros (ex.: tutoriais).
final filtersPanelExpandedOverrideProvider =
    NotifierProvider.family<
      FiltersPanelExpandedNotifier,
      bool?,
      CatalogFilterScope
    >(FiltersPanelExpandedNotifier.new);

/// Barra compacta de filtros + pílulas removíveis dos filtros ativos.
///
/// Substitui o antigo accordion gigante inline na Home e na /biblioteca:
/// - Linha 1: botão principal «Filtros» (com contagem quando há ativos) +
///   atalhos diretos (`Tom`, `Tags`, `Materiais`, `Ritmo`) que abrem o
///   [CatalogFiltersSheet] (Bottom Sheet no smartphone, Dialog no tablet/iPad)
///   já focado na dimensão escolhida.
/// - Linha 2 (somente quando há filtros ativos): pílulas individuais com
///   remoção em 1 toque + botão «Limpar filtros».
class FiltersPanel extends ConsumerWidget {
  const FiltersPanel({
    super.key,
    this.initiallyExpanded = false,
    this.scope = CatalogFilterScope.home,
  });

  /// Mantido por compatibilidade de assinatura; com a barra compacta, filtros
  /// salvos já ficam visíveis como pílulas removíveis sem bloquear a tela.
  final bool initiallyExpanded;

  /// Escopo de filtros associado à tela (página inicial ou biblioteca).
  final CatalogFilterScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(catalogFiltersProviderFor(scope));
    final notifier = ref.read(catalogFiltersProviderFor(scope).notifier);
    final activeCount = filters.activeCount;

    void openSheet([CatalogFilterFocusSection? section]) {
      showCatalogFiltersSheet(context, scope: scope, initialSection: section);
    }

    final primaryButton = _FiltersTriggerPill(
      label: activeCount > 0
          ? l10n.filtersActiveCount(activeCount)
          : l10n.filtersTitle,
      active: activeCount > 0,
      tooltip: l10n.filtersOpenSheetTooltip,
      onPressed: () => openSheet(),
    );

    final activePills = activeCount == 0
        ? const <({String label, VoidCallback onRemove})>[]
        : _buildActivePillsFor(ref, l10n, filters, notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (scope == CatalogFilterScope.home)
                SpotlightGuideTarget(
                  id: 'home-filter-chip-sample',
                  child: primaryButton,
                )
              else
                primaryButton,
              const SizedBox(width: 8),
              _DimensionQuickPill(
                label: l10n.coldigomFilterTonality,
                count: filters.tonalities.length,
                onPressed: () => openSheet(CatalogFilterFocusSection.tonality),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterTags,
                count: filters.tags.length,
                onPressed: () => openSheet(CatalogFilterFocusSection.tags),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterMaterials,
                count: filters.materialKindIds.length,
                onPressed: () => openSheet(CatalogFilterFocusSection.materials),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterRhythm,
                count: filters.rhythms.length,
                onPressed: () => openSheet(CatalogFilterFocusSection.rhythm),
              ),
            ],
          ),
        ),
        if (activeCount > 0) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final pill in activePills)
                _ActiveFilterPill(
                  label: pill.label,
                  removeTooltip: l10n.filtersRemoveChipTooltip(pill.label),
                  onRemove: pill.onRemove,
                ),
              SpotlightGuideTarget(
                id: 'filters-clear-action',
                child: OutlinedButton(
                  onPressed: notifier.clear,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textLight,
                    side: const BorderSide(color: AppColors.gold, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 30),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: AppTypography.label.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  child: Text(l10n.filtersClear),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  List<({String label, VoidCallback onRemove})> _buildActivePillsFor(
    WidgetRef ref,
    AppLocalizations l10n,
    CatalogFilterState filters,
    CatalogFiltersNotifier notifier,
  ) {
    final needsKindLabels = filters.materialKindIds.isNotEmpty;
    final kindLabels = needsKindLabels
        ? {
            for (final option in ref.watch(catalogFilterOptionsProvider).materialKinds)
              option.id: option.name,
          }
        : const <String, String>{};
    final taxonomy = needsKindLabels
        ? ref.watch(coldigomKindTaxonomyProvider)
        : null;
    return _buildActivePills(
      l10n: l10n,
      filters: filters,
      kindLabels: kindLabels,
      taxonomyKindName: (id) => taxonomy?.kinds[id]?.name,
      onRemoveTonality: notifier.toggleTonality,
      onRemoveRhythm: notifier.toggleRhythm,
      onRemoveTag: notifier.toggleTag,
      onRemoveMaterialKind: notifier.toggleMaterialKind,
    );
  }

  List<({String label, VoidCallback onRemove})> _buildActivePills({
    required AppLocalizations l10n,
    required CatalogFilterState filters,
    required Map<String, String> kindLabels,
    required String? Function(String id) taxonomyKindName,
    required ValueChanged<String> onRemoveTonality,
    required ValueChanged<String> onRemoveRhythm,
    required ValueChanged<String> onRemoveTag,
    required ValueChanged<String> onRemoveMaterialKind,
  }) {
    final pills = <({String label, VoidCallback onRemove})>[];

    final sortedTones = filters.tonalities.toList()..sort();
    for (final tone in sortedTones) {
      pills.add((
        label: '${l10n.coldigomFilterTonality}: $tone',
        onRemove: () => onRemoveTonality(tone),
      ));
    }

    final sortedTags = catalogTagsRefined(filters.tags).toList()..sort();
    for (final tag in sortedTags) {
      pills.add((label: tag, onRemove: () => onRemoveTag(tag)));
    }

    final sortedKinds = filters.materialKindIds.toList()..sort();
    for (final id in sortedKinds) {
      final label = kindLabels[id] ?? taxonomyKindName(id) ?? id;
      pills.add((label: label, onRemove: () => onRemoveMaterialKind(id)));
    }

    final sortedRhythms = filters.rhythms.toList()..sort();
    for (final rhythm in sortedRhythms) {
      pills.add((
        label: '${l10n.coldigomFilterRhythm}: $rhythm',
        onRemove: () => onRemoveRhythm(rhythm),
      ));
    }

    return pills;
  }
}

class _FiltersTriggerPill extends StatelessWidget {
  const _FiltersTriggerPill({
    required this.label,
    required this.active,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? AppColors.gold : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune,
                  size: 16,
                  color: active ? AppColors.background : AppColors.title,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: active ? AppColors.background : AppColors.title,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DimensionQuickPill extends StatelessWidget {
  const _DimensionQuickPill({
    required this.label,
    required this.count,
    required this.onPressed,
  });

  final String label;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hasActive = count > 0;
    return Material(
      color: hasActive
          ? AppColors.gold.withValues(alpha: 0.22)
          : AppColors.btnBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: hasActive
              ? AppColors.gold
              : AppColors.gold.withValues(alpha: 0.55),
          width: hasActive ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTypography.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: hasActive ? FontWeight.w700 : FontWeight.w600,
                  color: hasActive ? AppColors.placeholder : AppColors.textLight,
                ),
              ),
              if (hasActive) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: AppTypography.label.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.background,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterPill extends StatelessWidget {
  const _ActiveFilterPill({
    required this.label,
    required this.removeTooltip,
    required this.onRemove,
  });

  final String label;
  final String removeTooltip;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.gold.withValues(alpha: 0.22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.gold, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRemove,
        child: Tooltip(
          message: removeTooltip,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      fontSize: 12,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.close,
                  size: 14,
                  color: AppColors.placeholder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

