import Flutter
import UIKit
import UserNotifications

/// Hosts Flutter and a small "system" channel, the iOS side of the one in
/// android/.../MainActivity.kt. On iOS it only answers `excludeFromBackup`,
/// used by lib/services/database/app_database.dart so the encrypted database
/// never goes to iCloud or computer backups (Android: allowBackup="false").
/// The Android-only methods (full-screen alerts, speech support) are never
/// called on iOS and answer "not implemented".
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let channelName = "com.alalayai.alalay/system"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications: reminder banners while the app is open,
    // and taps that open Paalala.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AlalaySystemChannel")
    else { return }
    let channel = FlutterMethodChannel(
      name: AppDelegate.channelName, binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "excludeFromBackup":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(code: "bad_args", message: "path is required", details: nil))
          return
        }
        result(AppDelegate.excludeFromBackup(path: path))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Marks [path] as excluded from iCloud and computer backups. False when
  /// the file does not exist or the flag cannot be set.
  private static func excludeFromBackup(path: String) -> Bool {
    var url = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: path) else { return false }
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    do {
      try url.setResourceValues(values)
      return true
    } catch {
      return false
    }
  }
}
