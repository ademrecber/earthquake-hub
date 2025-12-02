import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/earthquake_api_service.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import 'alert_notification_service.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import 'earthquake_history_service.dart';
import 'alert_criteria_storage.dart';
import '../../../notifications/core/notification_engine.dart';
import '../../../notifications/core/notification_context.dart';
import '../../../notifications/modules/earthquake_alert_notification_module.dart';

class LiveEarthquakeMonitor {
  static const String _alertCriteriaKey = 'alert_criteria';
  static const String _alertHistoryKey = 'alert_history';

  static LiveEarthquakeMonitor? _instance;
  static LiveEarthquakeMonitor get instance =>
      _instance ??= LiveEarthquakeMonitor._();

  LiveEarthquakeMonitor._();

  final AlertNotificationService _notificationService =
      AlertNotificationService();
  Timer? _monitorTimer;
  bool _isMonitoring = false;
  DateTime _lastCheckTime = DateTime.now().subtract(const Duration(minutes: 5));

  // Alert stream for real-time UI updates
  final StreamController<EarthquakeAlert> _alertController =
      StreamController<EarthquakeAlert>.broadcast();
  Stream<EarthquakeAlert> get alertStream => _alertController.stream;

  // PERFORMANCE: Cache for criteria and locations (refresh every 30 seconds)
  AlertCriteria? _cachedCriteria;
  List<Map<String, dynamic>>? _cachedLocations;
  DateTime? _cacheTimestamp;
  static const _cacheValidityDuration = Duration(seconds: 30);

  /// Initialize the monitor
  Future<void> initialize() async {
    await _notificationService.initialize();
  }

