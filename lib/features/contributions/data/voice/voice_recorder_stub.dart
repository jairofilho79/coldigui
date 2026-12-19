import '../../domain/ports/voice_recorder_port.dart';

class _StubVoiceRecorder implements VoiceRecorderPort {
  @override
  Stream<double> get amplitudeStream => const Stream.empty();

  @override
  Future<void> cancel() async {}

  @override
  void dispose() {}

  @override
  Future<void> start() {
    throw const VoiceRecorderException(VoiceRecorderError.unsupported);
  }

  @override
  Future<RecordedVoice?> stop() async => null;
}

VoiceRecorderPort createPlatformVoiceRecorder() => _StubVoiceRecorder();
