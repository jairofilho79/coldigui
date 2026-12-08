import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/louvor_search_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/catalog_filter_options.dart';
import '../../domain/utils/catalog_filter_helpers.dart';

/// Lista limpa das coleções raiz (S1): cada linha permite marcar a coleção
/// inteira ou entrar na subtela deslizante de seções/subtags.
class FilterTagsOverviewSection extends StatelessWidget {
  const FilterTagsOverviewSection({
    super.key,
    required this.options,
    required this.selectedTags,
    required this.onToggleCollectionRoot,
    required this.onOpenCollection,
  });

  final CatalogFilterOptions options;
  final Set<String> selectedTags;
  final ValueChanged<String> onToggleCollectionRoot;
  final ValueChanged<String> onOpenCollection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final collections = buildTagCollections(
      options: options,
      selectedTags: selectedTags,
    );
    if (collections.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.filtersTagsCollectionsTitle, style: AppTypography.headline),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.title.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.title.withValues(alpha: 0.16),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < collections.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.title.withValues(alpha: 0.12),
                  ),
                _CollectionRow(
                  group: collections[i],
                  rootSelected: selectedTags.contains(collections[i].rootTag),
                  onToggleRoot: () =>
                      onToggleCollectionRoot(collections[i].rootTag),
                  onOpen: collections[i].hasSubtags
                      ? () => onOpenCollection(collections[i].rootTag)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CollectionRow extends StatelessWidget {
  const _CollectionRow({
    required this.group,
    required this.rootSelected,
    required this.onToggleRoot,
    required this.onOpen,
  });

  final TagCollectionGroup group;
  final bool rootSelected;
  final VoidCallback onToggleRoot;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasSelectedSubtags = group.selectedSubtagCount > 0;
    final wholeSelected = rootSelected && !hasSelectedSubtags;
    final anySelected = wholeSelected || hasSelectedSubtags;

    final statusIcon = wholeSelected
        ? Icons.check_circle
        : hasSelectedSubtags
        ? Icons.indeterminate_check_box
        : Icons.radio_button_unchecked;

    return Material(
      color: anySelected
          ? AppColors.gold.withValues(alpha: 0.16)
          : Colors.transparent,
      child: InkWell(
        onTap: onOpen ?? onToggleRoot,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  selected: wholeSelected,
                  label: group.rootTag,
                  child: InkResponse(
                    onTap: onToggleRoot,
                    radius: 20,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        statusIcon,
                        size: 22,
                        color: anySelected
                            ? AppColors.title
                            : AppColors.title.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        group.rootTag,
                        style: AppTypography.body.copyWith(
                          fontWeight: anySelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      if (group.count > 0 || hasSelectedSubtags)
                        Text(
                          [
                            if (group.count > 0) '${group.count}',
                            if (hasSelectedSubtags)
                              l10n.filtersActiveSelected(
                                group.selectedSubtagCount,
                              ),
                          ].join(' · '),
                          style: AppTypography.hint().copyWith(fontSize: 11.5),
                        ),
                    ],
                  ),
                ),
                if (onOpen != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: hasSelectedSubtags
                          ? AppColors.gold.withValues(alpha: 0.3)
                          : AppColors.title.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.filtersTagsSubtagsCount(group.subtags.length),
                          style: AppTypography.label.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.title,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Subtela deslizante (S1) com busca local e lista de seções de uma coleção.
class FilterTagDrillDownView extends StatefulWidget {
  const FilterTagDrillDownView({
    super.key,
    required this.group,
    required this.selectedTags,
    required this.onToggleCollectionRoot,
    required this.onToggleTag,
  });

  final TagCollectionGroup group;
  final Set<String> selectedTags;
  final VoidCallback onToggleCollectionRoot;
  final ValueChanged<String> onToggleTag;

  @override
  State<FilterTagDrillDownView> createState() => _FilterTagDrillDownViewState();
}

class _FilterTagDrillDownViewState extends State<FilterTagDrillDownView> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final normalized = LouvorSearchTokens.normalize(_query.trim());
    final visibleSubtags = normalized.isEmpty
        ? widget.group.subtags
        : [
            for (final sub in widget.group.subtags)
              if (LouvorSearchTokens.normalize(sub.label).contains(normalized))
                sub,
          ];

    final rootSelected = widget.selectedTags.contains(widget.group.rootTag);
    final wholeSelected =
        rootSelected && widget.group.selectedSubtagCount == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.group.subtags.length > 5) ...[
          _LocalSearchField(
            controller: _searchController,
            hintText: l10n.filtersTagsFilterSectionsHint(widget.group.rootTag),
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: 10),
        ],
        if (normalized.isEmpty) ...[
          Material(
            color: wholeSelected
                ? AppColors.gold.withValues(alpha: 0.25)
                : AppColors.title.withValues(alpha: 0.04),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: wholeSelected
                    ? AppColors.gold
                    : AppColors.title.withValues(alpha: 0.22),
                width: wholeSelected ? 2 : 1.2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onToggleCollectionRoot,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      wholeSelected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: AppColors.title,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.filtersTagsAllInCollection(widget.group.count),
                        style: AppTypography.label.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (visibleSubtags.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              l10n.filtersSearchNoResults(_query.trim()),
              style: AppTypography.hint(),
              textAlign: TextAlign.center,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final sub in visibleSubtags)
                () {
                  final selected = widget.selectedTags.contains(sub.fullTag);
                  return FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(sub.label)),
                        if (sub.count > 0) ...[
                          const SizedBox(width: 5),
                          Text(
                            '${sub.count}',
                            style: AppTypography.label.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.title.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ],
                    ),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.gold.withValues(alpha: 0.32),
                    backgroundColor: wholeSelected
                        ? AppColors.gold.withValues(alpha: 0.1)
                        : AppColors.card,
                    side: BorderSide(
                      color: selected || wholeSelected
                          ? AppColors.gold
                          : AppColors.title.withValues(alpha: 0.6),
                      width: selected ? 2 : 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: (_) => widget.onToggleTag(sub.fullTag),
                  );
                }(),
            ],
          ),
      ],
    );
  }
}

class _LocalSearchField extends StatelessWidget {
  const _LocalSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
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
              controller: controller,
              style: AppTypography.input,
              maxLines: 1,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: AppTypography.inputHint(),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: onChanged,
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              tooltip: l10n.searchClear,
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 18, color: AppColors.title),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
        ],
      ),
    );
  }
}
