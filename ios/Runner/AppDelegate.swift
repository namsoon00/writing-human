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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WritingHumanSource") {
      SourcePlatform.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WritingHumanAppManagement") {
      let channel = FlutterMethodChannel(name: "writing_human/app_management", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        let testFlight = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        switch call.method {
        case "info":
          result([
            "version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            "build": Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
            "storeName": testFlight ? "TestFlight" : "App Store",
            "nativeCheck": false,
            "alerts": false,
          ])
        case "openStore":
          let address = testFlight
            ? "https://testflight.apple.com/join/GJpbSaDy"
            : "https://apps.apple.com/app/id6850187033"
          guard let url = URL(string: address) else {
            result("unavailable")
            return
          }
          UIApplication.shared.open(url, options: [:]) { opened in
            result(opened ? "opened" : "unavailable")
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
