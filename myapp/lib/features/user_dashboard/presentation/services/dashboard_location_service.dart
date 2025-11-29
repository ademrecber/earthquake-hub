import 'package:shared_preferences/shared_preferences.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';

/// Dashboard konum yönetimi servisi
class DashboardLocationService {
  int? _lastLocationTimestamp;

  /// Kullanıcı konumunu kontrol et ve güncelle
  Future<DashboardLocationData?> checkUserLocation() async {
    try {
      // Önce multi-location'dan aktif konumu al
      final multiLocationService =
          MultiLocationService(MultiLocationRepositoryImpl());
      final activeLocation = await multiLocationService.getActiveLocation();

      if (activeLocation != null) {
        // Timestamp'i güncelle
        final prefs = await SharedPreferences.getInstance();
        final currentTimestamp = prefs.getInt('location_updated_at');
        _lastLocationTimestamp = currentTimestamp;

        return DashboardLocationData(
          hasLocation: true,
          userAddress: activeLocation.name,
          userLat: activeLocation.latitude,
          userLng: activeLocation.longitude,
          lastUpdated: activeLocation.createdAt,
        );
      }
    } catch (e) {
      // Multi-location hatası, fallback kullan
    }

    // Fallback: Eski SharedPreferences sistemi
    final prefs = await SharedPreferences.getInstance();
    final hasLocation = prefs.containsKey('user_latitude');
    final address = prefs.getString('user_address');
    final lat = prefs.getDouble('user_latitude');
    final lng = prefs.getDouble('user_longitude');
    final timestamp = prefs.getInt('location_updated_at');

    _lastLocationTimestamp = timestamp;

    if (hasLocation && lat != null && lng != null) {
      return DashboardLocationData(
        hasLocation: true,
        userAddress: address,
        userLat: lat,
        userLng: lng,
        lastUpdated: timestamp != null
            ? DateTime.fromMillisecondsSinceEpoch(timestamp)
            : null,
      );
    }

    return DashboardLocationData(hasLocation: false);
  }

  /// Konum güncellenmiş mi kontrol et
  Future<bool> checkLocationUpdate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentTimestamp = prefs.getInt('location_updated_at');

      if (_lastLocationTimestamp == null ||
          (currentTimestamp != null &&
              currentTimestamp != _lastLocationTimestamp)) {
        _lastLocationTimestamp = currentTimestamp;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Mevcut kullanıcı konumunu import et
  Future<void> importExistingUserLocation() async {
    try {
      final multiLocationService =
          MultiLocationService(MultiLocationRepositoryImpl());
      await multiLocationService.importExistingUserLocation();
    } catch (e) {
      // Ignore import errors
    }
  }
}

/// Dashboard konum veri modeli
class DashboardLocationData {
  final bool hasLocation;
  final String? userAddress;
  final double? userLat;
  final double? userLng;
  final DateTime? lastUpdated;

  DashboardLocationData({
    required this.hasLocation,
    this.userAddress,
    this.userLat,
    this.userLng,
    this.lastUpdated,
  });
}

