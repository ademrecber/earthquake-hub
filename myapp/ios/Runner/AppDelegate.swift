import Flutter
import UIKit
import GoogleMaps
import FirebaseCore

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    FirebaseApp.configure()
    
    // Google Maps API Key (güvenli - Info.plist'ten veya environment variable'dan)
    let mapsApiKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String
      ?? ProcessInfo.processInfo.environment["GOOGLE_MAPS_API_KEY"]
      ?? "AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM" // Fallback (güvenlik için key restrictions kullanın!)
    
    GMSServices.provideAPIKey(mapsApiKey)
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
