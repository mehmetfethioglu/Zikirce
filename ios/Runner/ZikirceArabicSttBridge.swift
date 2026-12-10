import AVFoundation
import Flutter
import Speech

/// Native iOS SFSpeechRecognizer bridge for real-time Arabic (ar-SA) hifz evaluation.
final class ZikirceArabicSttBridge: NSObject, FlutterStreamHandler {
  private let methodChannelName = "com.akarworks.zikirce/arabic_stt"
  private let eventChannelName = "com.akarworks.zikirce/arabic_stt_events"

  private var eventSink: FlutterEventSink?
  private var speechRecognizer: SFSpeechRecognizer?
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private let audioEngine = AVAudioEngine()
  private var hasTapInstalled = false

  func attach(messenger: FlutterBinaryMessenger) {
    let methodChannel = FlutterMethodChannel(name: methodChannelName, binaryMessenger: messenger)
    methodChannel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call: call, result: result)
    }
    let eventChannel = FlutterEventChannel(name: eventChannelName, binaryMessenger: messenger)
    eventChannel.setStreamHandler(self)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    return nil
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))
      result(recognizer?.isAvailable ?? false)
    case "startListening":
      let args = call.arguments as? [String: Any]
      let locale = (args?["locale"] as? String) ?? "ar-SA"
      requestPermissionsAndStart(locale: locale, result: result)
    case "stopListening":
      stopAudioEngine(cancelTask: false)
      result(nil)
    case "cancel":
      stopAudioEngine(cancelTask: true)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func requestPermissionsAndStart(locale: String, result: @escaping FlutterResult) {
    SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
      guard let self else { return }
      guard authStatus == .authorized else {
        self.emit(["type": "error", "text": "Konuşma tanıma izni verilmedi.", "errorCode": "speech_denied"])
        DispatchQueue.main.async { result(false) }
        return
      }
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        guard granted else {
          self.emit(["type": "error", "text": "Mikrofon izni verilmedi.", "errorCode": "mic_denied"])
          DispatchQueue.main.async { result(false) }
          return
        }
        DispatchQueue.main.async {
          let started = self.startRecognitionSession(locale: locale)
          result(started)
        }
      }
    }
  }

  private func startRecognitionSession(locale: String) -> Bool {
    stopAudioEngine(cancelTask: true)
    let recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale))
    speechRecognizer = recognizer
    guard let recognizer, recognizer.isAvailable else {
      emit(["type": "error", "text": "Arapça ses tanıma hazır değil.", "errorCode": "unavailable"])
      return false
    }

    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
      try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

      let request = SFSpeechAudioBufferRecognitionRequest()
      request.shouldReportPartialResults = true
      recognitionRequest = request

      let inputNode = audioEngine.inputNode
      let recordingFormat = inputNode.outputFormat(forBus: 0)
      inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
        self?.recognitionRequest?.append(buffer)
      }
      hasTapInstalled = true

      audioEngine.prepare()
      try audioEngine.start()
      emit(["type": "status", "text": "listening"])

      recognitionTask = recognizer.recognitionTask(with: request) { [weak self] res, error in
        guard let self else { return }
        if let res {
          let transcript = res.bestTranscription.formattedString
          if res.isFinal {
            self.emit(["type": "final", "text": transcript])
            self.stopAudioEngine(cancelTask: false)
          } else if !transcript.isEmpty {
            self.emit(["type": "partial", "text": transcript])
          }
        }
        if let error {
          self.emit(["type": "error", "text": error.localizedDescription, "errorCode": "ios_stt"])
          self.stopAudioEngine(cancelTask: true)
        }
      }
      return true
    } catch {
      emit(["type": "error", "text": error.localizedDescription, "errorCode": "audio_session"])
      stopAudioEngine(cancelTask: true)
      return false
    }
  }

  private func stopAudioEngine(cancelTask: Bool) {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    if hasTapInstalled {
      audioEngine.inputNode.removeTap(onBus: 0)
      hasTapInstalled = false
    }
    recognitionRequest?.endAudio()
    if cancelTask {
      recognitionTask?.cancel()
    } else {
      recognitionTask?.finish()
    }
    recognitionRequest = nil
    recognitionTask = nil
  }

  private func emit(_ payload: [String: Any]) {
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(payload)
    }
  }
}
