import AppTrackingTransparency
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var notificationChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    if let controller = window?.rootViewController as? FlutterViewController {
      setupNotificationChannel(messenger: controller.binaryMessenger)
    }
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KilerceNotificationsPlugin") {
      setupNotificationChannel(messenger: registrar.messenger())
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }

  private func setupNotificationChannel(messenger: FlutterBinaryMessenger) {
    guard notificationChannel == nil else { return }
    let channel = FlutterMethodChannel(
      name: "com.akarworks.kilerce/notifications",
      binaryMessenger: messenger
    )
    notificationChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "requestNotificationPermission":
      UNUserNotificationCenter.current().requestAuthorization(
        options: [.alert, .badge, .sound]
      ) { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    case "areNotificationsEnabled":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let status = settings.authorizationStatus
        var enabled = status == .authorized || status == .provisional
        if #available(iOS 14.0, *) {
          enabled = enabled || status == .ephemeral
        }
        DispatchQueue.main.async { result(enabled) }
      }
    case "showNotification":
      let id = (args?["id"] as? NSNumber)?.intValue ?? 32220
      let title = args?["title"] as? String ?? "Kilerce"
      let body = args?["body"] as? String ?? ""
      scheduleLocalNotification(id: id, title: title, body: body, trigger: nil, result: result)
    case "showExpiryNotification":
      let title = args?["title"] as? String ?? "Kilerce SKT Hatırlatıcı"
      let body = args?["body"] as? String ?? "Dolabınızda tüketilmesi gereken ürünler var."
      scheduleLocalNotification(id: 32216, title: title, body: body, trigger: nil, result: result)
    case "scheduleReminder":
      let id = (args?["id"] as? NSNumber)?.intValue ?? 32220
      let title = args?["title"] as? String ?? "Kilerce"
      let body = args?["body"] as? String ?? ""
      let millis = (args?["triggerAtMillis"] as? NSNumber)?.doubleValue ?? 0
      if millis <= Date().timeIntervalSince1970 * 1000.0 {
        result(false)
        return
      }
      let fireDate = Date(timeIntervalSince1970: millis / 1000.0)
      let comps = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: fireDate
      )
      let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
      scheduleLocalNotification(id: id, title: title, body: body, trigger: trigger, result: result)
    case "cancelReminder":
      let id = (args?["id"] as? NSNumber)?.intValue ?? 32220
      let reqId = "kilerce_reminder_\(id)"
      let center = UNUserNotificationCenter.current()
      center.removePendingNotificationRequests(withIdentifiers: [reqId])
      center.removeDeliveredNotifications(withIdentifiers: [reqId])
      result(true)
    case "openEmailClient":
      let to = args?["to"] as? String ?? ""
      let subject = args?["subject"] as? String ?? ""
      let body = args?["body"] as? String ?? ""
      openEmailClient(to: to, subject: subject, body: body, result: result)
    case "requestTrackingAuthorization":
      requestTrackingAuthorization(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func scheduleLocalNotification(
    id: Int,
    title: String,
    body: String,
    trigger: UNNotificationTrigger?,
    result: @escaping FlutterResult
  ) {
    let center = UNUserNotificationCenter.current()
    let reqId = "kilerce_reminder_\(id)"
    center.removePendingNotificationRequests(withIdentifiers: [reqId])
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    let request = UNNotificationRequest(identifier: reqId, content: content, trigger: trigger)
    center.add(request) { error in
      DispatchQueue.main.async { result(error == nil) }
    }
  }

  private func openEmailClient(
    to: String,
    subject: String,
    body: String,
    result: @escaping FlutterResult
  ) {
    var components = URLComponents()
    components.scheme = "mailto"
    components.path = to
    components.queryItems = [
      URLQueryItem(name: "subject", value: subject),
      URLQueryItem(name: "body", value: body),
    ]
    guard let url = components.url else {
      result(false)
      return
    }
    DispatchQueue.main.async {
      UIApplication.shared.open(url, options: [:]) { success in
        result(success)
      }
    }
  }

  private func requestTrackingAuthorization(result: @escaping FlutterResult) {
    if #available(iOS 14, *) {
      let current = ATTrackingManager.trackingAuthorizationStatus
      if current == .notDetermined {
        DispatchQueue.main.async {
          ATTrackingManager.requestTrackingAuthorization { status in
            DispatchQueue.main.async {
              result(self.trackingStatusLabel(status))
            }
          }
        }
        return
      }
      result(trackingStatusLabel(current))
    } else {
      result("authorized")
    }
  }

  @available(iOS 14, *)
  private func trackingStatusLabel(_ status: ATTrackingManager.AuthorizationStatus) -> String {
    switch status {
    case .authorized:
      return "authorized"
    case .denied:
      return "denied"
    case .restricted:
      return "restricted"
    case .notDetermined:
      return "notDetermined"
    @unknown default:
      return "unknown"
    }
  }
}
