import Flutter
import Foundation

#if canImport(AlarmKit)
import ActivityKit
import AlarmKit
import AppIntents
import SwiftUI
#endif

private enum ZikirceAlarmKitKeys {
  static let channelName = "com.akarworks.zikirce/ios_alarmkit"
  static let scheduledIds = "ZikirceAlarmKitScheduledIds_v1"
  static let pendingPayload = "ZikirceAlarmKitPendingPayload_v1"
  static let payloadTappedNotification = Notification.Name("ZikirceAlarmKitPayloadTapped")
}

#if canImport(AlarmKit)
@available(iOS 26.0, *)
struct ZikirceAlarmMetadata: AlarmMetadata {}

@available(iOS 26.0, *)
struct ZikirceOpenAlarmPayloadIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Tamamını Dinle"
  static var description = IntentDescription("Zikirce tilavet ve ezan ekranını açar.")
  static var openAppWhenRun: Bool = true

  @Parameter(title: "Alarm ID")
  var alarmID: String

  @Parameter(title: "Payload")
  var payload: String

  init(alarmID: String, payload: String) {
    self.alarmID = alarmID
    self.payload = payload
  }

  init() {
    self.alarmID = ""
    self.payload = ""
  }

  func perform() async throws -> some IntentResult {
    if !payload.isEmpty {
      UserDefaults.standard.set(payload, forKey: ZikirceAlarmKitKeys.pendingPayload)
      NotificationCenter.default.post(
        name: ZikirceAlarmKitKeys.payloadTappedNotification,
        object: payload
      )
    }
    return .result()
  }
}
#endif

