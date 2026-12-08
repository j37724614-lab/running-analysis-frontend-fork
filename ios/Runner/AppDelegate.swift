import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registerStorageSpaceChannel()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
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
