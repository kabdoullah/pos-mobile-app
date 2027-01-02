import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerMonotonicClock(engineBridge)
    registerNativeTabBar(engineBridge)
  }

  private func registerNativeTabBar(_ engineBridge: FlutterImplicitEngineBridge) {
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NativeTabBar") else {
      return
    }
    registrar.register(
      NativeTabBarFactory(registrar: registrar), withId: NativeTabBarFactory.viewType)
  }

  // Horloge monotone (barème du PIN, limite de 12 h) : temps écoulé depuis le
  // démarrage du téléphone, veille comprise, insensible à l'heure réglée.
  private func registerMonotonicClock(_ engineBridge: FlutterImplicitEngineBridge) {
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MonotonicClock") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "ci.pos.macaisse/monotonic", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      if call.method == "elapsedMillis" {
        result(Int(clock_gettime_nsec_np(CLOCK_MONOTONIC) / 1_000_000))
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
