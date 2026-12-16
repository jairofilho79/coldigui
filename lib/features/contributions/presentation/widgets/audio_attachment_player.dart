import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../domain/entities/contribution_attachment.dart';
import '../utils/media_format.dart';

/// Player inline leve para pré-ouvir uma gravação de voz antes de enviar.
/// Inicializa `just_audio` sob demanda no primeiro toque em Play.
class AudioAttachmentPlayer extends StatefulWidget {
  const AudioAttachmentPlayer({
    required this.attachment,
    this.onWillPlay,
    super.key,
  });

  final ContributionAttachment attachment;
  final Future<void> Function()? onWillPlay;

  @override
  State<AudioAttachmentPlayer> createState() => _AudioAttachmentPlayerState();
}

class _AudioAttachmentPlayerState extends State<AudioAttachmentPlayer> {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.attachment.durationMs != null) {
      _duration = Duration(milliseconds: widget.attachment.durationMs!);
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  String _mimeForExtension(String ext) => switch (ext) {
    'm4a' => 'audio/mp4',
    'mp3' => 'audio/mpeg',
    'ogg' || 'oga' || 'opus' => 'audio/ogg',
    'wav' => 'audio/wav',
    'webm' => 'audio/webm',
    _ => 'audio/mp4',
  };

  Future<void> _togglePlay() async {
    if (_loading) return;
    if (_playing && _player != null) {
      await _player!.pause();
      return;
    }

    await widget.onWillPlay?.call();
    if (!mounted) return;

    try {
      if (_player == null) {
        setState(() => _loading = true);
        final player = AudioPlayer();
        _player = player;
        _stateSub = player.playerStateStream.listen((st) {
          if (!mounted) return;
          final completed = st.processingState == ProcessingState.completed;
          if (completed) {
            unawaited(player.seek(Duration.zero));
            unawaited(player.pause());
          }
          setState(() => _playing = st.playing && !completed);
        });
        _posSub = player.positionStream.listen((pos) {
          if (mounted) setState(() => _position = pos);
        });
        _durSub = player.durationStream.listen((dur) {
          if (mounted && dur != null && dur > Duration.zero) {
            setState(() => _duration = dur);
          }
        });
        final mime = _mimeForExtension(widget.attachment.extension);
        final uri = Uri.dataFromBytes(widget.attachment.bytes, mimeType: mime);
        await player.setAudioSource(AudioSource.uri(uri));
      }
      if (!mounted) return;
      setState(() => _loading = false);
      await _player!.play();
    } on Object {
      if (mounted) {
        setState(() {
          _loading = false;
          _playing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds;
    final progress =
        totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;
    final posClock = formatMediaClock(posMs) ?? '0:00';
    final totalClock = formatMediaClock(totalMs) ?? '0:00';

    return Row(
      children: [
        IconButton(
          key: Key('audio-preview-play-${widget.attachment.name}'),
          onPressed: widget.attachment.bytes.isEmpty ? null : _togglePlay,
          visualDensity: VisualDensity.compact,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: AppColors.title,
                  size: 28,
                ),
        ),
        Expanded(
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: AppColors.gold.withValues(alpha: 0.25),
            color: AppColors.gold,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$posClock / $totalClock',
          style: AppTypography.body.copyWith(
            fontSize: 11.5,
            color: AppColors.title.withValues(alpha: 0.75),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
