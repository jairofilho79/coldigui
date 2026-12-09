import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/score_document.dart';
import '../../domain/usecases/score_gm_instruments.dart';
import '../providers/score_reader_controller.dart';

/// Mesa de som: instrumento GM, volume, silenciar e solo por pauta (voz).
Future<void> showScoreMixerSheet(BuildContext context, ScoreDocument document) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.audioSurface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => ScoreMixerSheet(document: document),
  );
}

class ScoreMixerSheet extends ConsumerWidget {
  const ScoreMixerSheet({required this.document, super.key});

  final ScoreDocument document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isPt = Localizations.localeOf(context).languageCode == 'pt';
    final provider = scoreReaderControllerProvider(document);
    final state = ref.watch(
      provider.select(
        (s) => (
          mix: s.mix,
          chordMix: s.chordMix,
          chordEnabled: s.chordAccompanimentEnabled,
          chordSource: s.chordSourceStaffIndex,
          selectedStaves: s.selectedStaffIndices,
          maximumStaves: s.maximumPlayableStaffCount,
          capacityExceeded: s.exceedsPlaybackCapacity,
          audio: s.audio,
        ),
      ),
    );
    final sound = ref.watch(
      provider.select((s) => (font: s.soundFont, audio: s.audio)),
    );
    final controller = ref.read(provider.notifier);
    final anySolo =
        state.mix.indexed.any(
          (entry) => state.selectedStaves.contains(entry.$1) && entry.$2.solo,
        ) ||
        (state.chordEnabled && state.chordMix.solo);
    final showStaffSelection = document.staves.length > 14;

