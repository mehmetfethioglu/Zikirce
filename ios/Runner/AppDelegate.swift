import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let audioBridge = ZikirceAudioBackgroundBridge()
  private lazy var tvCastBridge = ZikirceTvCastBridge { [weak self] in self?.window }
  private let qiblaBridge = ZikirceQiblaNativeBridge()
  private let arabicSttBridge = ZikirceArabicSttBridge()
  private var deviceControlChannel: FlutterMethodChannel?
  private var alarmKitBridge: ZikirceAlarmKitBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    audioBridge.activatePlaybackSession()
    application.beginReceivingRemoteControlEvents()

    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }

    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)

    if let controller = window?.rootViewController as? FlutterViewController {
      setupChannels(messenger: controller.binaryMessenger)
    }

    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ZikirceAudioBackgroundPlugin") {
      setupChannels(messenger: registrar.messenger())
    }
  }

  private func setupChannels(messenger: FlutterBinaryMessenger) {
    audioBridge.attach(messenger: messenger)
    tvCastBridge.attach(messenger: messenger)
    setupDeviceControlChannel(messenger: messenger)
    qiblaBridge.attach(messenger: messenger)
    arabicSttBridge.attach(messenger: messenger)
    setupAlarmKitChannel(messenger: messenger)
  }

  private func setupAlarmKitChannel(messenger: FlutterBinaryMessenger) {
    guard alarmKitBridge == nil else { return }
    alarmKitBridge = ZikirceAlarmKitBridge(messenger: messenger)
  }

  private func setupDeviceControlChannel(messenger: FlutterBinaryMessenger) {
    guard deviceControlChannel == nil else { return }
    let channel = FlutterMethodChannel(
      name: "com.akarworks.zikirce/battery_optimization",
      binaryMessenger: messenger
    )
    deviceControlChannel = channel

    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "setKeepScreenAwake":
        let enabled = (call.arguments as? [String: Any])?["enabled"] as? Bool ?? false
        DispatchQueue.main.async {
          UIApplication.shared.isIdleTimerDisabled = enabled
        }
        result(true)
      case "isTelevision":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
