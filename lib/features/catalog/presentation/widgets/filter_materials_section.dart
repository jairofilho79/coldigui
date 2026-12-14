import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/louvor_search_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/catalog_filter_options.dart';
import '../../domain/entities/material_kind_taxonomy.dart';
import '../../domain/usecases/build_material_kind_sections.dart';
import '../../domain/utils/catalog_filter_helpers.dart';
import '../../domain/utils/material_kind_selection.dart';
import 'material_kind_chips.dart';

/// Bloco compacto de «Materiais» na visão principal do sheet:
/// exibe os Materiais Favoritos do usuário (ou Mais usados como fallback) +
/// botão «Ver todos (N)» que abre a subtela com busca e classes recolhidas.
class FilterMaterialsOverviewSection extends StatelessWidget {
  const FilterMaterialsOverviewSection({
    super.key,
    required this.options,
    required this.counts,
    required this.taxonomy,
    required this.favoriteRank,
    required this.selectedIds,
    required this.onToggle,
    required this.onOpenAllMaterials,
    this.excludedIds = const {},
    this.onToggleExclude,
  });

  final List<CatalogKindOption> options;
  final Map<String, int> counts;
  final MaterialKindTaxonomy taxonomy;
  final Map<String, int> favoriteRank;
  final Set<String> selectedIds;
  final Set<String> excludedIds;
  final ValueChanged<String> onToggle;
  final ValueChanged<String>? onToggleExclude;
  final VoidCallback onOpenAllMaterials;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (options.isEmpty && selectedIds.isEmpty && excludedIds.isEmpty) {
      return const SizedBox.shrink();
    }

    final shortcuts = buildMaterialShortcutOptions(
      options: options,
      counts: counts,
      favoriteRank: favoriteRank,
    );
    final byId = {for (final o in options) o.id: o};

    // Garante que qualquer material já ativo (incluído ou ocultado) apareça
    // nos atalhos mesmo fora dos 6 favoritos/mais usados.
    final visibleIds = <String>{for (final item in shortcuts.items) item.id};
    final items = <CatalogKindOption>[...shortcuts.items];
    for (final id in {...selectedIds, ...excludedIds}) {
      if (visibleIds.add(id)) {
        items.add(
          byId[id] ??
              CatalogKindOption(id: id, name: taxonomy.kinds[id]?.name ?? id),
        );
      }
    }

