import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ports/voice_recorder_port.dart';
import 'voice_recorder_factory.dart';

final voiceRecorderPortProvider = Provider.autoDispose<VoiceRecorderPort>((
  ref,
) {
  final port = createPlatformVoiceRecorder();
  ref.onDispose(port.dispose);
  return port;
});
