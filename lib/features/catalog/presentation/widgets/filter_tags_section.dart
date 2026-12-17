import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/louvor_search_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/catalog_filter_options.dart';
import '../../domain/utils/catalog_filter_helpers.dart';
import '../../domain/utils/praise_tag_tone.dart';
import 'filter_chip_gestures.dart';
import 'praise_tag_pill.dart';

/// Lista limpa das coleções raiz (S1): cada linha permite marcar a coleção
/// inteira ou entrar na subtela deslizante de seções/subtags.
class FilterTagsOverviewSection extends StatelessWidget {
  const FilterTagsOverviewSection({
    super.key,
    required this.options,
    required this.selectedTags,
    required this.onToggleCollectionRoot,
    required this.onOpenCollection,
    this.excludedTags = const {},
    this.onToggleCollectionRootExclude,
  });

  final CatalogFilterOptions options;
  final Set<String> selectedTags;
  final Set<String> excludedTags;
  final ValueChanged<String> onToggleCollectionRoot;
  final ValueChanged<String>? onToggleCollectionRootExclude;
  final ValueChanged<String> onOpenCollection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final collections = buildTagCollections(
      options: options,
      selectedTags: selectedTags,
      excludedTags: excludedTags,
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
                  rootExcluded: excludedTags.contains(collections[i].rootTag),
                  onToggleRoot: () =>
                      onToggleCollectionRoot(collections[i].rootTag),
                  onToggleRootExclude: onToggleCollectionRootExclude != null
                      ? () =>
                            onToggleCollectionRootExclude!(collections[i].rootTag)
                      : null,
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
    required this.rootExcluded,
    required this.onToggleRoot,
    required this.onToggleRootExclude,
    required this.onOpen,
  });

  final TagCollectionGroup group;
  final bool rootSelected;
  final bool rootExcluded;
  final VoidCallback onToggleRoot;
  final VoidCallback? onToggleRootExclude;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasSelectedSubtags = group.selectedSubtagCount > 0;
    final hasExcludedSubtags = group.excludedSubtagCount > 0;
    final wholeSelected = rootSelected && !hasSelectedSubtags;
    final wholeExcluded = rootExcluded && !hasExcludedSubtags;
    final anyIncluded = wholeSelected || hasSelectedSubtags;
    final anyExcluded = wholeExcluded || hasExcludedSubtags;
    final anyActive = anyIncluded || anyExcluded;

    final statusIcon = wholeExcluded
        ? Icons.visibility_off_outlined
        : wholeSelected
        ? Icons.check_circle
        : (hasSelectedSubtags || hasExcludedSubtags)
        ? Icons.indeterminate_check_box
        : Icons.radio_button_unchecked;

    final rowBg = wholeExcluded && !anyIncluded
        ? AppColors.filterExcludeBg.withValues(alpha: 0.14)
        : anyIncluded
        ? AppColors.gold.withValues(alpha: 0.16)
        : hasExcludedSubtags
        ? AppColors.filterExcludeBg.withValues(alpha: 0.1)
        : Colors.transparent;

    return FilterExcludeShortcutWrapper(
      onExcludeShortcut: onToggleRootExclude,
      child: Material(
        color: rowBg,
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
                          color: wholeExcluded
                              ? AppColors.filterExcludeBg
                              : anyActive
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
                        if (!wholeExcluded &&
                            resolvePraiseTagTone(group.rootTag) !=
                                PraiseTagTone.neutral) ...[
                          PraiseTagPill(
                            label: group.rootTag,
                            borderRadius: 999,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: praiseTagBorderColor(
                                    resolvePraiseTagTone(group.rootTag),
                                    onCreamBackground: true,
                                  )!.withValues(alpha: praiseTagBorderAlpha),
                                  width: 1.0,
                                ),
                              ),
                              child: Text(
                                group.rootTag,
                                style: AppTypography.body.copyWith(
                                  fontWeight: anyActive
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ] else
                          Text(
                            group.rootTag,
                            style: AppTypography.body.copyWith(
                              fontWeight: anyActive
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        if (group.count > 0 ||
                            hasSelectedSubtags ||
                            hasExcludedSubtags)
                          Text(
                            [
                              if (group.count > 0) '${group.count}',
                              if (hasSelectedSubtags)
                                l10n.filtersActiveSelected(
                                  group.selectedSubtagCount,
                                ),
                              if (hasExcludedSubtags)
                                l10n.filtersExcludedCount(
                                  group.excludedSubtagCount,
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
                            : hasExcludedSubtags
                            ? AppColors.filterExcludeBg.withValues(alpha: 0.18)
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
    this.excludedTags = const {},
    this.onToggleCollectionRootExclude,
    this.onToggleTagExclude,
  });

  final TagCollectionGroup group;
  final Set<String> selectedTags;
  final Set<String> excludedTags;
  final VoidCallback onToggleCollectionRoot;
  final VoidCallback? onToggleCollectionRootExclude;
  final ValueChanged<String> onToggleTag;
  final ValueChanged<String>? onToggleTagExclude;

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
    final rootExcluded = widget.excludedTags.contains(widget.group.rootTag);
    final wholeSelected =
        rootSelected && widget.group.selectedSubtagCount == 0;
    final wholeExcluded =
        rootExcluded && widget.group.excludedSubtagCount == 0;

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
          FilterExcludeShortcutWrapper(
            onExcludeShortcut: widget.onToggleCollectionRootExclude,
            child: Material(
              color: wholeExcluded
                  ? AppColors.filterExcludeBg
                  : wholeSelected
                  ? AppColors.title
                  : AppColors.title.withValues(alpha: 0.04),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: wholeExcluded
                      ? AppColors.filterExcludeBorder
                      : wholeSelected
                      ? AppColors.gold
                      : AppColors.title.withValues(alpha: 0.22),
                  width: wholeSelected || wholeExcluded ? 2 : 1.2,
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
                        wholeExcluded
                            ? Icons.visibility_off_outlined
                            : wholeSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: wholeExcluded
                            ? AppColors.filterExcludeFg
                            : wholeSelected
                            ? AppColors.card
                            : AppColors.title,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.filtersTagsAllInCollection(widget.group.count),
                          style: AppTypography.label.copyWith(
                            fontWeight: FontWeight.w700,
                            color: wholeExcluded
                                ? AppColors.filterExcludeFg
                                : wholeSelected
                                ? AppColors.card
                                : AppColors.title,
                          ),
                        ),
                      ),
                    ],
                  ),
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
            runSpacing: 12,
            children: [
              for (final sub in visibleSubtags)
                () {
                  final selected = widget.selectedTags.contains(sub.fullTag);
                  final excluded = widget.excludedTags.contains(sub.fullTag);
                  final textColor = excluded
                      ? AppColors.filterExcludeFg
                      : selected
                      ? AppColors.card
                      : AppColors.title;
                  final countColor = excluded
                      ? AppColors.filterExcludeFg.withValues(alpha: 0.85)
                      : selected
                      ? AppColors.card.withValues(alpha: 0.85)
                      : AppColors.title.withValues(alpha: 0.65);

                  final tone = resolvePraiseTagTone(sub.fullTag);
                  final colored = tone != PraiseTagTone.neutral;
                  final coloredBorder = colored
                      ? praiseTagBorderColor(
                          tone,
                          onCreamBackground: true,
                        )!.withValues(
                          alpha: selected || wholeSelected
                              ? 0.95
                              : praiseTagBorderAlpha,
                        )
                      : null;
                  return FilterExcludeShortcutWrapper(
                    onExcludeShortcut: widget.onToggleTagExclude != null
                        ? () => widget.onToggleTagExclude!(sub.fullTag)
                        : null,
                    child: PraiseTagPill(
                      label: sub.fullTag,
                      compact: true,
                      excluded: excluded,
                      borderRadius: 20,
                      child: FilterChip(
                        label: Row(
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
                            Flexible(
                              child: Text(
                                sub.label,
                                style: TextStyle(color: textColor),
                              ),
                            ),
                            if (sub.count > 0) ...[
                              const SizedBox(width: 5),
                              Text(
                                '${sub.count}',
                                style: AppTypography.label.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: countColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: AppColors.title,
                        backgroundColor: excluded
                            ? AppColors.filterExcludeBg
                            : wholeSelected && !colored
                            ? AppColors.gold.withValues(alpha: 0.1)
                            : AppColors.card,
                        side: BorderSide(
                          color: excluded
                              ? AppColors.filterExcludeBorder
                              : coloredBorder ??
                                    (selected || wholeSelected
                                        ? AppColors.gold
                                        : AppColors.title.withValues(
                                            alpha: 0.6,
                                          )),
                          width: selected || excluded
                              ? 2
                              : colored
                              ? 1.0
                              : 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        onSelected: (_) => widget.onToggleTag(sub.fullTag),
                      ),
                    ),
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
