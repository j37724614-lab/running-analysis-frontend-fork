import AVFoundation
import Flutter
import UIKit
import camera_avfoundation
import os

@main
@objc class AppDelegate: FlutterAppDelegate {
  // asked for by the record page (lib/feature/record/screen_awake/screen_awake_nonweb.dart)
  private var keepScreenOn = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registerStorageSpaceChannel()
    registerScreenAwakeChannel()
    registerCameraLensesChannel()
    registerDeviceHealthChannel()
    registerRecordingPartsChannel()
    CameraEventLog.shared.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // iOS may turn auto-lock back on while the App is in the background
  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    application.isIdleTimerDisabled = keepScreenOn
  }

  /// Which back camera is the main lens (1x) and which the ultra-wide (0.5x), by the same ids the
  /// camera plugin names them with (lib/feature/record/lens/back_lens_ids.dart).
  private func registerCameraLensesChannel() {
    guard let registrar = registrar(forPlugin: "CameraLensesChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "running_analysis/camera_lenses",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "backLensIds" else {
        result(FlutterMethodNotImplemented)
        return
      }
      var ids: [String: Any] = [
        "main": AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)?
          .uniqueID ?? NSNull()
      ]
      if #available(iOS 13.0, *) {
        ids["ultraWide"] =
          AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back)?.uniqueID
          ?? NSNull()
      }
      result(ids)
    }
  }

  /// Keeps the screen from locking while the record page is open: a locked phone turns its camera
  /// off and drops out of the room.
  private func registerScreenAwakeChannel() {
    guard let registrar = registrar(forPlugin: "ScreenAwakeChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "running_analysis/screen_awake",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setEnabled",
            let args = call.arguments as? [String: Any],
            let enabled = args["enabled"] as? Bool else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.keepScreenOn = enabled
      UIApplication.shared.isIdleTimerDisabled = enabled
      result(nil)
    }
  }

  /// The space left on the phone, for the record room's low-storage warning
  /// (lib/feature/record/storage/free_storage_nonweb.dart).
  private func registerStorageSpaceChannel() {
    guard let registrar = registrar(forPlugin: "StorageSpaceChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "running_analysis/storage_space",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "getFreeBytes" else {
        result(FlutterMethodNotImplemented)
        return
      }
      do {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let values = try home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        guard let freeBytes = values.volumeAvailableCapacityForImportantUsage else {
          result(FlutterError(code: "UNAVAILABLE", message: "Free capacity is unavailable", details: nil))
          return
        }
        result(NSNumber(value: freeBytes))
      } catch {
        result(FlutterError(code: "UNAVAILABLE", message: error.localizedDescription, details: nil))
      }
    }
  }

  /// Where the next recording also writes its one-second parts, uploaded during the take
  /// (lib/feature/record/live_upload/recording_parts_io.dart).
  private func registerRecordingPartsChannel() {
    guard let registrar = registrar(forPlugin: "RecordingPartsChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "running_analysis/recording_parts",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "useForNextRecording", let folder = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      RecordingPartsWriter.useForNextRecording(URL(fileURLWithPath: folder, isDirectory: true))
      result(nil)
    }
  }

  /// Heat, battery and memory, sampled by the long on-phone stress test
  /// (integration_test/iphone_stress_test.dart): a long take in the sun can make iOS slow the
  /// camera down or shut it off, and a leak only shows after many takes.
  private func registerDeviceHealthChannel() {
    guard let registrar = registrar(forPlugin: "DeviceHealthChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "running_analysis/device_health",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "read" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let device = UIDevice.current
      device.isBatteryMonitoringEnabled = true
      let thermal: String
      switch ProcessInfo.processInfo.thermalState {
      case .nominal: thermal = "nominal"
      case .fair: thermal = "fair"
      case .serious: thermal = "serious"
      case .critical: thermal = "critical"
      @unknown default: thermal = "unknown"
      }
      var info: [String: Any] = [
        "thermal": thermal,
        "battery": Double(device.batteryLevel),  // 0...1, -1 when unknown
        "charging": device.batteryState == .charging || device.batteryState == .full,
        "lowPower": ProcessInfo.processInfo.isLowPowerModeEnabled,
      ]
      if let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
        info["cameraPressure"] = camera.systemPressureState.level.rawValue
      }
      info["memoryLeftBytes"] = NSNumber(value: os_proc_available_memory())  // before iOS closes the App
      info["events"] = CameraEventLog.shared.recent()
      result(info)
    }
  }
}

/// What iOS said about the camera, the media services and the App's state, newest last: when a
/// take fails ("AVAssetWriter could not finish writing!" carries no reason) these say why.
/// Also written to the device log with the prefix [相機事件] (Console App).
final class CameraEventLog {
  static let shared = CameraEventLog()

  private let queue = DispatchQueue(label: "running_analysis.camera_events")
  private var events: [[String: Any]] = []
  private let keep = 100

  func start() {
    let center = NotificationCenter.default
    let watched: [(Notification.Name, String)] = [
      (AVCaptureSession.runtimeErrorNotification, "相機錯誤"),
      (AVCaptureSession.wasInterruptedNotification, "相機被打斷"),
      (AVCaptureSession.interruptionEndedNotification, "相機打斷結束"),
      (AVCaptureSession.didStartRunningNotification, "相機開始運作"),
      (AVCaptureSession.didStopRunningNotification, "相機停止運作"),
      (AVAudioSession.mediaServicesWereLostNotification, "系統媒體服務中斷"),
      (AVAudioSession.mediaServicesWereResetNotification, "系統媒體服務重啟"),
      (UIApplication.didReceiveMemoryWarningNotification, "記憶體不足警告"),
      (ProcessInfo.thermalStateDidChangeNotification, "溫度改變"),
      (UIApplication.willResignActiveNotification, "App 失去焦點"),
      (UIApplication.didEnterBackgroundNotification, "App 進背景"),
      (UIApplication.didBecomeActiveNotification, "App 回到前景"),
    ]
    for (name, label) in watched {
      center.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
        self?.add(label, note)
      }
    }
  }

  private func add(_ label: String, _ note: Notification) {
    var what = label
    if let error = note.userInfo?[AVCaptureSessionErrorKey] as? NSError {
      what += "：\(error.domain) \(error.code) \(error.localizedDescription)"
      if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
        what += "（\(underlying.domain) \(underlying.code)）"
      }
    }
    if let reason = note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int {
      what += "：原因 \(reason)"
    }
    if note.name == ProcessInfo.thermalStateDidChangeNotification {
      what += "：\(ProcessInfo.processInfo.thermalState.rawValue)"
    }
    let ms = Int(Date().timeIntervalSince1970 * 1000)
    NSLog("[相機事件] %@", what as NSString)
    queue.async {
      self.events.append(["t": ms, "what": what])
      if self.events.count > self.keep { self.events.removeFirst(self.events.count - self.keep) }
    }
  }

  func recent() -> [[String: Any]] { queue.sync { events } }
}