  /// Start monitoring like Deprem Ağı
  Future<void> startMonitoring() async {
    if (_isMonitoring) return;

    _isMonitoring = true;

    // CRITICAL: Uygulama açıldığında geçmiş depremleri kontrol et
    // PersistentEarthquakeMonitor'un lastCheck zamanını kullan
    await _checkForMissedEarthquakes();

    // Check immediately
    await _checkForNewEarthquakes();

    // OPTIMIZE: Cloud Functions zaten 15-30 saniyede bir kontrol yapıyor
    // Client-side'da 15 saniye yeterli (API yükünü azaltır, pil dostu)
    // Cloud Functions: 15-30 saniye → Client-side: 15 saniye = toplam ~15-30 saniye erken uyarı
    _monitorTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      _checkForNewEarthquakes();
    });
  }

  /// Check for missed earthquakes when app is opened
  /// Uygulama kapalıyken kaçırılan depremleri kontrol et
  Future<void> _checkForMissedEarthquakes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheckMillis = prefs.getInt('persistent_last_check') ?? 0;

      if (lastCheckMillis == 0) {
        // İlk çalıştırma - geçmiş deprem kontrolü yapma
        return;
      }

      final lastCheck = DateTime.fromMillisecondsSinceEpoch(lastCheckMillis);
      final now = DateTime.now();

      // Son 1 saat içindeki depremleri kontrol et (çok eski depremler için bildirim gönderme)
      final checkStart = now.subtract(const Duration(hours: 1));
      final actualStart =
          lastCheck.isBefore(checkStart) ? checkStart : lastCheck;

      final criteria = await _getAlertCriteria();
      if (!criteria.isActive) {
        return;
      }

      final userLocations = await _getUserLocations();
      if (userLocations.isEmpty) {
        return;
      }

      // Fetch earthquakes from the last check time
      // OPTIMIZE: Merkezi API servisi kullan
      final apiService = EarthquakeApiService();
      final dataSource = await _determineDataSource(userLocations);

      final List<EarthquakeEntity> earthquakes = [];

      // Kullanıcının seçtiği API'ye göre çek
      if (dataSource == 'AFAD' || dataSource == 'AUTO') {
        try {
          final afadEarthquakes = await apiService.fetchAfadV2Realtime(
            minMagnitude: criteria.minMagnitude,
            limit: 50,
            timeRange: now.difference(actualStart),
            forceRefresh: true,
          );
          earthquakes.addAll(afadEarthquakes);
        } catch (e) {
          // AFAD hatası - devam et
        }
      }

      if (dataSource == 'USGS' || dataSource == 'AUTO') {
        try {
          final usgsEarthquakes = await apiService.getEarthquakes(
            minMagnitude: criteria.minMagnitude,
            country: userLocations.isNotEmpty &&
                    _isTurkey(
                        userLocations.first['lat'], userLocations.first['lng'])
                ? 'TR'
                : 'GLOBAL',
            networks: ['USGS'],
            forceRefresh: true,
          );
          earthquakes.addAll(usgsEarthquakes);
        } catch (e) {
          // USGS hatası - devam et
        }
      }

      // Filter earthquakes that match criteria
      final missedEarthquakes = earthquakes.where((eq) {
        return eq.dateTime.isAfter(actualStart) &&
            eq.magnitude >= criteria.minMagnitude &&
            !eq.id.contains('test_');
      }).toList();

      // Process missed earthquakes
      for (final earthquake in missedEarthquakes) {
        final isProcessed = await EarthquakeHistoryService.instance
            .isEarthquakeProcessed(earthquake.id);
        if (isProcessed) continue;

        await _processEarthquake(earthquake, criteria, userLocations);
      }
    } catch (e) {
      // Error checking missed earthquakes - continue silently
    }
  }

  /// Stop monitoring
  Future<void> stopMonitoring() async {
    _isMonitoring = false;
    _monitorTimer?.cancel();
    _monitorTimer = null;
  }

  /// Check for new earthquakes
  Future<void> _checkForNewEarthquakes() async {
    try {
      final criteria = await _getAlertCriteria();
      if (!criteria.isActive) {
        return;
      }

      final userLocations = await _getUserLocations();

      if (userLocations.isEmpty) {
        return;
      }

      // Fetch latest earthquakes
      final earthquakes = await _fetchLatestEarthquakes();

      // Filter new earthquakes since last check
      final newEarthquakes = earthquakes
          .where((eq) =>
              eq.dateTime.isAfter(_lastCheckTime) &&
              eq.magnitude >= criteria.minMagnitude)
          .toList();

      if (newEarthquakes.isNotEmpty) {
        for (final earthquake in newEarthquakes) {
          await _processEarthquake(earthquake, criteria, userLocations);
        }

        _lastCheckTime = DateTime.now();
      }
    } catch (e) {
      // Silently handle earthquake check errors
    }
  }

  /// Fetch latest earthquakes
  /// OPTIMIZE: Merkezi API servisi kullan (cache ile)
  /// Kullanıcının seçtiği API'ye göre (konum bazlı otomatik)
  Future<List<EarthquakeEntity>> _fetchLatestEarthquakes() async {
    try {
      final apiService = EarthquakeApiService();
      final List<EarthquakeEntity> allEarthquakes = [];

      // Kullanıcının konumuna göre API seç (otomatik)
      final userLocations = await _getUserLocations();
      final dataSource = await _determineDataSource(userLocations);
      final criteria = await AlertCriteriaStorage.load(); // CRITICAL FIX: Kullanıcı kriterlerini yükle

      // AFAD v2 - Türkiye için
      if (dataSource == 'AFAD' || dataSource == 'AUTO') {
        try {
          final afadEarthquakes = await apiService.fetchAfadV2Realtime(
            minMagnitude: criteria.minMagnitude, // CRITICAL FIX: Kullanıcı kriterlerini kullan
            limit: 50,
            forceRefresh: true, // Live monitor için her zaman fresh data
          );
          allEarthquakes.addAll(afadEarthquakes);
        } catch (e) {
          // AFAD hatası - devam et
        }
      }

      // USGS - Global veya kullanıcı USGS seçmişse
      if (dataSource == 'USGS' || dataSource == 'AUTO') {
        try {
          final usgsEarthquakes = await apiService.getEarthquakes(
            minMagnitude: criteria.minMagnitude, // CRITICAL FIX: Kullanıcı kriterlerini kullan
            country: userLocations.isNotEmpty &&
                    _isTurkey(
                        userLocations.first['lat'], userLocations.first['lng'])
                ? 'TR'
                : 'GLOBAL',
            networks: ['USGS'],
            forceRefresh: true, // Live monitor için her zaman fresh data
          );
          allEarthquakes.addAll(usgsEarthquakes);
        } catch (e) {
          // USGS hatası - devam et
        }
      }

      // Duplicate kontrolü ve sıralama
      final uniqueEarthquakes = <String, EarthquakeEntity>{};
      for (final eq in allEarthquakes) {
        final key =
            '${eq.latitude}_${eq.longitude}_${eq.magnitude}_${eq.dateTime.millisecondsSinceEpoch ~/ 60000}';
        uniqueEarthquakes[key] = eq;
      }

      final result = uniqueEarthquakes.values.toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

      return result.take(50).toList();
    } catch (e) {
      return [];
    }
  }

  /// Kullanıcının konumuna göre data source belirle
  /// CRITICAL: TÜM aktif konumlar TR ise otomatik AFAD, değilse USGS (GLOBAL sistem)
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

    // Tüm konumlar TR ise AFAD, değilse USGS (global sistem)
    return allLocationsAreTurkey ? 'AFAD' : 'USGS';
  }

  /// Türkiye sınırları içinde mi kontrol et
  bool _isTurkey(double lat, double lng) {
    const minLat = 36.0;
    const maxLat = 42.0;
    const minLng = 26.0;
    const maxLng = 45.0;
    return lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;
  }

  /// Process earthquake and check if alert needed
  /// ERKEN UYARI: Sadece 3 dakikadan yeni depremler için bildirim gönder
  Future<void> _processEarthquake(
    EarthquakeEntity earthquake,
    AlertCriteria criteria,
    List<Map<String, dynamic>> userLocations,
  ) async {
    final ageMinutes = DateTime.now().difference(earthquake.dateTime).inMinutes;
    // ERKEN UYARI: 3 dakikadan eski depremler için bildirim gönderme
    if (ageMinutes > 3) {
      return;
    }

    // MULTI-LOCATION: Her konum için ayrı ayrı kontrol et ve bildirim gönder
    // Kullanıcı farklı konumlar için (kardeş, dede, kendisi) ayrı bildirim almak istiyor
    for (final location in userLocations) {
      final distance = Geolocator.distanceBetween(
            location['lat'],
            location['lng'],
            earthquake.latitude,
            earthquake.longitude,
          ) /
          1000; // Convert to km

      // Bu konum için kriterlere uyuyor mu?
      if (distance <= criteria.maxDistanceKm) {
        final alert = EarthquakeAlert(
          // Her konum için unique ID (aynı deprem için farklı konumlar = farklı alert)
          id: '${earthquake.latitude}_${earthquake.longitude}_${earthquake.dateTime.millisecondsSinceEpoch}_${location['name']}',
          earthquake: earthquake,
          distanceFromUserKm: distance,
          nearestLocationName: location['name'],
          alertTime: DateTime.now(),
          severity: AlertSeverityExtension.fromMagnitude(earthquake.magnitude),
          wasNotificationSent: false,
          wasSoundPlayed: false,
          wasVibrationTriggered: false,
          timestamp: DateTime.now(),
          message:
              'M${earthquake.magnitude} deprem ${location['name']} yakınında',
        );

        // Bu konum için bildirim gönder
        await _triggerAlert(alert, criteria);
        // break KALDIRILDI - her konum için ayrı bildirim gönderilmeli
      }
    }
  }

  /// Trigger alert (notification, sound, vibration)
  /// MODÜLER: NotificationEngine kullanarak merkezi bildirim sistemi ile entegre
  /// 
  /// CRITICAL: Duplicate kontrolü alert ID bazlı yapılmalı (her konum için ayrı alert)
  /// Deprem ID bazlı kontrol yaparsak, sadece ilk konum için bildirim gönderilir!
  Future<void> _triggerAlert(
      EarthquakeAlert alert, AlertCriteria criteria) async {
    try {
      // CRITICAL FIX: Alert ID bazlı duplicate kontrolü (her konum için ayrı alert)
      // Deprem ID değil, alert ID kontrol edilmeli çünkü her konum için farklı alert oluşturuluyor
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(alert.id); // alert.id, alert.earthquake.id değil!
      if (isProcessed) {
        if (kDebugMode) {
          print('⚠️ LiveEarthquakeMonitor: Alert already processed: ${alert.id}');
        }
        return; // Already processed - don't send alert again
      }

      // Mark as processed immediately to prevent duplicates (alert ID bazlı)
      await EarthquakeHistoryService.instance
          .markEarthquakeAsProcessed(alert.id); // alert.id, alert.earthquake.id değil!

      // ERKEN UYARI: Canlı deprem kontrolü
      // LiveEarthquakeMonitor = YENİ KEŞFEDİLMİŞ depremler = Her zaman canlı (3 dakikaya kadar)
      final now = DateTime.now();
      final quakeTime = alert.earthquake.dateTime;
      final ageMinutes = now.difference(quakeTime).inMinutes;

      // ERKEN UYARI: Canlı deprem mi? (son 3 dakika içinde)
      // 3 dakikadan sonra artık canlı deprem sayılmaz - bildirim gönderilmez
      // Erken uyarı sistemi = deprem olduğu anda veya çok kısa süre içinde (MAX 3 dakika)
      final isLiveEarthquake = ageMinutes <= 3;

      // Send to UI stream (for live widget)
      _alertController.add(alert);

      // MODÜLER: NotificationEngine kullanarak merkezi bildirim sistemi ile entegre
      // Bu sayede hem push notification hem de full-screen alert gösterilir
      await NotificationEngine.instance.dispatchPayload(
        EarthquakeAlertNotificationModule.moduleType,
        alert,
        context: NotificationContext(
          source: NotificationSource
              .firestoreRealtime, // Live monitor kaynağı (firestoreRealtime kullan)
          isBackground: false, // Live monitor foreground'da çalışır
          metadata: {
            'criteria': criteria,
            'forceFullScreen':
                isLiveEarthquake, // Canlı depremler için tam ekran
            'isNewlyDiscovered': isLiveEarthquake, // Yeni keşfedilmiş flag
            'earthquakeAgeMinutes': ageMinutes, // Deprem yaşı (log için)
          },
        ),
      );

      // Save to history
      await _saveAlertToHistory(alert.copyWith(
        wasNotificationSent: true,
        wasSoundPlayed: isLiveEarthquake,
        wasVibrationTriggered: isLiveEarthquake,
      ));
    } catch (e) {
      // Silently handle alert trigger errors
      if (kDebugMode) {
        print('⚠️ LiveEarthquakeMonitor _triggerAlert error: $e');
      }
    }
  }

  /// Get user locations with cache (PERFORMANCE OPTIMIZATION)
  Future<List<Map<String, dynamic>>> _getUserLocations() async {
    try {
      // PERFORMANCE: Cache kontrolü - 30 saniye içinde cache'den döndür
      final now = DateTime.now();
      if (_cachedLocations != null &&
          _cacheTimestamp != null &&
          now.difference(_cacheTimestamp!) < _cacheValidityDuration) {
        return _cachedLocations!;
      }

      final multiLocationService =
          MultiLocationService(MultiLocationRepositoryImpl());
      final activeLocations = await multiLocationService.getActiveLocations();

      List<Map<String, dynamic>> result;

      if (activeLocations.isEmpty) {
        // Fallback to saved location
        final prefs = await SharedPreferences.getInstance();
        final lat = prefs.getDouble('user_latitude');
        final lng = prefs.getDouble('user_longitude');
        final address = prefs.getString('user_address');

        if (lat != null && lng != null) {
          result = [
            {'lat': lat, 'lng': lng, 'name': address ?? 'Mevcut Konum'}
          ];
        } else {
          result = [];
        }
      } else {
        result = activeLocations
            .map((l) => {
                  'lat': l.latitude,
                  'lng': l.longitude,
                  'name': l.name,
                })
            .toList();
      }

      // Cache'e kaydet
      _cachedLocations = result;
      _cacheTimestamp = now;
      return result;
    } catch (e) {
      return [];
    }
  }

  /// Get alert criteria with cache (PERFORMANCE OPTIMIZATION)
  Future<AlertCriteria> _getAlertCriteria() async {
    try {
      // PERFORMANCE: Cache kontrolü - 30 saniye içinde cache'den döndür
      final now = DateTime.now();
      if (_cachedCriteria != null &&
          _cacheTimestamp != null &&
          now.difference(_cacheTimestamp!) < _cacheValidityDuration) {
        return _cachedCriteria!;
      }

      final prefs = await SharedPreferences.getInstance();
      final criteriaJson = prefs.getString(_alertCriteriaKey);

      if (criteriaJson != null) {
        final criteria = AlertCriteria.fromJson(json.decode(criteriaJson));
        // Cache'e kaydet
        _cachedCriteria = criteria;
        _cacheTimestamp = now;
        return criteria;
      }

      final defaultCriteria = AlertCriteria.defaultCriteria;
      // Cache'e kaydet
      _cachedCriteria = defaultCriteria;
      _cacheTimestamp = now;
      return defaultCriteria;
    } catch (e) {
      final defaultCriteria = AlertCriteria.defaultCriteria;
      _cachedCriteria = defaultCriteria;
      _cacheTimestamp = DateTime.now();
      return defaultCriteria;
    }
  }

  /// Save alert criteria
  Future<void> saveAlertCriteria(AlertCriteria criteria) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_alertCriteriaKey, json.encode(criteria.toJson()));

      // Restart monitoring with new criteria
      if (_isMonitoring) {
        await stopMonitoring();
        await startMonitoring();
      }
    } catch (e) {
      // Error saving criteria
    }
  }

  /// Save alert to history
  Future<void> _saveAlertToHistory(EarthquakeAlert alert) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_alertHistoryKey) ?? '[]';
      final history = List<Map<String, dynamic>>.from(json.decode(historyJson));

      history.insert(0, alert.toJson());

      // Keep only last 50 alerts
      if (history.length > 50) {
        history.removeRange(50, history.length);
      }

      await prefs.setString(_alertHistoryKey, json.encode(history));
    } catch (e) {
      // Error saving alert history
    }
  }

  /// Get alert history
  Future<List<EarthquakeAlert>> getAlertHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_alertHistoryKey) ?? '[]';
      final history = List<Map<String, dynamic>>.from(json.decode(historyJson));

      return history.map((json) => EarthquakeAlert.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  bool get isMonitoring => _isMonitoring;

  void dispose() {
    _alertController.close();
    _monitorTimer?.cancel();
  }
}
