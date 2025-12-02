import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/saved_location.dart';
import '../../domain/repositories/multi_location_repository.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../../core/premium/feature_gate_service.dart';
import '../../../earthquake_alert/data/services/alert_subscription_sync_service.dart';
import '../../../../core/services/service_locator.dart';
import '../../../group_system/data/services/group_location_service.dart';

class MultiLocationService {
  final MultiLocationRepository _repository;

  MultiLocationService(this._repository);

  Future<List<SavedLocation>> getAllLocations() async {
    return await _repository.getAllLocations();
  }

  Future<void> addLocation({
    required String name,
    required double latitude,
    required double longitude,
    required LocationType type,
  }) async {
    // Check location limit for free users
    final existingLocations = await _repository.getAllLocations();
    final isPremium = await _checkPremiumStatus();

    if (!isPremium && existingLocations.length >= 2) {
      throw Exception(
          'Free users can only add 2 locations. Upgrade to Premium for unlimited locations.');
    }

    // Validate location
    if (name.trim().isEmpty) {
      throw Exception('Location name cannot be empty');
    }

    if (latitude < -90 || latitude > 90) {
      throw Exception('Invalid latitude');
    }

    if (longitude < -180 || longitude > 180) {
      throw Exception('Invalid longitude');
    }

    // Check for duplicates
    final isDuplicate = existingLocations.any((location) =>
        location.name.toLowerCase() == name.toLowerCase().trim() ||
        (_calculateDistance(
              location.latitude,
              location.longitude,
              latitude,
              longitude,
            ) <
            0.1)); // Less than 100 meters

    if (isDuplicate) {
      throw Exception('Location already exists');
    }

    final location = SavedLocation(
      id: _generateId(),
      name: name.trim(),
      latitude: latitude,
      longitude: longitude,
      type: type,
      isActive: true,
      createdAt: DateTime.now(),
    );

    await _repository.saveLocation(location);

    // Update main user location if this is the first location or set as active
    await _updateMainUserLocation(location);

    // CRITICAL: Konum eklendiğinde otomatik dataSource kontrolü yap
    // Tüm aktif konumlar TR ise otomatik olarak AFAD'a geç
    await _checkAndUpdateDataSource();

    // CRITICAL: Konum eklendiğinde Firebase'e sync et
    // Böylece Firebase Functions yeni konumlara göre push gönderebilir
    try {
      await AlertSubscriptionSyncService.instance.syncFromDevice();
    } catch (_) {
      // Sync hatası - kritik değil
    }
  }

