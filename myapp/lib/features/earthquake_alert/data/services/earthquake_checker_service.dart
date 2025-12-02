import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../../core/services/earthquake_api_service.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import 'earthquake_history_service.dart';

/// Centralized service for fetching and checking earthquakes against user criteria.
/// Used by both BackgroundAlertService and LiveEarthquakeMonitor to avoid code duplication.
class EarthquakeCheckerService {
  static final EarthquakeCheckerService _instance = EarthquakeCheckerService._internal();
  factory EarthquakeCheckerService() => _instance;
  EarthquakeCheckerService._internal();

  final EarthquakeApiService _apiService = EarthquakeApiService();

  /// Checks for new earthquakes and returns a list of alerts to be triggered.
  /// 
  /// [checkIntervalMinutes]: How far back to check for "new" earthquakes (default 3 mins for alerts).
  Future<List<EarthquakeAlert>> checkAndGetAlerts({
    int checkIntervalMinutes = 3,
    bool forceRefresh = true,
  }) async {
    try {
      final criteria = await _getAlertCriteria();
      if (!criteria.isActive) return [];

      final userLocations = await _getUserLocations();
      if (userLocations.isEmpty) return [];

      // 1. Fetch Earthquakes
      final earthquakes = await _fetchRecentEarthquakes(userLocations, forceRefresh: forceRefresh);
      
      // 2. Save to history (mark seen)
      await EarthquakeHistoryService.instance.saveEarthquakesToHistory(earthquakes);

      // 3. Filter for NEW alerts
      final alerts = <EarthquakeAlert>[];
      final now = DateTime.now();
      final checkStartTime = now.subtract(Duration(minutes: checkIntervalMinutes));

      for (final eq in earthquakes) {
        // Age check
        if (eq.dateTime.isBefore(checkStartTime)) continue;

        // Magnitude check
        if (eq.magnitude < criteria.minMagnitude) continue;

        // Already processed check
        if (await EarthquakeHistoryService.instance.isEarthquakeProcessed(eq.id)) continue;

        // Distance check for each user location
        for (final location in userLocations) {
          final distance = Geolocator.distanceBetween(
                location['lat'],
                location['lng'],
                eq.latitude,
                eq.longitude,
              ) /
              1000; // to km

          if (distance <= criteria.maxDistanceKm) {
            // Match found! Create alert
            final alert = EarthquakeAlert(
              id: '${eq.latitude}_${eq.longitude}_${eq.dateTime.millisecondsSinceEpoch}',
              earthquake: eq,
              distanceFromUserKm: distance,
              nearestLocationName: location['name'],
              alertTime: now,
              severity: AlertSeverityExtension.fromMagnitude(eq.magnitude),
              wasNotificationSent: false,
              wasSoundPlayed: false,
              wasVibrationTriggered: false,
              timestamp: now,
              message: AlertSeverityExtension.fromMagnitude(eq.magnitude).displayName,
            );
            
            alerts.add(alert);
            break; // One alert per earthquake is enough
          }
        }
      }

      return alerts;
    } catch (e) {
      // Log error
      return [];
    }
  }

  /// Fetches recent earthquakes based on user locations (Smart Source Selection)
  Future<List<EarthquakeEntity>> _fetchRecentEarthquakes(
    List<Map<String, dynamic>> userLocations, {
    bool forceRefresh = true,
  }) async {
    try {
      final List<EarthquakeEntity> allEarthquakes = [];
      final dataSource = _determineDataSource(userLocations);

      // AFAD v2 (Turkey)
      if (dataSource == 'AFAD' || dataSource == 'AUTO') {
        try {
          final afadV2 = await _apiService.fetchAfadV2Realtime(
            minMagnitude: 2.0,
            limit: 30,
            forceRefresh: forceRefresh,
          );
          allEarthquakes.addAll(afadV2);
        } catch (_) {}
      }

      // USGS (Global)
      if (dataSource == 'USGS' || dataSource == 'AUTO') {
        try {
          final usgs = await _apiService.getEarthquakes(
            minMagnitude: 4.0,
            country: 'GLOBAL',
            networks: ['USGS'],
            forceRefresh: forceRefresh,
          );
          allEarthquakes.addAll(usgs);
        } catch (_) {}
      }
      
      // Fallback: If AFAD fails but we are in Turkey, try standard AFAD
      if ((dataSource == 'AFAD' || dataSource == 'AUTO') && allEarthquakes.isEmpty) {
         try {
          final afad = await _apiService.getEarthquakes(
            minMagnitude: 3.0,
            country: 'TR',
            networks: ['AFAD'],
            forceRefresh: forceRefresh,
          );
          allEarthquakes.addAll(afad);
        } catch (_) {}
      }

      // Deduplicate and Sort
      final uniqueMap = <String, EarthquakeEntity>{};
      for (final eq in allEarthquakes) {
        // Create unique key based on location and magnitude and approximate time
        final key = '${eq.latitude}_${eq.longitude}_${eq.magnitude}_${eq.dateTime.millisecondsSinceEpoch ~/ 60000}';
        uniqueMap[key] = eq;
      }

      final result = uniqueMap.values.toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

      return result.take(50).toList();
    } catch (e) {
      return [];
    }
  }

  String _determineDataSource(List<Map<String, dynamic>> locations) {
    if (locations.isEmpty) return 'USGS';
    
    bool allTurkey = true;
    for (final loc in locations) {
      if (!_isTurkey(loc['lat'], loc['lng'])) {
        allTurkey = false;
        break;
      }
    }
    return allTurkey ? 'AFAD' : 'USGS';
  }

  bool _isTurkey(double lat, double lng) {
    return lat >= 36.0 && lat <= 42.0 && lng >= 26.0 && lng <= 45.0;
  }

  Future<List<Map<String, dynamic>>> _getUserLocations() async {
    try {
      // 1. Try MultiLocationService
      final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      final activeLocations = await multiLocationService.getActiveLocations();

      if (activeLocations.isNotEmpty) {
        return activeLocations.map((l) => {
          'lat': l.latitude,
          'lng': l.longitude,
          'name': l.name,
        }).toList();
      }

      // 2. Fallback to SharedPrefs
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('user_latitude');
      final lng = prefs.getDouble('user_longitude');
      final address = prefs.getString('user_address');

      if (lat != null && lng != null) {
        return [{
          'lat': lat,
          'lng': lng,
          'name': address ?? 'Mevcut Konum',
        }];
      }
      
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<AlertCriteria> _getAlertCriteria() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final criteriaJson = prefs.getString('alert_criteria');
      if (criteriaJson != null) {
        return AlertCriteria.fromJson(json.decode(criteriaJson));
      }
      return AlertCriteria.defaultCriteria;
    } catch (_) {
      return AlertCriteria.defaultCriteria;
    }
  }
}

