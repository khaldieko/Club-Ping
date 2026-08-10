import Flutter
import UIKit

// ─── Debug-mode App Check suppression ─────────────────────────────────────────
// The Firebase iOS SDK v10+ requests App Check tokens for every service call
// through the FIRAppCheckComponent interop — even when activate() is never
// called from Dart. Simply having FLTFirebaseAppCheckPlugin registered (via
// GeneratedPluginRegistrant) is enough to trigger "App not registered" errors.
//
// Fix: in DEBUG builds, install a no-op provider factory BEFORE Firebase
// initialises (before Flutter/Dart runs). The factory returns a dummy token
// immediately so the SDK never contacts the App Check service. Emulators
// ignore App Check headers so all functionality is unaffected.
// ─────────────────────────────────────────────────────────────────────────────
#if DEBUG
import FirebaseAppCheck
import FirebaseCore

/// Returns a dummy token immediately — zero network calls, zero attestation.
private class _NoOpAppCheckProvider: NSObject, AppCheckProvider {
  func getToken(completion handler: @escaping (AppCheckToken?, Error?) -> Void) {
    handler(AppCheckToken(token: "debug-noop", expirationDate: .distantFuture), nil)
  }
}

private class _NoOpAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
  func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
    return _NoOpAppCheckProvider()
  }
}
#endif
// ─────────────────────────────────────────────────────────────────────────────

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Install no-op App Check provider BEFORE Firebase.initializeApp() runs in Dart.
    // This prevents all "App not registered" / "App attestation failed" errors in debug.
    #if DEBUG
    AppCheck.setAppCheckProviderFactory(_NoOpAppCheckProviderFactory())
    #endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
