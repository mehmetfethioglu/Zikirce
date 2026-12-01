import CoreLocation
import CoreMotion
import Flutter
import UIKit

/// Kıble pusulası (CoreLocation + CoreMotion) ve konum izinleri native köprüsü.
final class ZikirceQiblaNativeBridge: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private let motionManager = CMMotionManager()

  private var methodChannel: FlutterMethodChannel?
  private var eventChannel: FlutterEventChannel?
  private var eventSink: FlutterEventSink?
  private var isCompassActive = false
  private var hasLatestHeading = false

  private var latestHeadingDeg: Double = 0.0
  private var latestIsTrueNorth: Bool = false
  private var latestAccuracyDeg: Double = -1.0
  private var latestNeedsCalibration: Bool = false

  private var latestTiltDeg: Double = 0.0
  private var latestPitchDeg: Double = 0.0
  private var latestRollDeg: Double = 0.0
  private var latestCalibratedFieldUt: Double = 0.0

  private var pendingLocationResult: FlutterResult?
  private var locationTimeoutWorkItem: DispatchWorkItem?

  override init() {
    super.init()
    locationManager.delegate = self
    locationManager.headingFilter = 0.5
    locationManager.headingOrientation = .portrait
    locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  deinit {
    stopCompassSensors()
    locationTimeoutWorkItem?.cancel()
    locationTimeoutWorkItem = nil
    pendingLocationResult = nil
    locationManager.delegate = nil
  }

  func attach(messenger: FlutterBinaryMessenger) {
    guard methodChannel == nil else { return }

    let method = FlutterMethodChannel(
      name: "com.akarworks.zikirce/qibla_native",
      binaryMessenger: messenger
    )
    methodChannel = method
    method.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(["status": "unavailable"])
        return
      }
      switch call.method {
      case "getCurrentLocation":
        let args = call.arguments as? [String: Any]
        let requestPermission = args?["requestPermission"] as? Bool ?? true
        self.getCurrentLocation(requestPermission: requestPermission, result: result)
      case "openLocationSettings":
        self.openLocationSettings(result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let event = FlutterEventChannel(
      name: "com.akarworks.zikirce/qibla_compass",
      binaryMessenger: messenger
    )
    eventChannel = event
    event.setStreamHandler(self)
  }

  // MARK: - FlutterStreamHandler (Compass)

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard CLLocationManager.headingAvailable() else {
      return FlutterError(
        code: "UNAVAILABLE",
        message: "Heading sensor is not available on this device.",
        details: nil
      )
    }

    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.eventSink = events
      self.isCompassActive = true
      self.hasLatestHeading = false

      self.locationManager.headingFilter = 0.5
      self.locationManager.headingOrientation = .portrait
      self.locationManager.startUpdatingHeading()

      if self.motionManager.isDeviceMotionAvailable {
        self.motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        let handler: CMDeviceMotionHandler = { [weak self] motion, _ in
          guard let self = self, self.isCompassActive, let motion = motion else { return }
          self.processDeviceMotion(motion)
        }
        let availableFrames = CMMotionManager.availableAttitudeReferenceFrames()
        if availableFrames.contains(.xMagneticNorthZVertical) {
          self.motionManager.startDeviceMotionUpdates(
            using: .xMagneticNorthZVertical,
            to: .main,
            withHandler: handler
          )
        } else {
          self.motionManager.startDeviceMotionUpdates(to: .main, withHandler: handler)
        }
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    DispatchQueue.main.async { [weak self] in
      self?.stopCompassSensors()
    }
    return nil
  }

  private func stopCompassSensors() {
    isCompassActive = false
    hasLatestHeading = false
    eventSink = nil
    locationManager.stopUpdatingHeading()
    if motionManager.isDeviceMotionActive {
      motionManager.stopDeviceMotionUpdates()
    }
  }

  private func processDeviceMotion(_ motion: CMDeviceMotion) {
    let g = motion.gravity
    // Negate CoreMotion gravity to align with Android accelerometer convention.
    let ax = -g.x * 9.80665
    let ay = -g.y * 9.80665
    let az = -g.z * 9.80665
    let norm = sqrt(ax * ax + ay * ay + az * az)
    if norm >= 0.1 {
      let cosTilt = max(-1.0, min(1.0, az / norm))
      latestTiltDeg = acos(cosTilt) * 180.0 / .pi
      let safeAz = abs(az) < 1e-4 ? (az < 0 ? -1e-4 : 1e-4) : az
      latestPitchDeg = atan2(ay, safeAz) * 180.0 / .pi
      latestRollDeg = atan2(ax, safeAz) * 180.0 / .pi
    }

    // Only expose calibrated magnetic field (µT); raw CLHeading values include MagSafe bias.
    let calibrated = motion.magneticField
    if calibrated.accuracy != .uncalibrated {
      let f = calibrated.field
      let magUt = sqrt(f.x * f.x + f.y * f.y + f.z * f.z)
      if magUt.isFinite {
        latestCalibratedFieldUt = magUt
      }
    } else {
      latestCalibratedFieldUt = 0.0
    }

    if hasLatestHeading {
      emitCompassSample()
    }
  }

  private func emitCompassSample() {
    guard isCompassActive, let sink = eventSink else { return }
    sink([
      "headingDeg": latestHeadingDeg,
      "isTrueNorth": latestIsTrueNorth,
      "accuracyDeg": latestAccuracyDeg,
      "tiltDeg": latestTiltDeg,
      "pitchDeg": latestPitchDeg,
      "rollDeg": latestRollDeg,
      "magneticFieldUt": latestCalibratedFieldUt,
      "needsCalibration": latestNeedsCalibration,
    ])
  }

  // MARK: - Location MethodChannel

  func getCurrentLocation(requestPermission: Bool, result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else {
        result(["status": "unavailable"])
        return
      }

      if self.pendingLocationResult != nil {
        self.resolvePendingLocation(["status": "unavailable"])
      }

      let status = self.currentAuthorizationStatus()
      switch status {
      case .denied, .restricted:
        result(["status": "deniedForever"])
      case .notDetermined:
        if !requestPermission {
          result(["status": "denied"])
          return
        }
        self.pendingLocationResult = result
        self.scheduleLocationTimeout(seconds: 15.0, payload: ["status": "denied"])
        self.locationManager.requestWhenInUseAuthorization()
      case .authorizedWhenInUse, .authorizedAlways:
        self.pendingLocationResult = result
        self.resolveAuthorizedLocationOrRequest()
      @unknown default:
        result(["status": "unavailable"])
      }
    }
  }

  func openLocationSettings(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let url = URL(string: UIApplication.openSettingsURLString),
            UIApplication.shared.canOpenURL(url) else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { success in
        result(success)
      }
    }
  }

  private func currentAuthorizationStatus() -> CLAuthorizationStatus {
    if #available(iOS 14.0, *) {
      return locationManager.authorizationStatus
    }
    return CLLocationManager.authorizationStatus()
  }

  private func resolveAuthorizedLocationOrRequest() {
    if let cached = locationManager.location,
       abs(cached.timestamp.timeIntervalSinceNow) < 300.0,
       cached.horizontalAccuracy >= 0.0,
       cached.horizontalAccuracy <= 1500.0 {
      resolvePendingLocation([
        "status": "granted",
        "latitude": cached.coordinate.latitude,
        "longitude": cached.coordinate.longitude,
        "accuracyMeters": cached.horizontalAccuracy,
      ])
      return
    }

    locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    scheduleLocationTimeout(seconds: 10.0, payload: ["status": "timeout"])
    locationManager.requestLocation()
  }

  private func scheduleLocationTimeout(seconds: TimeInterval, payload: [String: Any]) {
    locationTimeoutWorkItem?.cancel()
    let item = DispatchWorkItem { [weak self] in
      guard let self = self else { return }
      if let fallback = self.locationManager.location, fallback.horizontalAccuracy >= 0.0 {
        self.resolvePendingLocation([
          "status": "granted",
          "latitude": fallback.coordinate.latitude,
          "longitude": fallback.coordinate.longitude,
          "accuracyMeters": fallback.horizontalAccuracy,
        ])
      } else {
        self.resolvePendingLocation(payload)
      }
    }
    locationTimeoutWorkItem = item
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
  }

  private func resolvePendingLocation(_ payload: [String: Any]) {
    let complete = { [weak self] in
      guard let self = self else { return }
      self.locationTimeoutWorkItem?.cancel()
      self.locationTimeoutWorkItem = nil
      guard let callback = self.pendingLocationResult else { return }
      self.pendingLocationResult = nil
      callback(payload)
    }
    if Thread.isMainThread {
      complete()
    } else {
      DispatchQueue.main.async(execute: complete)
    }
  }

  // MARK: - CLLocationManagerDelegate

  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
    return true
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let headingDeg: Double
    let isTrueNorth: Bool
    if newHeading.trueHeading >= 0.0 {
      headingDeg = newHeading.trueHeading
      isTrueNorth = true
    } else if newHeading.magneticHeading >= 0.0 {
      headingDeg = newHeading.magneticHeading
      isTrueNorth = false
    } else {
      return
    }

    let accuracyDeg = newHeading.headingAccuracy
    let needsCal = accuracyDeg < 0.0 || accuracyDeg > 25.0

    latestHeadingDeg = headingDeg
    latestIsTrueNorth = isTrueNorth
    latestAccuracyDeg = accuracyDeg
    latestNeedsCalibration = needsCal
    hasLatestHeading = true
    emitCompassSample()
  }

  @available(iOS 14.0, *)
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    handleAuthorizationChanged(manager.authorizationStatus)
  }

  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    handleAuthorizationChanged(status)
  }

  private func handleAuthorizationChanged(_ status: CLAuthorizationStatus) {
    switch status {
    case .authorizedWhenInUse, .authorizedAlways:
      if isCompassActive && CLLocationManager.headingAvailable() {
        locationManager.startUpdatingHeading()
      }
      if pendingLocationResult != nil {
        resolveAuthorizedLocationOrRequest()
      }
    case .denied, .restricted:
      if pendingLocationResult != nil {
        resolvePendingLocation(["status": "deniedForever"])
      }
    case .notDetermined:
      break
    @unknown default:
      if pendingLocationResult != nil {
        resolvePendingLocation(["status": "unavailable"])
      }
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let loc = locations.last else { return }
    resolvePendingLocation([
      "status": "granted",
      "latitude": loc.coordinate.latitude,
      "longitude": loc.coordinate.longitude,
      "accuracyMeters": loc.horizontalAccuracy,
    ])
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    if let clErr = error as? CLError, clErr.code == .denied {
      resolvePendingLocation(["status": "deniedForever"])
      return
    }
    if let fallback = manager.location, fallback.horizontalAccuracy >= 0.0 {
      resolvePendingLocation([
        "status": "granted",
        "latitude": fallback.coordinate.latitude,
        "longitude": fallback.coordinate.longitude,
        "accuracyMeters": fallback.horizontalAccuracy,
      ])
      return
    }
    resolvePendingLocation(["status": "timeout"])
  }
}