/// iOS 26+ AlarmKit ile uzun Ezan, Salâ ve Feraciye alarmlarını planlayan köprü.
final class ZikirceAlarmKitBridge: NSObject {
  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    self.channel = FlutterMethodChannel(
      name: ZikirceAlarmKitKeys.channelName,
      binaryMessenger: messenger
    )
    super.init()

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleAlarmPayloadTapped(_:)),
      name: ZikirceAlarmKitKeys.payloadTappedNotification,
      object: nil
    )

    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func handleAlarmPayloadTapped(_ notification: Notification) {
    guard let payload = notification.object as? String, !payload.isEmpty else { return }
    DispatchQueue.main.async { [weak self] in
      self?.channel.invokeMethod("onAlarmPayloadTapped", arguments: payload)
    }
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        result(true)
        return
      }
      #endif
      result(false)

    case "consumeInitialPayload":
      let pending = UserDefaults.standard.string(forKey: ZikirceAlarmKitKeys.pendingPayload)
      UserDefaults.standard.removeObject(forKey: ZikirceAlarmKitKeys.pendingPayload)
      result(pending)

    case "requestAuthorization":
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        Task {
          let granted = await self.requestAlarmKitAuthorization()
          DispatchQueue.main.async { result(granted) }
        }
        return
      }
      #endif
      result(false)

    case "cancelAllAlarms":
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        cancelTrackedAlarmKitAlarms()
        result(true)
        return
      }
      #endif
      result(false)

    case "scheduleAlarms":
      #if canImport(AlarmKit)
      if #available(iOS 26.0, *) {
        let items = call.arguments as? [[String: Any]] ?? []
        Task {
          let scheduled = await self.scheduleAlarmKitItems(items)
          DispatchQueue.main.async { result(scheduled) }
        }
        return
      }
      #endif
      result(false)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  #if canImport(AlarmKit)
  @available(iOS 26.0, *)
  private func requestAlarmKitAuthorization() async -> Bool {
    do {
      let state = try await AlarmManager.shared.requestAuthorization()
      return state == .authorized
    } catch {
      print("[ZikirceAlarmKit] Authorization error: \(error)")
      return false
    }
  }

  @available(iOS 26.0, *)
  private func cancelTrackedAlarmKitAlarms() {
    let rawIds = UserDefaults.standard.stringArray(forKey: ZikirceAlarmKitKeys.scheduledIds) ?? []
    for raw in rawIds {
      if let uuid = UUID(uuidString: raw) {
        try? AlarmManager.shared.cancel(id: uuid)
      }
    }
    UserDefaults.standard.removeObject(forKey: ZikirceAlarmKitKeys.scheduledIds)
  }

  @available(iOS 26.0, *)
  private func mapWeekday(_ isoWeekday: Int) -> Locale.Weekday? {
    switch isoWeekday {
    case 1: return .monday
    case 2: return .tuesday
    case 3: return .wednesday
    case 4: return .thursday
    case 5: return .friday
    case 6: return .saturday
    case 7: return .sunday
    default: return nil
    }
  }

  @available(iOS 26.0, *)
  private func scheduleAlarmKitItems(_ items: [[String: Any]]) async -> Bool {
    let manager = AlarmManager.shared
    if manager.authorizationState != .authorized {
      let authorized = await requestAlarmKitAuthorization()
      guard authorized else { return false }
    }

    cancelTrackedAlarmKitAlarms()
    if items.isEmpty { return true }

    var scheduledIds: [String] = []
    for item in items {
      guard let title = item["title"] as? String, !title.isEmpty else { continue }
      let soundName = item["sound"] as? String ?? ""
      let payload = item["payload"] as? String ?? ""
      let stopLabel = item["stopLabel"] as? String ?? "Durdur"
      let openLabel = item["openLabel"] as? String ?? "Tamamını Dinle"

      let schedule: Alarm.Schedule?
      if let weekdayInt = item["weekday"] as? Int,
         let hour = item["hour"] as? Int,
         let minute = item["minute"] as? Int,
         let mapped = mapWeekday(weekdayInt) {
        let time = Alarm.Schedule.Relative.Time(hour: hour, minute: minute)
        schedule = .relative(.init(time: time, repeats: .weekly([mapped])))
      } else if let epochMillis = item["epochMillis"] as? NSNumber {
        let fireDate = Date(timeIntervalSince1970: epochMillis.doubleValue / 1000.0)
        guard fireDate > Date() else { continue }
        schedule = .fixed(fireDate)
      } else {
        continue
      }

      let alarmID = UUID()
      let secondaryBtn = AlarmButton(
        text: LocalizedStringResource(stringLiteral: openLabel),
        textColor: .white,
        systemImageName: "play.circle.fill"
      )
      let alert: AlarmPresentation.Alert
      if #available(iOS 26.1, *) {
        alert = AlarmPresentation.Alert(
          title: LocalizedStringResource(stringLiteral: title),
          secondaryButton: secondaryBtn,
          secondaryButtonBehavior: .custom
        )
      } else {
        alert = AlarmPresentation.Alert(
          title: LocalizedStringResource(stringLiteral: title),
          stopButton: AlarmButton(
            text: LocalizedStringResource(stringLiteral: stopLabel),
            textColor: .white,
            systemImageName: "stop.circle.fill"
          ),
          secondaryButton: secondaryBtn,
          secondaryButtonBehavior: .custom
        )
      }
      let attributes = AlarmAttributes<ZikirceAlarmMetadata>(
        presentation: AlarmPresentation(alert: alert),
        metadata: ZikirceAlarmMetadata(),
        tintColor: Color(red: 0.06, green: 0.72, blue: 0.51)
      )
      let openIntent = ZikirceOpenAlarmPayloadIntent(
        alarmID: alarmID.uuidString,
        payload: payload
      )
      let sound: AlertConfiguration.AlertSound =
        soundName.isEmpty ? .default : .named(soundName)
      let config = AlarmManager.AlarmConfiguration<ZikirceAlarmMetadata>.alarm(
        schedule: schedule,
        attributes: attributes,
        secondaryIntent: openIntent,
        sound: sound
      )

      do {
        _ = try await manager.schedule(id: alarmID, configuration: config)
        scheduledIds.append(alarmID.uuidString)
      } catch {
        print("[ZikirceAlarmKit] Schedule error for \(title): \(error)")
      }
    }

    UserDefaults.standard.set(scheduledIds, forKey: ZikirceAlarmKitKeys.scheduledIds)
    return !scheduledIds.isEmpty && scheduledIds.count == items.count
  }
  #endif
}
