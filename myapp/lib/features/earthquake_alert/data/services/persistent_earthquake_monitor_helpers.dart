import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../../../earthquake/data/datasources/earthquake_remote_datasource.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import 'earthquake_history_service.dart';
import 'persistent_earthquake_monitor.dart';
import '../../../notifications/core/notification_engine.dart';
import '../../../notifications/core/notification_context.dart';
import '../../../notifications/modules/earthquake_alert_notification_module.dart';

/// Helper functions for PersistentEarthquakeMonitor
/// Separated for modularity (PROJECT_PLAN.md: max 200 lines per file)

/// Check for new earthquakes and trigger alerts
/// MERKEZI: NotificationEngine kullanarak merkezi bildirim sistemi ile entegre
Future<void> checkForNewEarthquakesInBackground(
  ServiceInstance service,
) async {
  try {
    // Get alert criteria
    final prefs = await SharedPreferences.getInstance();
    final criteriaJson =
        prefs.getString(PersistentEarthquakeMonitor.alertCriteriaKey);

    if (criteriaJson == null) {
      return; // No criteria set
    }

    final criteria = AlertCriteria.fromJson(json.decode(criteriaJson));

    // Check if alerts are active
    if (!criteria.isActive) {
      return; // Alerts disabled
    }

    // Get last check time
    final lastCheckMillis =
        prefs.getInt(PersistentEarthquakeMonitor.lastCheckKey) ?? 0;
    // İlk çalıştırmada son 1 saat içindeki depremleri kontrol et
    final lastCheck = lastCheckMillis == 0
        ? DateTime.now().subtract(const Duration(hours: 1))
        : DateTime.fromMillisecondsSinceEpoch(lastCheckMillis);

    // Get user locations
    final userLocations = await getUserLocationsForMonitoring();
    if (userLocations.isEmpty) {
      return; // No locations set
    }

    // Fetch recent earthquakes
    final earthquakes = await fetchRecentEarthquakesForMonitoring();

    // Filter new earthquakes (only those after last check)
    final newEarthquakes = earthquakes.where((eq) {
      return eq.dateTime.isAfter(lastCheck) &&
          eq.magnitude >= criteria.minMagnitude &&
          !eq.id.contains('test_');
    }).toList();

    if (newEarthquakes.isEmpty) {
      // Update notification with last check time
      service.invoke('update', {
        'title': 'Earthquake Hub',
        'content':
            'Son kontrol: ${DateTime.now().toString().substring(11, 19)} - Yeni deprem yok',
      });
      return;
    }

    // Process each new earthquake
    for (final earthquake in newEarthquakes) {
      // Check if already processed
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(earthquake.id);
      if (isProcessed) continue;

      // MULTI-LOCATION: Her konum için ayrı ayrı kontrol et ve bildirim gönder
      // Kullanıcı farklı konumlar için (kardeş, dede, kendisi) ayrı bildirim almak istiyor
      // ERKEN UYARI: 3 dakikadan eski depremler için bildirim gönderme
      final ageMinutes =
          DateTime.now().difference(earthquake.dateTime).inMinutes;
      if (ageMinutes > 3) {
        continue; // Bu deprem çok eski, atla
      }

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
          // Create alert - Her konum için unique ID
          final alert = EarthquakeAlert(
            id: '${earthquake.id}_${earthquake.dateTime.millisecondsSinceEpoch}_${location['name']}',
            earthquake: earthquake,
            distanceFromUserKm: distance,
            nearestLocationName: location['name'],
            alertTime: DateTime.now(),
            severity:
                AlertSeverityExtension.fromMagnitude(earthquake.magnitude),
            wasNotificationSent: false,
            wasSoundPlayed: false,
            wasVibrationTriggered: false,
            timestamp: DateTime.now(),
            message:
                'M${earthquake.magnitude} deprem ${location['name']} yakınında',
          );

          // CRITICAL FIX: Duplicate kontrolü - alert.id bazlı (multi-location için)
          final isProcessed = await EarthquakeHistoryService.instance
              .isEarthquakeProcessed(alert.id);
          if (isProcessed) {
            continue; // Already processed - skip this location
          }

          // Mark as processed immediately to prevent duplicates
          await EarthquakeHistoryService.instance
              .markEarthquakeAsProcessed(alert.id);

          // MERKEZI: NotificationEngine kullanarak merkezi bildirim sistemi ile entegre
          // Bu sayede hem push notification hem de full-screen alert gösterilir
          try {
            await NotificationEngine.instance.dispatchPayload(
              EarthquakeAlertNotificationModule.moduleType,
              alert,
              context: NotificationContext(
                source: NotificationSource.fallback,
                isBackground: true, // Background service
                metadata: {
                  'criteria': criteria,
                  'forceFullScreen': ageMinutes <= 3, // ERKEN UYARI: 3 dakikadan yeni = tam ekran
                  'isNewlyDiscovered': true,
                  'earthquakeAgeMinutes': ageMinutes,
                },
              ),
            );
          } catch (e) {
            // Bildirim gönderme hatası - tekrar dene
            try {
              await Future.delayed(const Duration(milliseconds: 500));
              await NotificationEngine.instance.dispatchPayload(
                EarthquakeAlertNotificationModule.moduleType,
                alert,
                context: NotificationContext(
                  source: NotificationSource.fallback,
                  isBackground: true,
                  metadata: {
                    'criteria': criteria,
                    'forceFullScreen': ageMinutes <= 3,
                    'isNewlyDiscovered': true,
                    'earthquakeAgeMinutes': ageMinutes,
                  },
                ),
              );
            } catch (e2) {
              // İkinci deneme de başarısız - devam et
            }
          }

          // Update notification (son bildirim için)
          service.invoke('update', {
            'title': '🚨 YENİ DEPREM!',
            'content':
                'M${earthquake.magnitude} - ${earthquake.location} (${location['name']}: ${distance.toStringAsFixed(1)}km)',
          });

          // break KALDIRILDI - her konum için ayrı bildirim gönderilmeli
        }
      }

      // Deprem işlendi - history'ye kaydet (bir kez)
      // NOT: Duplicate kontrolü artık alert.id bazlı yapılıyor (her konum için ayrı)
      // Bu yüzden earthquake.id bazlı markEarthquakeAsProcessed kaldırıldı
      try {
        await EarthquakeHistoryService.instance
            .saveEarthquakesToHistory([earthquake]);
      } catch (e) {
        // History save failed - continue silently
      }
    }

    // Update last check time - HER ZAMAN güncelle (hata olsa bile)
    await prefs.setInt(PersistentEarthquakeMonitor.lastCheckKey,
        DateTime.now().millisecondsSinceEpoch);
  } catch (e) {
    // Error checking earthquakes - log error but continue
    // CRITICAL: lastCheck zamanını güncelle ki bir sonraki kontrol doğru olsun
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(PersistentEarthquakeMonitor.lastCheckKey,
          DateTime.now().millisecondsSinceEpoch);
    } catch (e2) {
      // Prefs update failed - continue anyway
    }
  }
}

