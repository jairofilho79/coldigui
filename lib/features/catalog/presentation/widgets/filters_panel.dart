import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/domain/utils/catalog_tag_hierarchy.dart';
import 'package:coldigui/features/catalog/domain/utils/praise_tag_tone.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filter_options_provider.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filters_sheet.dart';
import 'package:coldigui/features/catalog/presentation/widgets/praise_tag_pill.dart';
import 'package:coldigui/features/coldigom/presentation/providers/coldigom_catalog_providers.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// Notifier para override programático de estado do painel de filtros
/// (mantido para compatibilidade com o controlador de tutoriais).
class FiltersPanelExpandedNotifier extends Notifier<bool?> {
  @override
  bool? build() => null;

  void set(bool? value) => state = value;
}

/// Override programático para o painel de filtros (ex.: tutoriais).
final filtersPanelExpandedOverrideProvider =
    NotifierProvider<FiltersPanelExpandedNotifier, bool?>(
      FiltersPanelExpandedNotifier.new,
    );

/// Barra compacta de filtros + pílulas removíveis dos filtros ativos.
///
/// Substitui o antigo accordion gigante inline:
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
    this.libraryModeActive = false,
    this.onToggleLibraryMode,
  });

  /// Mantido por compatibilidade de assinatura; com a barra compacta, filtros
  /// salvos já ficam visíveis como pílulas removíveis sem bloquear a tela.
  final bool initiallyExpanded;

  /// Quando [onToggleLibraryMode] é fornecido, exibe o chip «Biblioteca» na
  /// extremidade esquerda da barra de filtros.
  final bool libraryModeActive;
  final VoidCallback? onToggleLibraryMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(catalogFiltersProvider);
    final notifier = ref.read(catalogFiltersProvider.notifier);
    final activeCount = filters.activeCount;

    void openSheet([CatalogFilterFocusSection? section]) {
      showCatalogFiltersSheet(context, initialSection: section);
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
        ? const <
            ({
              String label,
              String? toneSource,
              bool excluded,
              VoidCallback onRemove,
            })
          >[]
        : _buildActivePillsFor(ref, l10n, filters, notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (onToggleLibraryMode != null) ...[
                SpotlightGuideTarget(
                  id: 'home-library-chip',
                  child: _LibraryModeTogglePill(
                    label: l10n.libraryTitle,
                    active: libraryModeActive,
                    onPressed: onToggleLibraryMode!,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              SpotlightGuideTarget(
                id: 'home-filter-chip-sample',
                child: primaryButton,
              ),
              const SizedBox(width: 8),
              _DimensionQuickPill(
                label: l10n.coldigomFilterTonality,
                count: filters.tonalityActiveCount,
                onPressed: () => openSheet(CatalogFilterFocusSection.tonality),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterTags,
                count: filters.tagActiveCount,
                onPressed: () => openSheet(CatalogFilterFocusSection.tags),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterMaterials,
                count: filters.materialKindActiveCount,
                onPressed: () => openSheet(CatalogFilterFocusSection.materials),
              ),
              const SizedBox(width: 6),
              _DimensionQuickPill(
                label: l10n.coldigomFilterRhythm,
                count: filters.rhythmActiveCount,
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
                  toneSource: pill.toneSource,
                  excluded: pill.excluded,
                  removeTooltip: pill.excluded
                      ? l10n.filtersRemoveExcludedChipTooltip(pill.label)
                      : l10n.filtersRemoveChipTooltip(pill.label),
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

  List<
    ({String label, String? toneSource, bool excluded, VoidCallback onRemove})
  >
  _buildActivePillsFor(
    WidgetRef ref,
    AppLocalizations l10n,
    CatalogFilterState filters,
    CatalogFiltersNotifier notifier,
  ) {
    final needsKindLabels =
        filters.materialKindIds.isNotEmpty ||
        filters.excludedMaterialKindIds.isNotEmpty;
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
      onRemoveTonality: (v, {required exclude}) =>
          notifier.toggleTonality(v, exclude: exclude),
      onRemoveRhythm: (v, {required exclude}) =>
          notifier.toggleRhythm(v, exclude: exclude),
      onRemoveTag: (v, {required exclude}) =>
          notifier.toggleTag(v, exclude: exclude),
      onRemoveMaterialKind: (v, {required exclude}) =>
          notifier.toggleMaterialKind(v, exclude: exclude),
    );
  }

  List<
    ({String label, String? toneSource, bool excluded, VoidCallback onRemove})
  >
  _buildActivePills({
    required AppLocalizations l10n,
    required CatalogFilterState filters,
    required Map<String, String> kindLabels,
    required String? Function(String id) taxonomyKindName,
    required void Function(String value, {required bool exclude})
    onRemoveTonality,
    required void Function(String value, {required bool exclude})
    onRemoveRhythm,
    required void Function(String value, {required bool exclude}) onRemoveTag,
    required void Function(String value, {required bool exclude})
    onRemoveMaterialKind,
  }) {
    final pills =
        <
          ({
            String label,
            String? toneSource,
            bool excluded,
            VoidCallback onRemove,
          })
        >[];

    void addDimensionPills({
      required Set<String> tonalities,
      required Set<String> tags,
      required Set<String> materialIds,
      required Set<String> rhythms,
      required bool excluded,
    }) {
      for (final tone in tonalities.toList()..sort()) {
        pills.add((
          label: '${l10n.coldigomFilterTonality}: $tone',
          toneSource: null,
          excluded: excluded,
          onRemove: () => onRemoveTonality(tone, exclude: excluded),
        ));
      }
      for (final tag in catalogTagsRefined(tags).toList()..sort()) {
        pills.add((
          label: tag,
          toneSource: tag,
          excluded: excluded,
          onRemove: () => onRemoveTag(tag, exclude: excluded),
        ));
      }
      for (final id in materialIds.toList()..sort()) {
        final label = kindLabels[id] ?? taxonomyKindName(id) ?? id;
        pills.add((
          label: label,
          toneSource: null,
          excluded: excluded,
          onRemove: () => onRemoveMaterialKind(id, exclude: excluded),
        ));
      }
      for (final rhythm in rhythms.toList()..sort()) {
        pills.add((
          label: '${l10n.coldigomFilterRhythm}: $rhythm',
          toneSource: null,
          excluded: excluded,
          onRemove: () => onRemoveRhythm(rhythm, exclude: excluded),
        ));
      }
    }

    addDimensionPills(
      tonalities: filters.tonalities,
      tags: filters.tags,
      materialIds: filters.materialKindIds,
      rhythms: filters.rhythms,
      excluded: false,
    );
    addDimensionPills(
      tonalities: filters.excludedTonalities,
      tags: filters.excludedTags,
      materialIds: filters.excludedMaterialKindIds,
      rhythms: filters.excludedRhythms,
      excluded: true,
    );

    return pills;
  }
}

class _LibraryModeTogglePill extends StatelessWidget {
  const _LibraryModeTogglePill({
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: active,
      selected: active,
      label: label,
      child: Material(
        color: active ? AppColors.title : AppColors.btnBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: active
                ? AppColors.gold
                : AppColors.gold.withValues(alpha: 0.55),
            width: active ? 1.8 : 1,
          ),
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
                  Icons.library_books,
                  size: 16,
                  color: active ? AppColors.goldLight : AppColors.textLight,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.label.copyWith(
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: AppColors.textLight,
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
    required this.excluded,
    required this.removeTooltip,
    required this.onRemove,
    this.toneSource,
  });

  final String label;
  final bool excluded;
  final String removeTooltip;
  final VoidCallback onRemove;

  /// Tag de origem: pílulas de tag incluídas ganham a placa canônica sobre
  /// o scaffold vinho; `null` (demais dimensões) e o modo Ocultar mantêm o
  /// estilo atual intacto.
  final String? toneSource;

  @override
  Widget build(BuildContext context) {
    final bgColor = excluded ? AppColors.filterExcludeBg : AppColors.title;
    final borderColor = excluded
        ? AppColors.filterExcludeBorder
        : AppColors.gold;
    final fgColor = excluded ? AppColors.filterExcludeFg : AppColors.textLight;
    // Colorido: o filete de ouro do L2 é a borda externa (sem duplicar).
    final colored =
        !excluded &&
        toneSource != null &&
        resolvePraiseTagTone(toneSource!) != PraiseTagTone.neutral;

    return PraiseTagPill(
      label: label,
      toneSource: toneSource,
      compact: true,
      onCreamBackground: false,
      excluded: excluded,
      borderRadius: 18,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          // Colorido: raio concêntrico ao filete L2 (18 − 2 − 1 = 15).
          borderRadius: BorderRadius.circular(colored ? 15 : 18),
          side: colored
              ? BorderSide.none
              : BorderSide(color: borderColor, width: 1.2),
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
                  if (excluded) ...[
                    const Icon(
                      Icons.visibility_off_outlined,
                      size: 14,
                      color: AppColors.filterExcludeFg,
                    ),
                    const SizedBox(width: 4),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontSize: 12,
                        color: fgColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.close,
                    size: 14,
                    color: excluded
                        ? AppColors.filterExcludeFg
                        : AppColors.placeholder,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

