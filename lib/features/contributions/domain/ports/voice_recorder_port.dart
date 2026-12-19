import 'dart:typed_data';

/// Gravação de voz finalizada pelo gravador embutido no app.
class RecordedVoice {
  const RecordedVoice({
    required this.bytes,
    required this.filename,
    required this.durationMs,
  });

  final Uint8List bytes;
  final String filename;
  final int durationMs;
}

enum VoiceRecorderError { permissionDenied, unsupported, failed }

class VoiceRecorderException implements Exception {
  const VoiceRecorderException(this.error, [this.detail]);

  final VoiceRecorderError error;
  final String? detail;

  @override
  String toString() =>
      'VoiceRecorderException(${error.name}${detail == null ? '' : ': $detail'})';
}

/// Porta de gravação de mensagens de áudio (nativo via MethodChannel, Web via MediaRecorder).
abstract class VoiceRecorderPort {
  Future<void> start();
  Future<RecordedVoice?> stop();
  Future<void> cancel();
  Stream<double> get amplitudeStream;
  void dispose();
}
