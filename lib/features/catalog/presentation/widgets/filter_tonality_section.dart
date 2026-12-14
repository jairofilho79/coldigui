import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/utils/catalog_filter_helpers.dart';
import 'filter_chip_gestures.dart';

/// Seção «Tom» no padrão T2: 7 notas-base musicais em 1 linha (`C D E F G A B`)
/// + bandeja dinâmica de variantes (`D`, `Dm`, `Db`, `D#`, `D#m`) ao tocar.
class FilterTonalitySection extends StatefulWidget {
  const FilterTonalitySection({
    super.key,
    required this.available,
    required this.counts,
    required this.selected,
    required this.onToggle,
    this.excluded = const {},
    this.onToggleExclude,
  });

  final List<String> available;
  final Map<String, int> counts;
  final Set<String> selected;
  final Set<String> excluded;
  final ValueChanged<String> onToggle;
  final ValueChanged<String>? onToggleExclude;

  @override
  State<FilterTonalitySection> createState() => _FilterTonalitySectionState();
}

class _FilterTonalitySectionState extends State<FilterTonalitySection> {
  String? _openBaseNote;

  @override
  void initState() {
    super.initState();
    _openBaseNote = _initialOpenNote();
  }

  String? _initialOpenNote() {
    for (final note in kMusicalBaseNotes) {
      if (widget.selected.any((tone) => musicalBaseNoteOf(tone) == note) ||
          widget.excluded.any((tone) => musicalBaseNoteOf(tone) == note)) {
        return note;
      }
    }
    return null;
  }

  void _toggleBaseNote(String note) {
    setState(() {
      _openBaseNote = _openBaseNote == note ? null : note;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final allActive = {...widget.selected, ...widget.excluded};
    final grouped = groupTonalitiesByBaseNote(
      widget.available,
      selected: allActive,
    );
    final openVariants = _openBaseNote == null
        ? const <String>[]
        : (grouped.byNote[_openBaseNote] ?? const <String>[]);

    // Tons ativos (incluídos ou ocultados) de outras notas continuam
    // facilmente removíveis logo abaixo.
    final otherSelected = [
      for (final tone in allActive)
        if (!openVariants.contains(tone) && !grouped.others.contains(tone)) tone,
    ]..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(l10n.coldigomFilterTonality, style: AppTypography.headline),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.filtersTonalityHint,
                style: AppTypography.hint().copyWith(fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < kMusicalBaseNotes.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _BaseNoteTile(
                  note: kMusicalBaseNotes[i],
                  variants: grouped.byNote[kMusicalBaseNotes[i]] ?? const [],
                  selectedTones: widget.selected,
                  excludedTones: widget.excluded,
                  isOpen: _openBaseNote == kMusicalBaseNotes[i],
                  onTap: () => _toggleBaseNote(kMusicalBaseNotes[i]),
                ),
              ),
            ],
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _openBaseNote != null && openVariants.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.title.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.filtersTonalityVariantsLabel(_openBaseNote!),
                          style: AppTypography.label.copyWith(
                            fontSize: 11.5,
                            color: AppColors.title.withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final tone in openVariants)
                              _ToneVariantChip(
                                tone: tone,
                                count: widget.counts[tone],
                                selected: widget.selected.contains(tone),
                                excluded: widget.excluded.contains(tone),
                                onTap: () => widget.onToggle(tone),
                                onExcludeShortcut: widget.onToggleExclude != null
                                    ? () => widget.onToggleExclude!(tone)
                                    : null,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (otherSelected.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tone in otherSelected)
                _ToneVariantChip(
                  tone: tone,
                  count: widget.counts[tone],
                  selected: widget.selected.contains(tone),
                  excluded: widget.excluded.contains(tone),
                  onTap: () => widget.onToggle(tone),
                  onExcludeShortcut: widget.onToggleExclude != null
                      ? () => widget.onToggleExclude!(tone)
                      : null,
                ),
            ],
          ),
        ],
        if (grouped.others.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final tone in grouped.others)
                _ToneVariantChip(
                  tone: tone,
                  count: widget.counts[tone],
                  selected: widget.selected.contains(tone),
                  excluded: widget.excluded.contains(tone),
                  onTap: () => widget.onToggle(tone),
                  onExcludeShortcut: widget.onToggleExclude != null
                      ? () => widget.onToggleExclude!(tone)
                      : null,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BaseNoteTile extends StatelessWidget {
  const _BaseNoteTile({
    required this.note,
    required this.variants,
    required this.selectedTones,
    required this.excludedTones,
    required this.isOpen,
    required this.onTap,
  });

  final String note;
  final List<String> variants;
  final Set<String> selectedTones;
  final Set<String> excludedTones;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = variants.isNotEmpty;
    final includedCount = variants.where(selectedTones.contains).length;
    final excludedCount = variants.where(excludedTones.contains).length;
    final hasActive = includedCount > 0 || excludedCount > 0;
    final onlyExcluded = excludedCount > 0 && includedCount == 0;

    final background = isOpen
        ? AppColors.title
        : hasActive
        ? (onlyExcluded
            ? AppColors.filterExcludeBg.withValues(alpha: 0.16)
            : AppColors.gold.withValues(alpha: 0.3))
        : enabled
        ? AppColors.card
        : AppColors.title.withValues(alpha: 0.05);

    final borderColor = isOpen
        ? AppColors.gold
        : hasActive
        ? (onlyExcluded ? AppColors.filterExcludeBg : AppColors.gold)
        : enabled
        ? AppColors.title.withValues(alpha: 0.45)
        : AppColors.title.withValues(alpha: 0.14);

    final textColor = isOpen
        ? AppColors.card
        : enabled
        ? AppColors.title
        : AppColors.title.withValues(alpha: 0.35);

    return Semantics(
      button: true,
      enabled: enabled,
      selected: isOpen || hasActive,
      label: note,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: borderColor,
            width: isOpen || hasActive ? 2 : 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  note,
                  style: AppTypography.label.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                if (hasActive)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isOpen
                            ? AppColors.goldLight
                            : onlyExcluded
                            ? AppColors.filterExcludeBg
                            : AppColors.title,
                        shape: BoxShape.circle,
                      ),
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

class _ToneVariantChip extends StatelessWidget {
  const _ToneVariantChip({
    required this.tone,
    required this.count,
    required this.selected,
    required this.excluded,
    required this.onTap,
    this.onExcludeShortcut,
  });

  final String tone;
  final int? count;
  final bool selected;
  final bool excluded;
  final VoidCallback onTap;
  final VoidCallback? onExcludeShortcut;

  @override
  Widget build(BuildContext context) {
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

    return FilterExcludeShortcutWrapper(
      onExcludeShortcut: onExcludeShortcut,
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
            Text(tone, style: TextStyle(color: textColor)),
            if (count != null && count! > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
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
        backgroundColor: excluded ? AppColors.filterExcludeBg : AppColors.card,
        side: BorderSide(
          color: excluded
              ? AppColors.filterExcludeBorder
              : selected
              ? AppColors.gold
              : AppColors.title.withValues(alpha: 0.6),
          width: selected || excluded ? 2 : 1.2,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
