import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/ports/voice_recorder_port.dart';

const Duration kMaxVoiceDuration = Duration(seconds: 180);
const Duration kWarnVoiceDuration = Duration(seconds: 165);

/// Gravador de voz in-app estilo WhatsApp com timer, barras de amplitude e
/// limite máximo de 3 minutos (PRD §3.3 RF-A1 / RF-A4).
class VoiceRecorderBar extends StatefulWidget {
  const VoiceRecorderBar({
    required this.recorder,
    required this.onRecorded,
    required this.onCancel,
    required this.onError,
    super.key,
  });

  final VoiceRecorderPort recorder;
  final ValueChanged<RecordedVoice> onRecorded;
  final VoidCallback onCancel;
  final ValueChanged<VoiceRecorderError> onError;

  @override
  State<VoiceRecorderBar> createState() => _VoiceRecorderBarState();
}

class _VoiceRecorderBarState extends State<VoiceRecorderBar> {
  static const int _barCount = 12;
  final List<double> _levels = List<double>.filled(_barCount, 0.15);
  Timer? _clockTimer;
  StreamSubscription<double>? _ampSub;
  Duration _elapsed = Duration.zero;
  bool _starting = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _beginRecording();
  }

  Future<void> _beginRecording() async {
    try {
      await widget.recorder.start();
      if (!mounted) {
        unawaited(widget.recorder.cancel());
        return;
      }
      setState(() => _starting = false);
      _ampSub = widget.recorder.amplitudeStream.listen((amp) {
        if (!mounted) return;
        setState(() {
          _levels.removeAt(0);
          _levels.add(amp.clamp(0.1, 1.0));
        });
      });
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _finishing) return;
        final next = _elapsed + const Duration(seconds: 1);
        setState(() => _elapsed = next);
        if (next >= kMaxVoiceDuration) {
          unawaited(_finish());
        }
      });
    } on VoiceRecorderException catch (e) {
      if (!mounted) return;
      widget.onError(e.error);
    } on Object {
      if (!mounted) return;
      widget.onError(VoiceRecorderError.failed);
    }
  }

  Future<void> _finish() async {
    if (_finishing || _starting) return;
    setState(() => _finishing = true);
    _clockTimer?.cancel();
    unawaited(_ampSub?.cancel());
    try {
      final recorded = await widget.recorder.stop();
      if (!mounted) return;
      if (recorded != null && recorded.bytes.isNotEmpty) {
        widget.onRecorded(recorded);
      } else {
        widget.onCancel();
      }
    } on Object {
      if (mounted) widget.onError(VoiceRecorderError.failed);
    }
  }

  Future<void> _cancel() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    _clockTimer?.cancel();
    unawaited(_ampSub?.cancel());
    await widget.recorder.cancel();
    if (mounted) widget.onCancel();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _ampSub?.cancel();
    super.dispose();
  }

  String _formatClock(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final nearLimit = _elapsed >= kWarnVoiceDuration;

    return Container(
      key: const Key('voice-recorder-bar'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: nearLimit ? const Color(0xFFE53935) : AppColors.gold,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.fiber_manual_record,
                color: Color(0xFFE53935),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _formatClock(_elapsed),
                key: const Key('voice-recorder-clock'),
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.title,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 24,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (final level in _levels)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          width: 3,
                          height: 4 + (level * 18),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const Key('voice-recorder-cancel'),
                onPressed: _finishing ? null : _cancel,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.title.withValues(alpha: 0.75),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(l10n.contributeVoiceCancel),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                key: const Key('voice-recorder-stop'),
                onPressed: (_starting || _finishing) ? null : _finish,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.title,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: Text(l10n.contributeVoiceStop),
              ),
            ],
          ),
          if (nearLimit) ...[
            const SizedBox(height: 4),
            Text(
              l10n.contributeVoiceMaxWarning,
              style: AppTypography.body.copyWith(
                fontSize: 11.5,
                color: const Color(0xFFB71C1C),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
