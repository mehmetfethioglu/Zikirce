import AppTrackingTransparency
import Flutter
import ImageIO
import UIKit
import UserNotifications
import Vision
#if canImport(onnxruntime_objc)
import onnxruntime_objc
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var pendingIncomingFilePath: String?
  private var hasRequestedTracking = false
  private let allowedIncomingExtensions: Set<String> = [
    "pdf", "epub", "txt", "md", "markdown", "html", "htm"
  ]
  private let maxIncomingFileBytes: Int64 = 150 * 1024 * 1024

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      stageIncomingDocument(url: url)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    stageIncomingDocument(url: url)
    return true
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    requestTrackingAuthorizationIfNeeded()
  }

  private func requestTrackingAuthorizationIfNeeded() {
    guard #available(iOS 14.5, *), !hasRequestedTracking else { return }
    if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
      hasRequestedTracking = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
        ATTrackingManager.requestTrackingAuthorization { _ in }
      }
    }
  }

  private func stageIncomingDocument(url: URL) {
    let ext = url.pathExtension.lowercased()
    guard allowedIncomingExtensions.contains(ext) else { return }

    let needsSecurityScope = url.startAccessingSecurityScopedResource()
    defer {
      if needsSecurityScope {
        url.stopAccessingSecurityScopedResource()
      }
    }

    do {
      let values = try url.resourceValues(forKeys: [.fileSizeKey])
      if let size = values.fileSize, Int64(size) > maxIncomingFileBytes {
        return
      }

      guard let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
        return
      }
      let safeName = url.deletingPathExtension().lastPathComponent
        .replacingOccurrences(of: "[^a-zA-Z0-9_\\- ]", with: "_", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
      let baseName = safeName.isEmpty ? "shared_book" : String(safeName.prefix(80))
      let timestamp = Int(Date().timeIntervalSince1970 * 1000)
      let destUrl = cachesDir.appendingPathComponent("shared_book_\(timestamp)_\(baseName).\(ext)")

      if FileManager.default.fileExists(atPath: destUrl.path) {
        try FileManager.default.removeItem(at: destUrl)
      }
      try FileManager.default.copyItem(at: url, to: destUrl)
      pendingIncomingFilePath = destUrl.path
    } catch {
      // Güvenli hata yönetimi
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let nativeBridgeRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "TahrirNativeBridge") {
      let nativeChannel = FlutterMethodChannel(
        name: "com.tahrir.app/native_bridge",
        binaryMessenger: nativeBridgeRegistrar.messenger()
      )
      nativeChannel.setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "consumeIncomingFile":
          let path = self?.pendingIncomingFilePath
          self?.pendingIncomingFilePath = nil
          result(path)
        case "requestNotificationPermission":
          UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
              result(granted)
            }
          }
        case "showSmartNotification":
          let args = call.arguments as? [String: Any]
          let title = args?["title"] as? String ?? "Tahrir Mütalaa Vakti"
          let body = args?["body"] as? String ?? "Kaldığınız satırdan okumaya devam edin."
          let content = UNMutableNotificationContent()
          content.title = title
          content.body = body
          content.sound = .default
          let request = UNNotificationRequest(
            identifier: "tahrir_smart_mutalaa",
            content: content,
            trigger: nil
          )
          UNUserNotificationCenter.current().add(request) { _ in
            DispatchQueue.main.async {
              result(true)
            }
          }
        case "updateHomeWidget", "requestPinHomeWidget":
          result(false)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    if let paddleRegistrar = engineBridge.pluginRegistry.registrar(forPlugin: "TahrirPaddleOnnxOcr") {
      let paddleChannel = FlutterMethodChannel(
        name: "com.akarworks.tahrir/paddle_onnx_ocr",
        binaryMessenger: paddleRegistrar.messenger()
      )
      paddleChannel.setMethodCallHandler { call, result in
        switch call.method {
        case "isAvailable":
          #if canImport(onnxruntime_objc)
          result(true)
          #else
          result(false)
          #endif
        case "releaseSessions":
          result(true)
        case "recognizePage":
          // iOS primary high-accuracy OCR uses Apple Vision (.accurate, tr-TR/ar-SA/en-US);
          // return empty payload until native iOS ONNX tensor pipeline is enabled so caller falls back cleanly.
          result(["layoutBoxes": [], "lines": [], "imageWidth": 0, "imageHeight": 0, "averageConfidence": 0.0])
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TahrirAppleVisionOcr") {
      let channel = FlutterMethodChannel(
        name: "com.akarworks.tahrir/apple_vision_ocr",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "recognizeImage" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard
          let args = call.arguments as? [String: Any],
          let imagePath = args["imagePath"] as? String,
          !imagePath.isEmpty
        else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing imagePath", details: nil))
          return
        }
        let languages = args["languages"] as? [String] ?? ["tr-TR", "ar-SA", "en-US"]
        DispatchQueue.global(qos: .userInitiated).async {
          Self.runAppleVisionOcr(imagePath: imagePath, languages: languages, completion: result)
        }
      }
    }
  }

  private static func runAppleVisionOcr(
    imagePath: String,
    languages: [String],
    completion: @escaping FlutterResult
  ) {
    let url = URL(fileURLWithPath: imagePath)
    guard
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      DispatchQueue.main.async {
        completion(FlutterError(code: "IMAGE_LOAD_FAILED", message: "Could not decode image", details: imagePath))
      }
      return
    }

    let request = VNRecognizeTextRequest { req, error in
      if let error = error {
        DispatchQueue.main.async {
          completion(FlutterError(code: "VISION_ERROR", message: error.localizedDescription, details: nil))
        }
        return
      }

      let observations = (req.results as? [VNRecognizedTextObservation]) ?? []
      var serializedLines: [[String: Any]] = []

      for observation in observations {
        guard let topCandidate = observation.topCandidates(1).first else { continue }
        let lineBox = observation.boundingBox
        let topLeftY = 1.0 - lineBox.origin.y - lineBox.height

        var wordsList: [[String: Any]] = []
        let textStr = topCandidate.string
        let nsStr = textStr as NSString
        nsStr.enumerateSubstrings(
          in: NSRange(location: 0, length: nsStr.length),
          options: [.byWords]
        ) { substring, substringRange, _, _ in
          guard let wordText = substring, !wordText.isEmpty,
                let swiftRange = Range(substringRange, in: textStr) else {
            return
          }
          do {
            if let wordBoxObservation = try topCandidate.boundingBox(for: swiftRange) {
              let wb = wordBoxObservation.boundingBox
              wordsList.append([
                "text": wordText,
                "confidence": Double(topCandidate.confidence),
                "left": Double(wb.origin.x),
                "top": Double(1.0 - wb.origin.y - wb.height),
                "width": Double(wb.width),
                "height": Double(wb.height),
              ])
            }
          } catch {
            // Word box lookup skipped when range mapping fails
          }
        }

        serializedLines.append([
          "text": textStr,
          "confidence": Double(topCandidate.confidence),
          "left": Double(lineBox.origin.x),
          "top": Double(topLeftY),
          "width": Double(lineBox.width),
          "height": Double(lineBox.height),
          "words": wordsList,
        ])
      }

      DispatchQueue.main.async {
        completion(["lines": serializedLines])
      }
    }

    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = languages

    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    do {
      try handler.perform([request])
    } catch {
      DispatchQueue.main.async {
        completion(FlutterError(code: "VISION_PERFORM_ERROR", message: error.localizedDescription, details: nil))
      }
    }
  }
}
