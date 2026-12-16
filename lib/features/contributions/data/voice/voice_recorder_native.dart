import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/ports/voice_recorder_port.dart';

class _NativeVoiceRecorder implements VoiceRecorderPort {
  static const _channel = MethodChannel('com.plpcg/voice_recorder');
  final _ampController = StreamController<double>.broadcast();
  Timer? _ampTimer;
  bool _recording = false;

  @override
  Stream<double> get amplitudeStream => _ampController.stream;

  @override
  Future<void> start() async {
    try {
      await _channel.invokeMethod<void>('start');
      _recording = true;
      _ampTimer?.cancel();
      _ampTimer = Timer.periodic(const Duration(milliseconds: 120), (_) async {
        if (!_recording || _ampController.isClosed) return;
        try {
          final amp = await _channel.invokeMethod<double>('amplitude');
          if (amp != null && !_ampController.isClosed) {
            _ampController.add(amp.clamp(0.0, 1.0));
          }
        } catch (_) {}
      });
    } on PlatformException catch (e) {
      if (e.code == 'permission_denied') {
        throw VoiceRecorderException(
          VoiceRecorderError.permissionDenied,
          e.message,
        );
      }
      throw VoiceRecorderException(VoiceRecorderError.failed, e.message);
    } on MissingPluginException catch (e) {
      throw VoiceRecorderException(VoiceRecorderError.unsupported, '$e');
    }
  }

  @override
  Future<RecordedVoice?> stop() async {
    _ampTimer?.cancel();
    _ampTimer = null;
    if (!_recording) return null;
    _recording = false;
    final res = await _channel.invokeMapMethod<String, dynamic>('stop');
    if (res == null) return null;
    final path = res['path'] as String?;
    final durationMs = (res['durationMs'] as num?)?.toInt() ?? 0;
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    unawaited(file.delete().catchError((_) => file));
    final ts = DateTime.now().millisecondsSinceEpoch;
    return RecordedVoice(
      bytes: bytes,
      filename: 'audio_$ts.m4a',
      durationMs: durationMs,
    );
  }

  @override
  Future<void> cancel() async {
    _ampTimer?.cancel();
    _ampTimer = null;
    _recording = false;
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }

  @override
  void dispose() {
    _ampTimer?.cancel();
    _ampTimer = null;
    if (_recording) {
      _recording = false;
      unawaited(_channel.invokeMethod<void>('cancel').catchError((_) {}));
    }
    _ampController.close();
  }
}

VoiceRecorderPort createPlatformVoiceRecorder() => _NativeVoiceRecorder();
