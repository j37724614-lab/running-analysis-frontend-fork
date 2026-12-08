import AVFoundation
import Flutter
import UIKit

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
}