  Future<void> _updateMainUserLocation(SavedLocation location) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('user_latitude', location.latitude);
      await prefs.setDouble('user_longitude', location.longitude);
      await prefs.setString('user_address', location.name);
      await prefs.setInt(
          'location_updated_at', DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Silent fail - not critical
    }
  }

  Future<void> updateLocation(SavedLocation location) async {
    await _repository.updateLocation(location);

    // Eğer güncellenen konum aktif konumsa, SharedPreferences'ı da güncelle
    final activeLocation = await _repository.getActiveLocation();
    if (activeLocation != null && activeLocation.id == location.id) {
      await _updateMainUserLocation(location);
    }

    // CRITICAL: Konum güncellendiğinde Firebase'e sync et
    try {
      await AlertSubscriptionSyncService.instance.syncFromDevice();
    } catch (_) {
      // Sync hatası - kritik değil
    }
  }

  Future<void> deleteLocation(String id) async {
    await _repository.deleteLocation(id);

    // CRITICAL: Konum silindiğinde grup üyelerinden geçersiz konum referanslarını temizle
    try {
      // Service locator üzerinden GroupLocationService'i al (opsiyonel - eğer kayıtlıysa)
      if (sl.isRegistered<GroupLocationService>()) {
        final groupLocationService = sl<GroupLocationService>();
        await groupLocationService.cleanupInvalidLocationReferences(id);
      }
    } catch (_) {
      // Grup sistemi modülü yüklenmemiş olabilir - kritik değil
    }

    // CRITICAL: Konum silindiğinde otomatik dataSource kontrolü yap
    // Tüm aktif konumlar TR ise otomatik olarak AFAD'a geç
    await _checkAndUpdateDataSource();

    // CRITICAL: Konum silindiğinde Firebase'e sync et
    try {
      await AlertSubscriptionSyncService.instance.syncFromDevice();
    } catch (_) {
      // Sync hatası - kritik değil
    }
  }

  Future<void> toggleLocationActive(String id) async {
    await _repository.toggleLocationActive(id);

    // CRITICAL: Konum aktif/pasif değiştiğinde otomatik dataSource kontrolü yap
    // Tüm aktif konumlar TR ise otomatik olarak AFAD'a geç
    await _checkAndUpdateDataSource();

    // CRITICAL: Konum aktif/pasif değiştiğinde Firebase'e sync et
    try {
      await AlertSubscriptionSyncService.instance.syncFromDevice();
    } catch (_) {
      // Sync hatası - kritik değil
    }
  }

  Future<SavedLocation?> getActiveLocation() async {
    return await _repository.getActiveLocation();
  }

  Future<void> setActiveLocation(String id) async {
    await _repository.setActiveLocation(id);

    // Update main user location when active location changes
    final activeLocation = await _repository.getActiveLocation();
    if (activeLocation != null) {
      await _updateMainUserLocation(activeLocation);
      
      // CRITICAL: Aktif konum değiştiğinde timestamp'i güncelle
      // Böylece dashboard konum değişikliğini algılayabilir
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          'location_updated_at', DateTime.now().millisecondsSinceEpoch);
      
      // CRITICAL: Konum değiştiğinde Firebase'e sync et
      try {
        await AlertSubscriptionSyncService.instance.syncFromDevice();
      } catch (_) {
        // Sync hatası - kritik değil
      }
    }
  }

  Future<List<SavedLocation>> getLocationsByType(LocationType type) async {
    final locations = await _repository.getAllLocations();
    return locations.where((l) => l.type == type).toList();
  }

  Future<List<SavedLocation>> getActiveLocations() async {
    final locations = await _repository.getAllLocations();
    return locations.where((l) => l.isActive).toList();
  }

  Future<void> importExistingUserLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('user_latitude');
      final lng = prefs.getDouble('user_longitude');
      final address = prefs.getString('user_address');

      if (lat == null || lng == null) return;

      final locationName =
          (address != null && address.isNotEmpty) ? address : 'Mevcut Konum';

      final existingLocations = await _repository.getAllLocations();

      // 1) If an identical location already exists, just keep it active.
      final existingIndex = existingLocations.indexWhere(
        (location) =>
            _calculateDistance(
                location.latitude, location.longitude, lat, lng) <
            0.05,
      );

      if (existingIndex != -1) {
        final existing = existingLocations[existingIndex].copyWith(
          name: locationName,
          latitude: lat,
          longitude: lng,
          createdAt: DateTime.now(),
          isActive: true,
        );
        await _repository.updateLocation(existing);
        await _repository.setActiveLocation(existing.id);
        await _updateMainUserLocation(existing);
        return;
      }

      // 2) Update the current active location to prevent creating duplicates.
      final activeLocation = await _repository.getActiveLocation();
      if (activeLocation != null) {
        final updatedActive = activeLocation.copyWith(
          name: locationName,
          latitude: lat,
          longitude: lng,
          createdAt: DateTime.now(),
          isActive: true,
        );
        await _repository.updateLocation(updatedActive);
        await _repository.setActiveLocation(updatedActive.id);
        await _updateMainUserLocation(updatedActive);
        return;
      }

      // 3) No active location. If user can add a new slot, use it.
      final canAddMore = await canAddMoreLocations();
      if (canAddMore) {
        await addLocation(
          name: locationName,
          latitude: lat,
          longitude: lng,
          type: LocationType.home,
        );
        return;
      }

      // 4) Free users at limit: replace the oldest saved location with the new coordinates.
      if (existingLocations.isNotEmpty) {
        existingLocations.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        final toReplace = existingLocations.first.copyWith(
          name: locationName,
          latitude: lat,
          longitude: lng,
          createdAt: DateTime.now(),
          isActive: true,
        );
        await _repository.updateLocation(toReplace);
        await _repository.setActiveLocation(toReplace.id);
        await _updateMainUserLocation(toReplace);
      }
    } catch (e) {
      // Silent fail - not critical
    }
  }

  String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() +
        Random().nextInt(1000).toString();
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371; // km

    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (pi / 180);
  }

  Future<bool> _checkPremiumStatus() async {
    // Reload premium status to ensure it's current
    await PremiumManager.instance.loadPremiumStatus();
    return PremiumManager.instance.isPremium;
  }

  Future<bool> canAddMoreLocations() async {
    // Use FeatureGateService for premium control
    return await FeatureGateService.canAddMoreLocations();
  }

  int getLocationLimit() {
    return 2; // Free users: 2 locations
  }

  /// Tüm aktif konumları kontrol et ve dataSource'u otomatik güncelle
  /// CRITICAL: Tüm aktif konumlar TR ise otomatik AFAD, değilse USGS
  /// Bu fonksiyon sadece Firebase sync için kullanılır, dataSource otomatik belirlenir
  /// Manuel seçim yok - tamamen otomatik
  Future<void> _checkAndUpdateDataSource() async {
    try {
      // Aktif konumları al
      final activeLocations = await getActiveLocations();

      if (activeLocations.isEmpty) {
        return; // Konum yoksa işlem yapma
      }

      // TÜM aktif konumların TR olup olmadığını kontrol et
      bool allLocationsAreTurkey = true;

      for (final location in activeLocations) {
        if (!_isTurkey(location.latitude, location.longitude)) {
          allLocationsAreTurkey = false;
          break;
        }
      }

      // DataSource otomatik belirlenir (Firebase sync sırasında _determineDataSource kullanılır)
      // GLOBAL SİSTEM: TR harici konum seçilirse USGS seçilir (global sistem için)
      // Burada sadece log için kontrol ediyoruz
      if (kDebugMode) {
        if (allLocationsAreTurkey) {
          print(
              '✅ Tüm aktif konumlar TR - dataSource otomatik olarak AFAD olacak');
        } else {
          print(
              '🌍 En az bir konum TR değil (GLOBAL) - dataSource otomatik olarak USGS olacak');
        }
      }
    } catch (e) {
      // Hata durumunda sessizce devam et
      if (kDebugMode) {
        print('⚠️ _checkAndUpdateDataSource hatası: $e');
      }
    }
  }

  /// Türkiye sınırları içinde mi kontrol et
  bool _isTurkey(double lat, double lng) {
    const minLat = 36.0;
    const maxLat = 42.0;
    const minLng = 26.0;
    const maxLng = 45.0;
    return lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;
  }
}
