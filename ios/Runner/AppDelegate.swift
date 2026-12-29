import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // No iOS background tasks are registered yet: the Dart tasks are stubs and
    // App Review 2.5.4 rejects background modes the app doesn't use. When a
    // real task lands, register it here with WorkmanagerPlugin
    // (registerPeriodicTask / registerBGProcessingTask) AND add its id to
    // BGTaskSchedulerPermittedIdentifiers plus `fetch`/`processing` to
    // UIBackgroundModes in Info.plist; registering an id that Info.plist
    // doesn't permit crashes at launch.

    // Show local/FCM notifications while the app is in the foreground.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
