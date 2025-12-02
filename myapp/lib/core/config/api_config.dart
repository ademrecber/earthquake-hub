// API Configuration
// GÜVENLİK: API key'ler .env dosyasından okunuyor (gitignore'da)

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

/// API Configuration
///
/// Google Places API key for safe areas search
class ApiConfig {
  /// Google Places API Key (.env dosyasından)
  static String get googlePlacesApiKey {
    final key = dotenv.env['GOOGLE_PLACES_API_KEY'];
    if (key == null || key.isEmpty) {
      if (kDebugMode) {
        print('⚠️ GOOGLE_PLACES_API_KEY not found in .env file!');
        print(
            '💡 Google Places API key\'i .env dosyasına ekleyin: GOOGLE_PLACES_API_KEY=your_key_here');
      }
      // Fallback: Yeni universal key (tüm Maps API'leri destekliyor)
      return 'AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM';
    }
    return key;
  }

  /// Google Places API Base URL
  static const String googlePlacesBaseUrl =
      'https://maps.googleapis.com/maps/api/place';

  /// OpenStreetMap Overpass API Base URL (primary)
  static const String overpassApiBaseUrl =
      'https://overpass-api.de/api/interpreter';

  /// Alternative Overpass API servers (fallback)
  static const List<String> overpassApiAlternatives = [
    'https://overpass-api.de/api/interpreter', // Primary
    'https://lz4.overpass-api.de/api/interpreter', // Alternative 1
    'https://z.overpass-api.de/api/interpreter', // Alternative 2
  ];

  /// Maximum radius for safe area search (meters)
  static const int maxSearchRadiusMeters = 5000; // 5 km

  /// Maximum number of results per source
  static const int maxResultsPerSource = 20;

  /// Config yüklendi mi kontrol et
  static bool get isGooglePlacesConfigured {
    try {
      final key = dotenv.env['GOOGLE_PLACES_API_KEY'];
      return key != null &&
          key.isNotEmpty &&
          key != 'AIzaSyCxiW5KlTFY4LOA6wv4q2dESKn7yUzusPM';
    } catch (_) {
      return false;
    }
  }
}
