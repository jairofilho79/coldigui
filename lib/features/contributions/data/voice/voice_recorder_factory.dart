export 'voice_recorder_stub.dart'
    if (dart.library.js_interop) 'voice_recorder_web.dart'
    if (dart.library.io) 'voice_recorder_native.dart';
