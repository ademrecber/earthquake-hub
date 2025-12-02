// Safe Area Configuration
// Merkezi config - hangi provider'ların kullanılacağını belirler

import 'package:flutter/foundation.dart';

/// Safe Area Provider Configuration
/// 
/// İleride Google Maps'i kaldırıp OpenStreetMap'e geçmek isterseniz,
/// sadece bu config'i değiştirmeniz yeterli!
class SafeAreaConfig {
  /// OpenStreetMap Provider aktif mi? (Varsayılan: true - ücretsiz)
  static bool get useOpenStreetMap => true;

  /// Google Places Provider aktif mi? (Varsayılan: true - ücretli)
  /// Yakın yerler için Google Places API kullanılır
  /// NOT: API key .env dosyasına eklenmeli: GOOGLE_PLACES_API_KEY=your_key
  static bool get useGooglePlaces => true; // Yakın yerler için aktif

  /// Provider'ları debug için listele
  static List<String> get activeProviders {
    final providers = <String>[];
    if (useOpenStreetMap) providers.add('OpenStreetMap');
    if (useGooglePlaces) providers.add('Google Places');
    return providers;
  }

  /// En az bir provider aktif mi?
  static bool get hasActiveProvider => useOpenStreetMap || useGooglePlaces;

  /// Config'i debug için yazdır
  static void printConfig() {
    if (kDebugMode) {
      debugPrint('📋 [SafeAreaConfig] Active providers: ${activeProviders.join(", ")}');
      debugPrint('📋 [SafeAreaConfig] OpenStreetMap: ${useOpenStreetMap ? "✅" : "❌"}');
      debugPrint('📋 [SafeAreaConfig] Google Places: ${useGooglePlaces ? "✅" : "❌"}');
    }
  }
}