    return Material(
      color: AppColors.audioSurface,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(
                  l10n.scoreReaderMixer,
                  style: const TextStyle(
                    fontFamily: AppTypography.garamondFamily,
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: AppColors.card,
                  ),
                ),
              ),
              if (sound.font != ScoreSoundFontStatus.full)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    l10n.scoreReaderBasicInstruments,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textLight.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showStaffSelection)
                        _StaffCapacityWarning(
                          selected: state.selectedStaves.length,
                          total: document.staves.length,
                          maximum: state.maximumStaves,
                          exceeded: state.capacityExceeded,
                        ),
                      if (document.chordSymbolCount > 0) ...[
                        _ChordMixerControls(
                          document: document,
                          mix: state.chordMix,
                          enabled: state.chordEnabled,
                          sourceStaffIndex: state.chordSource,
                          audio: state.audio,
                          maximumStaffCount: state.maximumStaves,
                          controller: controller,
                          isPt: isPt,
                        ),
                        const SizedBox(height: 10),
                      ],
                      for (var staffIndex = 0;
                          staffIndex < document.staves.length;
                          staffIndex++)
                        () {
                          final staff = document.staves[staffIndex];
                          final m = state.mix[staffIndex];
                          final selected = state.selectedStaves.contains(
                            staffIndex,
                          );
                          final audible =
                              selected && !m.muted && (!anySolo || m.solo);
                          final disabledControls =
                              m.programChanging ||
                              sound.audio == ScoreAudioStatus.loading ||
                              sound.audio == ScoreAudioStatus.failed;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: AppColors.sidebarSurface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: AppColors.gold.withValues(alpha: 0.25),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (showStaffSelection)
                                      Semantics(
                                        label: l10n.scoreReaderPlayStaff(
                                          staff.label,
                                        ),
                                        child: CheckboxListTile(
                                          key: ValueKey(
                                            'score-reader-play-staff-$staffIndex',
                                          ),
                                          dense: true,
                                          visualDensity: VisualDensity.compact,
                                          contentPadding: EdgeInsets.zero,
                                          activeColor: AppColors.gold,
                                          checkColor: AppColors.audioSurface,
                                          title: Text(
                                            staff.label,
                                            style: const TextStyle(
                                              color: AppColors.textLight,
                                            ),
                                          ),
                                          value: selected,
                                          onChanged: (value) {
                                            if (value != null) {
                                              controller.setStaffSelected(
                                                staffIndex,
                                                value,
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 100,
                                          child: Text(
                                            staff.label,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: audible
                                                  ? AppColors.textLight
                                                  : AppColors.textLight
                                                        .withValues(
                                                          alpha: 0.45,
                                                        ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Semantics(
                                            label: staff.label,
                                            child: SliderTheme(
                                              data: _sliderTheme(context),
                                              child: Slider(
                                                key: ValueKey(
                                                  'score-reader-staff-volume-$staffIndex',
                                                ),
                                                value: m.volume,
                                                onChanged: (v) => controller
                                                    .setStaffVolume(
                                                      staffIndex,
                                                      v,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          key: ValueKey(
                                            'score-reader-staff-mute-$staffIndex',
                                          ),
                                          tooltip: l10n.scoreReaderMute,
                                          visualDensity: VisualDensity.compact,
                                          isSelected: m.muted,
                                          color: m.muted
                                              ? AppColors.offlineMissing
                                              : AppColors.textLight,
                                          icon: const Icon(
                                            Icons.volume_up_outlined,
                                          ),
                                          selectedIcon: const Icon(
                                            Icons.volume_off,
                                          ),
                                          onPressed: () => controller
                                              .toggleStaffMute(staffIndex),
                                        ),
                                        IconButton(
                                          key: ValueKey(
                                            'score-reader-staff-solo-$staffIndex',
                                          ),
                                          tooltip: l10n.scoreReaderSolo,
                                          visualDensity: VisualDensity.compact,
                                          isSelected: m.solo,
                                          color: m.solo
                                              ? AppColors.goldLight
                                              : AppColors.textLight,
                                          icon: const Icon(
                                            Icons.headphones_outlined,
                                          ),
                                          selectedIcon: const Icon(
                                            Icons.headphones,
                                          ),
                                          onPressed: () => controller
                                              .toggleStaffSolo(staffIndex),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    _QuickInstrumentChips(
                                      selectedProgram: m.program,
                                      isPt: isPt,
                                      disabled: disabledControls,
                                      onSelected: (program) =>
                                          controller.setStaffProgram(
                                            staffIndex,
                                            program,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Semantics(
                                      container: true,
                                      label: staff.label,
                                      child: InputDecorator(
                                        decoration: _inputDecoration(
                                          label: l10n.scoreReaderInstrument,
                                          errorText: m.programFailed
                                              ? l10n.scoreReaderInstrumentFailed
                                              : null,
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<int>(
                                            key: ValueKey(
                                              'score-reader-program-$staffIndex',
                                            ),
                                            value: m.program,
                                            dropdownColor:
                                                AppColors.audioSurface,
                                            style: const TextStyle(
                                              color: AppColors.textLight,
                                              fontSize: 13.5,
                                            ),
                                            isExpanded: true,
                                            isDense: true,
                                            menuMaxHeight: 320,
                                            icon: m.programChanging
                                                ? const SizedBox.square(
                                                    dimension: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: AppColors.gold,
                                                        ),
                                                  )
                                                : const Icon(
                                                    Icons.arrow_drop_down,
                                                    color: AppColors.goldLight,
                                                  ),
                                            items: [
                                              for (
                                                var program = 0;
                                                program < 128;
                                                program++
                                              )
                                                DropdownMenuItem(
                                                  value: program,
                                                  child: Text(
                                                    scoreGmInstrumentLabel(
                                                      program,
                                                      isPortuguese: isPt,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                            onChanged: disabledControls
                                                ? null
                                                : (program) {
                                                    if (program != null) {
                                                      controller
                                                          .setStaffProgram(
                                                            staffIndex,
                                                            program,
                                                          );
                                                    }
                                                  },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

SliderThemeData _sliderTheme(BuildContext context) =>
    SliderTheme.of(context).copyWith(
      activeTrackColor: AppColors.gold,
      inactiveTrackColor: AppColors.gold.withValues(alpha: 0.25),
      thumbColor: AppColors.goldLight,
      overlayColor: AppColors.gold.withValues(alpha: 0.16),
      trackHeight: 3,
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
    );

InputDecoration _inputDecoration({
  required String label,
  String? errorText,
}) => InputDecoration(
  labelText: label,
  errorText: errorText,
  errorMaxLines: 3,
  filled: true,
  fillColor: AppColors.audioSurface,
  labelStyle: const TextStyle(color: AppColors.goldLight, fontSize: 12.5),
  floatingLabelStyle: const TextStyle(
    color: AppColors.goldLight,
    fontWeight: FontWeight.w700,
  ),
  errorStyle: const TextStyle(color: Color(0xFFFFB4AB)),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: AppColors.gold.withValues(alpha: 0.35)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: AppColors.gold),
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
);

class _QuickInstrumentChips extends StatelessWidget {
  const _QuickInstrumentChips({
    required this.selectedProgram,
    required this.isPt,
    required this.disabled,
    required this.onSelected,
  });

  final int selectedProgram;
  final bool isPt;
  final bool disabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final inst in kScoreQuickInstruments)
          () {
            final selected = selectedProgram == inst.program;
            return InkWell(
              onTap: disabled ? null : () => onSelected(inst.program),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.gold : AppColors.audioSurface,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: selected
                        ? AppColors.gold
                        : AppColors.gold.withValues(alpha: 0.32),
                  ),
                ),
                child: Text(
                  inst.label(isPortuguese: isPt),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.audioSurface
                        : AppColors.textLight,
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _StaffCapacityWarning extends StatelessWidget {
  const _StaffCapacityWarning({
    required this.selected,
    required this.total,
    required this.maximum,
    required this.exceeded,
  });

  final int selected;
  final int total;
  final int maximum;
  final bool exceeded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = [
      l10n.scoreReaderStaffCapacityWarning,
      l10n.scoreReaderStaffCapacityLimit(maximum),
      l10n.scoreReaderSelectedStaffCount(selected, total),
    ].join(' ');
    return Semantics(
      key: const ValueKey('score-reader-capacity-warning'),
      container: true,
      liveRegion: true,
      label: message,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: exceeded
              ? const Color(0xFF5A1D1D)
              : AppColors.sidebarSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: exceeded
                ? AppColors.offlineMissing
                : AppColors.gold.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_outlined,
              color: exceeded ? const Color(0xFFFFB4AB) : AppColors.goldLight,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textLight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChordMixerControls extends StatelessWidget {
  const _ChordMixerControls({
    required this.document,
    required this.mix,
    required this.enabled,
    required this.sourceStaffIndex,
    required this.audio,
    required this.maximumStaffCount,
    required this.controller,
    required this.isPt,
  });

  final ScoreDocument document;
  final ScoreChordMix mix;
  final bool enabled;
  final int? sourceStaffIndex;
  final ScoreAudioStatus audio;
  final int maximumStaffCount;
  final ScoreReaderController controller;
  final bool isPt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final chordStaves = document.score.parts.indexed
        .where((entry) => entry.$2.chordSymbols.isNotEmpty)
        .map((entry) => entry.$1)
        .toList();
    final disabledControls =
        mix.programChanging ||
        audio == ScoreAudioStatus.loading ||
        audio == ScoreAudioStatus.failed;

    return Material(
      color: AppColors.sidebarSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const ValueKey('score-reader-chord-enabled'),
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.goldLight,
            activeTrackColor: AppColors.gold.withValues(alpha: 0.5),
            title: Text(
              l10n.scoreReaderChordAccompaniment,
              style: const TextStyle(
                color: AppColors.textLight,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: document.staves.length > 14
                ? Text(
                    l10n.scoreReaderStaffCapacityLimit(maximumStaffCount),
                    style: TextStyle(
                      color: AppColors.textLight.withValues(alpha: 0.72),
                    ),
                  )
                : null,
            value: enabled,
            onChanged: controller.setChordAccompanimentEnabled,
          ),
          if (sourceStaffIndex != null) ...[
            const SizedBox(height: 6),
            InputDecorator(
              decoration: _inputDecoration(label: l10n.scoreReaderChordSource),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  key: const ValueKey('score-reader-chord-source'),
                  value: sourceStaffIndex,
                  dropdownColor: AppColors.audioSurface,
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 13.5,
                  ),
                  isExpanded: true,
                  isDense: true,
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: AppColors.goldLight,
                  ),
                  items: [
                    for (final staffIndex in chordStaves)
                      DropdownMenuItem(
                        value: staffIndex,
                        child: Text(document.staves[staffIndex].label),
                      ),
                  ],
                  onChanged: (staff) {
                    if (staff != null) controller.setChordSource(staff);
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 108,
                child: Text(
                  l10n.scoreReaderChordVolume,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  label: l10n.scoreReaderChordVolume,
                  child: SliderTheme(
                    data: _sliderTheme(context),
                    child: Slider(
                      key: const ValueKey('score-reader-chord-volume'),
                      value: mix.volume,
                      onChanged: controller.setChordVolume,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('score-reader-chord-mute'),
                tooltip: l10n.scoreReaderChordMute,
                isSelected: mix.muted,
                color: mix.muted
                    ? AppColors.offlineMissing
                    : AppColors.textLight,
                icon: const Icon(Icons.volume_up_outlined),
                selectedIcon: const Icon(Icons.volume_off),
                onPressed: controller.toggleChordMute,
              ),
              IconButton(
                key: const ValueKey('score-reader-chord-solo'),
                tooltip: l10n.scoreReaderChordSolo,
                isSelected: mix.solo,
                color: mix.solo ? AppColors.goldLight : AppColors.textLight,
                icon: const Icon(Icons.headphones_outlined),
                selectedIcon: const Icon(Icons.headphones),
                onPressed: controller.toggleChordSolo,
              ),
            ],
          ),
          const SizedBox(height: 4),
          _QuickInstrumentChips(
            selectedProgram: mix.program,
            isPt: isPt,
            disabled: disabledControls,
            onSelected: controller.setChordProgram,
          ),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: l10n.scoreReaderChordAccompaniment,
            child: InputDecorator(
              decoration: _inputDecoration(
                label: l10n.scoreReaderChordInstrument,
                errorText: mix.programFailed
                    ? l10n.scoreReaderChordInstrumentFailed
                    : null,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  key: const ValueKey('score-reader-chord-program'),
                  value: mix.program,
                  dropdownColor: AppColors.audioSurface,
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 13.5,
                  ),
                  isExpanded: true,
                  isDense: true,
                  menuMaxHeight: 320,
                  icon: mix.programChanging
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.gold,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_drop_down,
                          color: AppColors.goldLight,
                        ),
                  items: [
                    for (var program = 0; program < 128; program++)
                      DropdownMenuItem(
                        value: program,
                        child: Text(
                          scoreGmInstrumentLabel(program, isPortuguese: isPt),
                        ),
                      ),
                  ],
                  onChanged: disabledControls
                      ? null
                      : (program) {
                          if (program != null) {
                            controller.setChordProgram(program);
                          }
                        },
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
