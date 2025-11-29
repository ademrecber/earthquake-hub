import 'dart:math' as math;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../domain/entities/alert_criteria.dart';
import 'alert_criteria_storage.dart';

/// Syncs the user's alert criteria + locations with Supabase so backend can send push alerts.
/// Firebase Firestore yerine Supabase kullanıyoruz (maliyet azaltma).
class AlertSubscriptionSyncService {
  AlertSubscriptionSyncService._();

  static final AlertSubscriptionSyncService instance =
      AlertSubscriptionSyncService._();

  Future<void> syncFromDevice() async {
    try {
      if (kDebugMode) {
        print('🔄 AlertSubscriptionSyncService: Token sync başlatılıyor...');
      }

      // PERFORMANCE: Run heavy operations off main thread
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        if (kDebugMode) {
          print('❌ AlertSubscriptionSyncService: No FCM token available');
          print('💡 FCM token alınamadı! Google Play Services kontrol edin.');
        }
        return;
      }

      if (kDebugMode) {
        print('✅ FCM Token alındı: ${token.substring(0, 20)}...');
      }

      // PERFORMANCE: Load data in parallel
      final results = await Future.wait([
        AlertCriteriaStorage.load(),
        _loadActiveLocations(),
      ]);

      final criteria = results[0] as AlertCriteria;
      final locations = results[1] as List<Map<String, dynamic>>;
      final dataSource = await _determineDataSource(locations);

      if (kDebugMode) {
        print(
            '📋 Criteria: minMag=${criteria.minMagnitude}, maxDist=${criteria.maxDistanceKm}km, active=${criteria.isActive}');
        print('📍 Locations: ${locations.length} adet');
        print('🌍 DataSource: $dataSource');
      }

      // SUPABASE: Firestore yerine Supabase kullanıyoruz (maliyet azaltma)
      // İlk konumu kullan (multi-location desteği gelecekte eklenecek)
      final primaryLocation = locations.isNotEmpty ? locations.first : null;

      if (primaryLocation != null) {
        final lat = primaryLocation['lat'] as double?;
        final lng = primaryLocation['lng'] as double?;

        if (lat != null && lng != null) {
          await SupabaseService.instance.syncAlertSubscription(
            fcmToken: token,
            latitude: lat,
            longitude: lng,
            minMagnitude: criteria.minMagnitude,
            maxDistanceKm: criteria.maxDistanceKm,
            isActive: criteria.isActive,
            dataSource: dataSource,
            locations: locations,
            criteria: criteria.toJson(),
          );
        }
      }

      // TOPIC BAZLI GEO-HASHING: Kullanıcı konumlarına göre topic'lere abone ol
      await _subscribeToLocationTopics(locations);

      if (kDebugMode) {
        print('✅ AlertSubscriptionSyncService: Token Firebase\'e kaydedildi!');
        print('📱 Token: ${token.substring(0, 30)}...');
        print(
            '📊 Kayıtlı konumlar: ${locations.map((l) => l['name']).join(', ')}');
      }
    } catch (e, stack) {
      if (kDebugMode) {
        print('❌ AlertSubscriptionSyncService: Sync failed: $e');
        print('📚 Stack: $stack');
      }
    }
  }

  Future<List<Map<String, dynamic>>> _loadActiveLocations() async {
    final multiLocationService =
        MultiLocationService(MultiLocationRepositoryImpl());
    final active = await multiLocationService.getActiveLocations();
    if (active.isNotEmpty) {
      return active
          .take(5)
          .map(
            (location) => {
              'name': location.name,
              'lat': location.latitude,
              'lng': location.longitude,
            },
          )
          .toList();
    }

    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('user_latitude');
    final lng = prefs.getDouble('user_longitude');
    final address = prefs.getString('user_address') ?? 'Mevcut Konum';
    if (lat != null && lng != null) {
      return [
        {'name': address, 'lat': lat, 'lng': lng}
      ];
    }
    return [];
  }

  /// Veri kaynağını belirle: Konum bazlı otomatik seçim
  /// Türkiye → AFAD, Diğer → USGS (GLOBAL sistem)
  /// CRITICAL: TÜM aktif konumlar TR ise otomatik AFAD, değilse USGS
  /// TR harici konum seçilirse USGS seçilir (global sistem için)
  /// Manuel seçim yok - tamamen otomatik
  Future<String> _determineDataSource(
      List<Map<String, dynamic>> locations) async {
    // Konum yoksa varsayılan USGS (global sistem)
    if (locations.isEmpty) {
      return 'USGS';
    }

    // CRITICAL: TÜM aktif konumları kontrol et (sadece ilk konuma bakma!)
    // Tüm konumlar TR ise → AFAD
    // En az bir konum TR değilse → USGS (global sistem)
    bool allLocationsAreTurkey = true;

    for (final location in locations) {
      final lat = location['lat'] as double?;
      final lng = location['lng'] as double?;

      if (lat == null || lng == null) {
        allLocationsAreTurkey = false;
        break;
      }

      // Türkiye kontrolü: 36-42°N, 26-45°E
      if (!_isTurkey(lat, lng)) {
        allLocationsAreTurkey = false;
        break;
      }
    }

    // Tüm konumlar TR ise EMSC (AFAD kaldırıldı), değilse USGS (global sistem)
    return allLocationsAreTurkey ? 'EMSC' : 'USGS';
  }

  /// Türkiye sınırları içinde mi kontrol et
  bool _isTurkey(double lat, double lng) {
    // Türkiye coğrafi sınırları
    const minLat = 36.0;
    const maxLat = 42.0;
    const minLng = 26.0;
    const maxLng = 45.0;

    return lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;
  }

  /// Konum için gerekli veri kaynağını belirle (public helper)
  static String determineSourceForLocation(double lat, double lng) {
    // Türkiye kontrolü: 36-42°N, 26-45°E
    const minLat = 36.0;
    const maxLat = 42.0;
    const minLng = 26.0;
    const maxLng = 45.0;

    if (lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng) {
      return 'EMSC'; // AFAD kaldırıldı, EMSC kullanıyoruz
    }

    // Diğer ülkeler için USGS
    return 'USGS';
  }

  /// Mevcut veri kaynağını al (public helper)
  /// CRITICAL: Otomatik belirleme - konumlara göre
  static Future<String> getCurrentDataSource() async {
    final service = AlertSubscriptionSyncService.instance;
    final locations = await service._loadActiveLocations();
    return await service._determineDataSource(locations);
  }

  /// TOPIC BAZLI GEO-HASHING: Konumlara göre şehir topic'lerine abone ol
  /// Her konum için en yakın şehir topic'ine abone olur
  /// Topic format: /topics/istanbul, /topics/izmir, /topics/ankara
  Future<void> _subscribeToLocationTopics(
      List<Map<String, dynamic>> locations) async {
    try {
      final messaging = FirebaseMessaging.instance;
      final subscribedTopics = <String>{};

      // Her konum için en yakın şehri bul ve topic'e abone ol
      for (final location in locations) {
        final lat = location['lat'] as double?;
        final lng = location['lng'] as double?;

        if (lat == null || lng == null) continue;

        // En yakın şehri bul (basit mesafe hesaplama)
        final nearestCity = _findNearestCity(lat, lng);
        if (nearestCity != null) {
          final topic = nearestCity
              .toLowerCase()
              .replaceAll(' ', '_')
              .replaceAll('ı', 'i')
              .replaceAll('ğ', 'g')
              .replaceAll('ü', 'u')
              .replaceAll('ş', 's')
              .replaceAll('ö', 'o')
              .replaceAll('ç', 'c');

          if (!subscribedTopics.contains(topic)) {
            try {
              await messaging.subscribeToTopic(topic);
              subscribedTopics.add(topic);
              if (kDebugMode) {
                print(
                    '📡 Topic\'e abone olundu: /topics/$topic (konum: ${location['name']})');
              }
            } catch (e) {
              if (kDebugMode) {
                print('❌ Topic abonelik hatası ($topic): $e');
              }
            }
          }
        }
      }

      if (kDebugMode && subscribedTopics.isNotEmpty) {
        print(
            '✅ ${subscribedTopics.length} topic\'e abone olundu: ${subscribedTopics.join(', ')}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Topic subscription error: $e');
      }
    }
  }

  /// Konuma en yakın şehri bul (Türkiye şehirleri)
  String? _findNearestCity(double lat, double lng) {
    // Türkiye'nin büyük şehirleri (Cloud Functions ile aynı liste)
    const cities = [
      {'name': 'istanbul', 'lat': 41.0082, 'lng': 28.9784},
      {'name': 'ankara', 'lat': 39.9334, 'lng': 32.8597},
      {'name': 'izmir', 'lat': 38.4192, 'lng': 27.1287},
      {'name': 'bursa', 'lat': 40.1826, 'lng': 29.0665},
      {'name': 'antalya', 'lat': 36.8969, 'lng': 30.7133},
      {'name': 'adana', 'lat': 37.0000, 'lng': 35.3213},
      {'name': 'gaziantep', 'lat': 37.0662, 'lng': 37.3833},
      {'name': 'konya', 'lat': 37.8746, 'lng': 32.4932},
      {'name': 'kayseri', 'lat': 38.7312, 'lng': 35.4787},
      {'name': 'eskisehir', 'lat': 39.7767, 'lng': 30.5206},
      {'name': 'diyarbakir', 'lat': 37.9144, 'lng': 40.2306},
      {'name': 'samsun', 'lat': 41.2867, 'lng': 36.3300},
      {'name': 'denizli', 'lat': 37.7765, 'lng': 29.0864},
      {'name': 'sanliurfa', 'lat': 37.1674, 'lng': 38.7955},
      {'name': 'adapazari', 'lat': 40.7569, 'lng': 30.3781},
      {'name': 'malatya', 'lat': 38.3552, 'lng': 38.3095},
      {'name': 'kahramanmaras', 'lat': 37.5858, 'lng': 36.9371},
      {'name': 'erzurum', 'lat': 39.9043, 'lng': 41.2679},
      {'name': 'van', 'lat': 38.4891, 'lng': 43.4089},
      {'name': 'batman', 'lat': 37.8812, 'lng': 41.1351},
      {'name': 'elazig', 'lat': 38.6748, 'lng': 39.2226},
      {'name': 'tokat', 'lat': 40.3236, 'lng': 36.5522},
      {'name': 'sivas', 'lat': 39.7477, 'lng': 37.0179},
      {'name': 'trabzon', 'lat': 41.0015, 'lng': 39.7178},
      {'name': 'ordu', 'lat': 40.9839, 'lng': 37.8764},
      {'name': 'afyon', 'lat': 38.7569, 'lng': 30.5387},
      {'name': 'aydin', 'lat': 37.8450, 'lng': 27.8398},
      {'name': 'balikesir', 'lat': 39.6484, 'lng': 27.8826},
      {'name': 'manisa', 'lat': 38.6191, 'lng': 27.4289},
      {'name': 'tekirdag', 'lat': 40.9833, 'lng': 27.5167},
      {'name': 'mugla', 'lat': 37.2153, 'lng': 28.3636},
      {'name': 'mardin', 'lat': 37.3131, 'lng': 40.7436},
    ];

    String? nearestCity;
    double nearestDistance = double.infinity;
    const maxDistanceKm = 200.0; // 200km'den uzaksa null döner

    for (final city in cities) {
      final cityLat = city['lat'] as double;
      final cityLng = city['lng'] as double;
      final distance = _calculateDistance(lat, lng, cityLat, cityLng);

      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestCity = city['name'] as String;
      }
    }

    // Eğer en yakın şehir maxDistanceKm'den uzaksa, null döner
    if (nearestDistance > maxDistanceKm) {
      return null;
    }

    return nearestCity;
  }

  /// Haversine distance hesaplama (km)
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371.0; // km

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.asin(math.sqrt(a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * (3.14159265359 / 180.0);
}
