import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// DISABLED: AWS Socket.IO kullanıyoruz - Supabase sync gereksiz
// import '../../../../core/services/supabase_service.dart';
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

      // DISABLED: AWS Socket.IO kullanıyoruz - Supabase sync gereksiz
      // Artık direkt Socket.IO ile bildirim alıyoruz, backend'e token göndermeye gerek yok
      // Kullanıcı kriterleri sadece local'de saklanıyor (AlertCriteriaStorage)
      
      // NOT: Eğer gelecekte Supabase'de kullanıcı kriterlerini saklamak istersen,
      // aşağıdaki kodu tekrar aktif edebilirsin:
      /*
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
      */

      // DISABLED: Topic subscription kaldırıldı - Sadece PostGIS kullanıyoruz
      // Topic yöntemi kullanıcı kriterlerine göre filtreleme yapamaz (magnitude, mesafe)
      // PostGIS sorgusu hem mesafe hem kullanıcı kriterlerini (min_magnitude) kontrol eder

      if (kDebugMode) {
        print('✅ AlertSubscriptionSyncService: Kriterler local\'e kaydedildi!');
        print('📱 AWS Socket.IO kullanılıyor - backend sync gereksiz');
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

  // DISABLED: Topic subscription kaldırıldı
  // Artık sadece PostGIS sorgusu kullanılıyor - kullanıcı kriterlerine göre filtreleme yapıyor
  // Topic yöntemi kullanıcının min_magnitude ve max_distance_km ayarlarını kontrol edemez

  // DISABLED: _findNearestCity fonksiyonu kaldırıldı (topic subscription için kullanılıyordu)

  // DISABLED: _calculateDistance ve _toRadians fonksiyonları kaldırıldı (topic subscription için kullanılıyordu)
}
