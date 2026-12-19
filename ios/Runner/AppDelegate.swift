import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceRecorder: AVAudioRecorder?
  private var voiceFileURL: URL?
  private var voiceStartedAt: Date?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoiceRecorderPlugin") {
      let channel = FlutterMethodChannel(
        name: "com.plpcg/voice_recorder",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handleVoiceCall(call, result: result)
      }
    }
  }

  private func handleVoiceCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "start":
      AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
        DispatchQueue.main.async {
          guard let self = self else { return }
          if !granted {
            result(FlutterError(code: "permission_denied", message: "Permissão de microfone negada.", details: nil))
            return
          }
          self.startRecording(result: result)
        }
      }
    case "stop":
      let elapsedMs: Int
      if let startedAt = voiceStartedAt {
        elapsedMs = max(100, Int(Date().timeIntervalSince(startedAt) * 1000))
      } else {
        elapsedMs = 0
      }
      let url = voiceFileURL
      stopAndRelease(deleteFile: false)
      if let url = url, FileManager.default.fileExists(atPath: url.path) {
        result(["path": url.path, "durationMs": elapsedMs])
      } else {
        result(nil)
      }
    case "cancel":
      stopAndRelease(deleteFile: true)
      result(nil)
    case "amplitude":
      guard let recorder = voiceRecorder, recorder.isRecording else {
        result(0.0)
        return
      }
      recorder.updateMeters()
      let db = recorder.averagePower(forChannel: 0)
      let normalized = max(0.0, min(1.0, Double((db + 60.0) / 60.0)))
      result(normalized)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func startRecording(result: @escaping FlutterResult) {
    stopAndRelease(deleteFile: true)
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
      try session.setActive(true)

      let filename = "voice_\(Int(Date().timeIntervalSince1970 * 1000)).m4a"
      let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
      let settings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
        AVSampleRateKey: 44100.0,
        AVNumberOfChannelsKey: 1,
        AVEncoderBitRateKey: 64000,
        AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
      ]
      let recorder = try AVAudioRecorder(url: url, settings: settings)
      recorder.isMeteringEnabled = true
      recorder.prepareToRecord()
      recorder.record()

      voiceRecorder = recorder
      voiceFileURL = url
      voiceStartedAt = Date()
      result(nil)
    } catch {
      stopAndRelease(deleteFile: true)
      result(FlutterError(code: "record_failed", message: error.localizedDescription, details: nil))
    }
  }

  private func stopAndRelease(deleteFile: Bool) {
    voiceRecorder?.stop()
    voiceRecorder = nil
    voiceStartedAt = nil
    if deleteFile, let url = voiceFileURL {
      try? FileManager.default.removeItem(at: url)
      voiceFileURL = nil
    }
  }
}
