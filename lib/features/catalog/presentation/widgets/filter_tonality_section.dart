import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/utils/catalog_filter_helpers.dart';

/// Seção «Tom» no padrão T2: 7 notas-base musicais em 1 linha (`C D E F G A B`)
/// + bandeja dinâmica de variantes (`D`, `Dm`, `Db`, `D#`, `D#m`) ao tocar.
class FilterTonalitySection extends StatefulWidget {
  const FilterTonalitySection({
    super.key,
    required this.available,
    required this.counts,
    required this.selected,
    required this.onToggle,
  });

  final List<String> available;
  final Map<String, int> counts;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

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
      if (widget.selected.any((tone) => musicalBaseNoteOf(tone) == note)) {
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
    final grouped = groupTonalitiesByBaseNote(
      widget.available,
      selected: widget.selected,
    );
    final openVariants = _openBaseNote == null
        ? const <String>[]
        : (grouped.byNote[_openBaseNote] ?? const <String>[]);

    // Tons ativos de outras notas (não visíveis na bandeja aberta) continuam
    // facilmente removíveis logo abaixo.
    final otherSelected = [
      for (final tone in widget.selected)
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
                                onTap: () => widget.onToggle(tone),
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
                  selected: true,
                  onTap: () => widget.onToggle(tone),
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
                  onTap: () => widget.onToggle(tone),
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
    required this.isOpen,
    required this.onTap,
  });

  final String note;
  final List<String> variants;
  final Set<String> selectedTones;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = variants.isNotEmpty;
    final activeCount = variants.where(selectedTones.contains).length;
    final hasActive = activeCount > 0;

    final background = isOpen
        ? AppColors.title
        : hasActive
        ? AppColors.gold.withValues(alpha: 0.3)
        : enabled
        ? AppColors.card
        : AppColors.title.withValues(alpha: 0.05);

    final borderColor = isOpen
        ? AppColors.gold
        : hasActive
        ? AppColors.gold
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
                        color: isOpen ? AppColors.goldLight : AppColors.title,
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
    required this.onTap,
  });

  final String tone;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tone),
          if (count != null && count! > 0) ...[
            const SizedBox(width: 5),
            Text(
              '$count',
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
      backgroundColor: AppColors.card,
      side: BorderSide(
        color: selected ? AppColors.gold : AppColors.title.withValues(alpha: 0.6),
        width: selected ? 2 : 1.2,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => onTap(),
    );
  }
}
