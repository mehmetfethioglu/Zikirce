import AVFoundation
import AVKit
import Flutter
import UIKit

/// AirPlay, HDMI ve harici ekran yansıtma durumunu yöneten köprü.
final class ZikirceTvCastBridge: NSObject {
  private var tvCastChannel: FlutterMethodChannel?
  private var observersRegistered = false
  private var hiddenRoutePickerView: AVRoutePickerView?
  private let windowProvider: () -> UIWindow?

  init(windowProvider: @escaping () -> UIWindow?) {
    self.windowProvider = windowProvider
    super.init()
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  func attach(messenger: FlutterBinaryMessenger) {
    guard tvCastChannel == nil else { return }
    let channel = FlutterMethodChannel(
      name: "com.akarworks.zikirce/tv_cast",
      binaryMessenger: messenger
    )
    tvCastChannel = channel

    if !observersRegistered {
      observersRegistered = true
      let nc = NotificationCenter.default
      nc.addObserver(
        self,
        selector: #selector(handleTvCastStateChanged),
        name: UIScreen.didConnectNotification,
        object: nil
      )
      nc.addObserver(
        self,
        selector: #selector(handleTvCastStateChanged),
        name: UIScreen.didDisconnectNotification,
        object: nil
      )
      nc.addObserver(
        self,
        selector: #selector(handleTvCastStateChanged),
        name: UIScreen.capturedDidChangeNotification,
        object: nil
      )
      nc.addObserver(
        self,
        selector: #selector(handleTvCastStateChanged),
        name: AVAudioSession.routeChangeNotification,
        object: nil
      )
    }

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "getCastStatus":
        result(self.currentTvCastStatus())
      case "openCastPicker":
        self.presentNativeAirPlayPicker { opened in
          result([
            "opened": opened,
            "mode": "ios_airplay_picker",
          ])
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  @objc private func handleTvCastStateChanged() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.tvCastChannel?.invokeMethod("onCastStateChanged", arguments: self.currentTvCastStatus())
    }
  }

  private func currentTvCastStatus() -> [String: Any] {
    let windowScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let activeScene = windowScenes.first(where: { $0.activationState == .foregroundActive }) ?? windowScenes.first
    let mainScreen = activeScene?.screen ?? UIScreen.main
    let hasExternalScreen = UIScreen.screens.count > 1
    let isScreenCaptured = mainScreen.isCaptured

    let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
    let airPlayOutput = outputs.first(where: { $0.portType == .airPlay })
    let hdmiOutput = outputs.first(where: { $0.portType == .HDMI })

    let isVisualMirroring = hasExternalScreen || isScreenCaptured
    let isAirPlayAudio = airPlayOutput != nil
    let isConnected = isVisualMirroring || isAirPlayAudio

    let connectionType: String
    if hasExternalScreen && hdmiOutput != nil {
      connectionType = "wired"
    } else if isVisualMirroring {
      connectionType = "wireless"
    } else if isAirPlayAudio {
      connectionType = "airplay_audio"
    } else {
      connectionType = "none"
    }

    let deviceName: Any = airPlayOutput?.portName ?? hdmiOutput?.portName ?? NSNull()
    return [
      "supported": true,
      "isConnected": isConnected,
      "isVisualMirroring": isVisualMirroring,
      "deviceName": deviceName,
      "connectionType": connectionType,
      "platform": "ios",
    ]
  }

  private func presentNativeAirPlayPicker(completion: @escaping (Bool) -> Void) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else {
        completion(false)
        return
      }
      let windowScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      let activeScene = windowScenes.first(where: { $0.activationState == .foregroundActive }) ?? windowScenes.first
      let rootView = activeScene?.windows.first(where: { $0.isKeyWindow })?.rootViewController?.view
        ?? activeScene?.windows.first?.rootViewController?.view
        ?? self.windowProvider()?.rootViewController?.view

      guard let hostView = rootView else {
        completion(false)
        return
      }

      let picker: AVRoutePickerView
      if let existing = self.hiddenRoutePickerView {
        picker = existing
      } else {
        let created = AVRoutePickerView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        created.isHidden = true
        created.prioritizesVideoDevices = true
        self.hiddenRoutePickerView = created
        picker = created
      }

      if picker.superview !== hostView {
        picker.removeFromSuperview()
        hostView.addSubview(picker)
      }

      guard let button = picker.subviews.first(where: { $0 is UIButton }) as? UIButton else {
        completion(false)
        return
      }
      button.sendActions(for: .touchUpInside)
      completion(true)
    }
  }
}
