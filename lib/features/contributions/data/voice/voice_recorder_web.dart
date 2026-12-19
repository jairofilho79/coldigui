import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../../domain/ports/voice_recorder_port.dart';

class _WebVoiceRecorder implements VoiceRecorderPort {
  final _ampController = StreamController<double>.broadcast();
  web.MediaStream? _stream;
  web.MediaRecorder? _recorder;
  web.AudioContext? _audioContext;
  web.AnalyserNode? _analyser;
  Timer? _ampTimer;
  final List<web.Blob> _chunks = [];
  Completer<RecordedVoice?>? _stopCompleter;
  DateTime? _startedAt;
  String _ext = 'webm';
  String _mimeType = 'audio/webm';
  bool _cancelling = false;

  @override
  Stream<double> get amplitudeStream => _ampController.stream;

  @override
  Future<void> start() async {
    _cleanupMedia();
    _chunks.clear();
    _cancelling = false;

    final mediaDevices = web.window.navigator.mediaDevices;
    web.MediaStream stream;
    try {
      stream = await mediaDevices
          .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
          .toDart;
    } on Object catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('notallowed') ||
          msg.contains('permission') ||
          msg.contains('denied')) {
        throw VoiceRecorderException(VoiceRecorderError.permissionDenied, '$e');
      }
      throw VoiceRecorderException(VoiceRecorderError.failed, '$e');
    }

    _stream = stream;
    if (web.MediaRecorder.isTypeSupported('audio/webm;codecs=opus')) {
      _mimeType = 'audio/webm;codecs=opus';
      _ext = 'webm';
    } else if (web.MediaRecorder.isTypeSupported('audio/mp4')) {
      _mimeType = 'audio/mp4';
      _ext = 'm4a';
    } else {
      _mimeType = '';
      _ext = 'webm';
    }

    final recorder = _mimeType.isNotEmpty
        ? web.MediaRecorder(stream, web.MediaRecorderOptions(mimeType: _mimeType))
        : web.MediaRecorder(stream);
    _recorder = recorder;
    _startedAt = DateTime.now();

    recorder.ondataavailable = ((web.BlobEvent event) {
      if (event.data.size > 0) {
        _chunks.add(event.data);
      }
    }).toJS;

    recorder.onstop = ((web.Event _) {
      unawaited(() async {
        final completer = _stopCompleter;
        _stopCompleter = null;
        if (_cancelling || completer == null) {
          _cleanupMedia();
          if (completer != null && !completer.isCompleted) {
            completer.complete(null);
          }
          return;
        }

        try {
          final durationMs = _startedAt == null
              ? 0
              : DateTime.now().difference(_startedAt!).inMilliseconds;
          final parts = _chunks.map((b) => b as JSAny).toList().toJS;
          final blob = _mimeType.isNotEmpty
              ? web.Blob(parts, web.BlobPropertyBag(type: _mimeType))
              : web.Blob(parts);
          final buf = await blob.arrayBuffer().toDart;
          final bytes = buf.toDart.asUint8List();
          final ts = DateTime.now().millisecondsSinceEpoch;
          _cleanupMedia();
          if (!completer.isCompleted) {
            completer.complete(
              RecordedVoice(
                bytes: bytes,
                filename: 'audio_$ts.$_ext',
                durationMs: math.max(durationMs, 100),
              ),
            );
          }
        } on Object catch (e) {
          _cleanupMedia();
          if (!completer.isCompleted) {
            completer.completeError(
              VoiceRecorderException(VoiceRecorderError.failed, '$e'),
            );
          }
        }
      }());
    }).toJS;

    _setupAnalyser(stream);
    recorder.start(250);
  }

  void _setupAnalyser(web.MediaStream stream) {
    try {
      final ctx = web.AudioContext();
      final source = ctx.createMediaStreamSource(stream);
      final analyser = ctx.createAnalyser();
      analyser.fftSize = 256;
      source.connect(analyser);
      _audioContext = ctx;
      _analyser = analyser;

      final data = Uint8List(analyser.frequencyBinCount).toJS;
      _ampTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
        final node = _analyser;
        if (node == null || _ampController.isClosed) return;
        node.getByteTimeDomainData(data);
        final list = data.toDart;
        var maxDelta = 0.0;
        for (final sample in list) {
          final delta = (sample - 128).abs() / 128.0;
          if (delta > maxDelta) maxDelta = delta;
        }
        _ampController.add((maxDelta * 2.2).clamp(0.05, 1.0));
      });
    } catch (_) {
      // Medidor visual opcional se Web Audio API falhar
    }
  }

  @override
  Future<RecordedVoice?> stop() async {
    final recorder = _recorder;
    if (recorder == null || recorder.state == 'inactive') {
      _cleanupMedia();
      return null;
    }
    final completer = Completer<RecordedVoice?>();
    _stopCompleter = completer;
    recorder.stop();
    return completer.future;
  }

  @override
  Future<void> cancel() async {
    _cancelling = true;
    final recorder = _recorder;
    if (recorder != null && recorder.state != 'inactive') {
      final completer = Completer<RecordedVoice?>();
      _stopCompleter = completer;
      recorder.stop();
      await completer.future.catchError((_) => null);
    }
    _cleanupMedia();
  }

  void _cleanupMedia() {
    _ampTimer?.cancel();
    _ampTimer = null;
    _analyser = null;
    try {
      _audioContext?.close();
    } catch (_) {}
    _audioContext = null;
    final stream = _stream;
    if (stream != null) {
      for (final track in stream.getTracks().toDart) {
        track.stop();
      }
    }
    _stream = null;
    _recorder = null;
  }

  @override
  void dispose() {
    _cancelling = true;
    _cleanupMedia();
    _ampController.close();
  }
}

VoiceRecorderPort createPlatformVoiceRecorder() => _WebVoiceRecorder();