    final totalCount = options.isNotEmpty ? options.length : items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.coldigomFilterMaterials,
                style: AppTypography.headline,
              ),
            ),
            TextButton.icon(
              onPressed: onOpenAllMaterials,
              icon: const Icon(Icons.chevron_right, size: 18),
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.title,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: AppTypography.label.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              label: Text(l10n.filtersMaterialsAllAction(totalCount)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(
              shortcuts.isFromFavorites
                  ? Icons.star_outline
                  : Icons.trending_up,
              size: 15,
              color: AppColors.title.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 5),
            Text(
              shortcuts.isFromFavorites
                  ? l10n.filtersMaterialsFavoritesTitle
                  : l10n.filtersMaterialsPopularTitle,
              style: AppTypography.label.copyWith(
                fontSize: 11.5,
                color: AppColors.title.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final option in items)
              MaterialKindChip(
                label: option.name,
                look: excludedIds.contains(option.id)
                    ? MaterialKindChipLook.excluded
                    : selectedIds.contains(option.id)
                    ? MaterialKindChipLook.selected
                    : MaterialKindChipLook.normal,
                onPressed: () => onToggle(option.id),
                onExcludeShortcut: onToggleExclude != null
                    ? () => onToggleExclude!(option.id)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// Subtela «Todos os materiais»: busca local instantânea + classes da
/// taxonomia como accordions recolhidos por padrão (auto-abrem quando têm
/// itens selecionados ou quando correspondem à busca).
class FilterAllMaterialsView extends StatefulWidget {
  const FilterAllMaterialsView({
    super.key,
    required this.options,
    required this.taxonomy,
    required this.selectedIds,
    required this.onToggle,
    this.excludedIds = const {},
    this.onToggleExclude,
  });

  final List<CatalogKindOption> options;
  final MaterialKindTaxonomy taxonomy;
  final Set<String> selectedIds;
  final Set<String> excludedIds;
  final ValueChanged<String> onToggle;
  final ValueChanged<String>? onToggleExclude;

  @override
  State<FilterAllMaterialsView> createState() => _FilterAllMaterialsViewState();
}

class _FilterAllMaterialsViewState extends State<FilterAllMaterialsView> {
  final _searchController = TextEditingController();
  String _query = '';
  final Map<String, bool> _expandedClasses = {};
  final Map<String, bool> _expandedFamilies = {};
  late MaterialKindSectionsView _sectionsView;

  @override
  void initState() {
    super.initState();
    _rebuildSections();
  }

  @override
  void didUpdateWidget(covariant FilterAllMaterialsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options != widget.options ||
        oldWidget.taxonomy != widget.taxonomy ||
        oldWidget.selectedIds != widget.selectedIds ||
        oldWidget.excludedIds != widget.excludedIds) {
      _rebuildSections();
    }
  }

  void _rebuildSections() {
    _sectionsView = buildMaterialKindSections(
      options: widget.options,
      taxonomy: widget.taxonomy,
      types: const {},
      selected: {...widget.selectedIds, ...widget.excludedIds},
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final view = _sectionsView;
    final flat = widget.taxonomy.classes.isEmpty;
    final normalized = LouvorSearchTokens.normalize(_query.trim());

    final filteredSections = <MaterialKindSection>[];
    for (final section in view.sections) {
      if (normalized.isEmpty) {
        filteredSections.add(section);
        continue;
      }
      final sectionLabel = section.label ?? l10n.materialKindOtherClass;
      final labelMatches = LouvorSearchTokens.normalize(
        sectionLabel,
      ).contains(normalized);
      if (labelMatches) {
        filteredSections.add(section);
        continue;
      }
      final matchingUnits = <MaterialKindUnit>[];
      var memberCount = 0;
      for (final unit in section.units) {
        switch (unit) {
          case MaterialKindSingleUnit(:final option):
            if (LouvorSearchTokens.normalize(option.name).contains(normalized)) {
              matchingUnits.add(unit);
              memberCount++;
            }
          case MaterialKindFamilyUnit(:final parent, :final children):
            final parentMatches = LouvorSearchTokens.normalize(
              parent.name,
            ).contains(normalized);
            final matchedKids = [
              for (final child in children)
                if (parentMatches ||
                    LouvorSearchTokens.normalize(
                      child.name,
                    ).contains(normalized))
                  child,
            ];
            if (parentMatches || matchedKids.isNotEmpty) {
              matchingUnits.add(
                MaterialKindFamilyUnit(
                  parent: parent,
                  children: parentMatches ? children : matchedKids,
                ),
              );
              memberCount +=
                  1 + (parentMatches ? children.length : matchedKids.length);
            }
        }
      }
      if (matchingUnits.isNotEmpty) {
        filteredSections.add(
          MaterialKindSection(
            classId: section.classId,
            label: section.label,
            count: memberCount,
            units: matchingUnits,
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.title.withValues(alpha: 0.25)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.search,
                size: 18,
                color: AppColors.title.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: AppTypography.input,
                  maxLines: 1,
                  decoration: InputDecoration(
                    hintText: l10n.filtersMaterialsSearchHint,
                    hintStyle: AppTypography.inputHint(),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              if (_query.isNotEmpty)
                IconButton(
                  tooltip: l10n.searchClear,
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: AppColors.title,
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filteredSections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              l10n.filtersSearchNoResults(_query.trim()),
              style: AppTypography.hint(),
              textAlign: TextAlign.center,
            ),
          )
        else if (flat)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final section in filteredSections)
                for (final unit in section.units)
                  ..._buildUnit(l10n, unit, forceExpandFamilies: normalized.isNotEmpty),
            ],
          )
        else
          Column(
            children: [
              for (var i = 0; i < filteredSections.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _buildClassAccordion(
                  l10n,
                  filteredSections[i],
                  searching: normalized.isNotEmpty,
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildClassAccordion(
    AppLocalizations l10n,
    MaterialKindSection section, {
    required bool searching,
  }) {
    final key = section.classId ?? '__other__';
    final selectedInSection = _countSelectedInSection(section);
    final expanded =
        searching || (_expandedClasses[key] ?? selectedInSection > 0);
    final label = section.label ?? l10n.materialKindOtherClass;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.title.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selectedInSection > 0
              ? AppColors.gold
              : AppColors.title.withValues(alpha: 0.16),
          width: selectedInSection > 0 ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() {
              _expandedClasses[key] = !expanded;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.label.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selectedInSection > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.filtersActiveSelected(selectedInSection),
                        style: AppTypography.label.copyWith(fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    l10n.filtersMaterialsOptionCount(section.count),
                    style: AppTypography.hint().copyWith(fontSize: 11.5),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 20,
                    color: AppColors.title,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final unit in section.units)
                    ..._buildUnit(l10n, unit, forceExpandFamilies: searching),
                ],
              ),
            ),
        ],
      ),
    );
  }

  int _countSelectedInSection(MaterialKindSection section) {
    var count = 0;
    bool isActive(String id) =>
        widget.selectedIds.contains(id) || widget.excludedIds.contains(id);
    for (final unit in section.units) {
      switch (unit) {
        case MaterialKindSingleUnit(:final option):
          if (isActive(option.id)) count++;
        case MaterialKindFamilyUnit(:final parent, :final children):
          if (isActive(parent.id)) count++;
          for (final child in children) {
            if (isActive(child.id)) count++;
          }
      }
    }
    return count;
  }

  List<Widget> _buildUnit(
    AppLocalizations l10n,
    MaterialKindUnit unit, {
    required bool forceExpandFamilies,
  }) {
    switch (unit) {
      case MaterialKindSingleUnit(:final option):
        return [_kindChip(option)];
      case MaterialKindFamilyUnit(:final parent, :final children):
        final childIds = [for (final c in children) c.id];
        final state = materialKindFamilyState(
          parent.id,
          childIds,
          widget.selectedIds,
        );
        final excludedState = materialKindFamilyState(
          parent.id,
          childIds,
          widget.excludedIds,
        );
        final parentExcluded = excludedState == MaterialKindFamilyState.selected;
        final hasExcludedChildren =
            excludedState == MaterialKindFamilyState.refined;
        final open =
            forceExpandFamilies ||
            (_expandedFamilies[parent.id] ??
                (state == MaterialKindFamilyState.refined ||
                    hasExcludedChildren));
        return [
          MaterialKindFamilyChip(
            label: parent.name,
            count: children.length,
            state: state,
            expanded: open,
            excluded: parentExcluded,
            hasExcludedChildren: hasExcludedChildren,
            onToggle: () => widget.onToggle(parent.id),
            onExcludeShortcut: widget.onToggleExclude != null
                ? () => widget.onToggleExclude!(parent.id)
                : null,
            onExpand: () => setState(() {
              _expandedFamilies[parent.id] = !open;
            }),
            expandTooltip: l10n.materialKindShowVariants(parent.name),
            bodyLabel: l10n.materialKindFamilyVariantsLabel(
              parent.name,
              children.length,
            ),
            refinedValue: l10n.materialKindFamilyRefinedValue,
          ),
          if (open)
            SizedBox(
              width: double.infinity,
              child: Container(
                margin: const EdgeInsets.only(left: 14, top: 2, bottom: 4),
                padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.gold, width: 2),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final child in children)
                      if (widget.excludedIds.contains(child.id))
                        MaterialKindChip(
                          label: child.name,
                          look: MaterialKindChipLook.excluded,
                          onPressed: () => widget.onToggle(child.id),
                          onExcludeShortcut: widget.onToggleExclude != null
                              ? () => widget.onToggleExclude!(child.id)
                              : null,
                        )
                      else if (state == MaterialKindFamilyState.selected)
                        MaterialKindChip(
                          label: child.name,
                          look: MaterialKindChipLook.included,
                          onPressed: () => widget.onToggle(child.id),
                          onExcludeShortcut: widget.onToggleExclude != null
                              ? () => widget.onToggleExclude!(child.id)
                              : null,
                        )
                      else
                        _kindChip(child),
                  ],
                ),
              ),
            ),
        ];
    }
  }

  Widget _kindChip(CatalogKindOption option) => MaterialKindChip(
    label: option.name,
    look: widget.excludedIds.contains(option.id)
        ? MaterialKindChipLook.excluded
        : widget.selectedIds.contains(option.id)
        ? MaterialKindChipLook.selected
        : MaterialKindChipLook.normal,
    onPressed: () => widget.onToggle(option.id),
    onExcludeShortcut: widget.onToggleExclude != null
        ? () => widget.onToggleExclude!(option.id)
        : null,
  );
}