/// Get user locations for monitoring
Future<List<Map<String, dynamic>>> getUserLocationsForMonitoring() async {
  try {
    final multiLocationService =
        MultiLocationService(MultiLocationRepositoryImpl());
    final activeLocations = await multiLocationService.getActiveLocations();

    if (activeLocations.isEmpty) {
      // Fallback to saved location
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('user_latitude');
      final lng = prefs.getDouble('user_longitude');
      final address = prefs.getString('user_address');

      if (lat != null && lng != null) {
        return [
          {'lat': lat, 'lng': lng, 'name': address ?? 'Mevcut Konum'}
        ];
      }
      return [];
    }

    return activeLocations
        .map((l) => {
              'lat': l.latitude,
              'lng': l.longitude,
              'name': l.name,
            })
        .toList();
  } catch (e) {
    return [];
  }
}

/// Fetch recent earthquakes for monitoring
Future<List<EarthquakeEntity>> fetchRecentEarthquakesForMonitoring() async {
  try {
    final datasource = EarthquakeRemoteDataSourceImpl(dio: Dio());

    // AFAD v2 - En güncel veriler
    final earthquakes = await datasource.fetchAfadV2Realtime(
      minMagnitude: 2.0,
      limit: 50,
    );

    return earthquakes..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  } catch (e) {
    return [];
  }
}
