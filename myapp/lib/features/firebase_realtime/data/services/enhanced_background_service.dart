import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_fcm_service.dart';
import 'websocket_service.dart';
import '../../../earthquake_alert/data/services/alert_notification_service.dart';

class EnhancedBackgroundService {
  static final EnhancedBackgroundService _instance =
      EnhancedBackgroundService._internal();
  factory EnhancedBackgroundService() => _instance;
  EnhancedBackgroundService._internal();

  final Dio _dio = Dio();
  Timer? _pollingTimer;
  StreamSubscription? _webSocketSubscription;
  bool _isRunning = false;

  Future<void> initialize() async {
    // Temporarily disabled due to notification channel issues
    // Will be re-enabled after fixing notification channel configuration
    // await FlutterBackgroundService().configure(
    //   androidConfiguration: AndroidConfiguration(
    //     onStart: onStart,
    //     autoStart: false, // Disabled to avoid notification crashes
    //     isForegroundMode: true,
    //     notificationChannelId: 'earthquake_background',
    //     initialNotificationTitle: 'Earthquake Hub',
    //     initialNotificationContent: 'Deprem takibi aktif',
    //     foregroundServiceNotificationId: 888,
    //   ),
    //   iosConfiguration: IosConfiguration(
    //     autoStart: false, // Disabled to avoid notification crashes
    //     onForeground: onStart,
    //     onBackground: onIosBackground,
    //   ),
    // );
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    final enhancedService = EnhancedBackgroundService();
    await enhancedService._startMonitoring(service);
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  Future<void> _startMonitoring(ServiceInstance service) async {
    _isRunning = true;

    // Initialize services
    await FirebaseFCMService.instance.initialize();
    final webSocketService = WebSocketService();
    final alertService = AlertNotificationService();

    // Start WebSocket connection
    await webSocketService.connect();

    // Listen to WebSocket earthquakes
    _webSocketSubscription = webSocketService.earthquakeStream.listen((data) {
      _processEarthquakeData(data, alertService);
    });

    // Fallback polling every 15 seconds (daha hızlı gerçek zamanlı)
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      if (!_isRunning) {
        timer.cancel();
        return;
      }

      await _pollEarthquakeAPIs(alertService);

      // Update service notification
      service.invoke('update', {
        'title': 'Earthquake Hub',
        'content':
            'Son kontrol: ${DateTime.now().toString().substring(11, 19)}',
      });
    });

    // Handle service stop
    service.on('stopService').listen((event) {
      _stopMonitoring();
      service.stopSelf();
    });
  }

  Future<void> _pollEarthquakeAPIs(
      AlertNotificationService alertService) async {
    try {
      // Check network connectivity
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) return;

      // Poll AFAD API
      await _pollAFAD(alertService);

      // Poll USGS API (backup)
      await _pollUSGS(alertService);
    } catch (e) {
      // Polling error - continue silently
    }
  }

  Future<void> _pollAFAD(AlertNotificationService alertService) async {
    try {
      final response = await _dio.get(
        'https://deprem.afad.gov.tr/apiv2/event/filter',
        queryParameters: {
          'start': DateTime.now()
              .subtract(const Duration(minutes: 5))
              .toIso8601String(),
          'end': DateTime.now().toIso8601String(),
          'minmag': 3.0,
        },
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final earthquakes = response.data['result'] as List?;
        if (earthquakes != null) {
          for (final eq in earthquakes) {
            await _processEarthquakeData(eq, alertService);
          }
        }
      }
    } catch (e) {
      // AFAD polling error - continue silently
    }
  }

  Future<void> _pollUSGS(AlertNotificationService alertService) async {
    try {
      final response = await _dio.get(
        'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_hour.geojson',
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final features = response.data['features'] as List?;
        if (features != null) {
          for (final feature in features) {
            final properties = feature['properties'];
            final geometry = feature['geometry'];

            if (properties != null && geometry != null) {
              final earthquakeData = {
                'magnitude': properties['mag'],
                'location': properties['place'],
                'time': properties['time'],
                'latitude': geometry['coordinates'][1],
                'longitude': geometry['coordinates'][0],
                'depth': geometry['coordinates'][2],
              };

              await _processEarthquakeData(earthquakeData, alertService);
            }
          }
        }
      }
    } catch (e) {
      // USGS polling error - continue silently
    }
  }

  Future<void> _processEarthquakeData(
      Map<String, dynamic> data, AlertNotificationService alertService) async {
    try {
      // Get user alert criteria
      final prefs = await SharedPreferences.getInstance();
      final criteriaJson = prefs.getString('alert_criteria');
      if (criteriaJson == null) return;

      final criteria = jsonDecode(criteriaJson);
      final minMagnitude = criteria['minimumMagnitude'] ?? 4.0;
      final maxDistance = criteria['maxDistance'] ?? 100.0;

      // Extract earthquake info
      final magnitude = (data['magnitude'] ?? data['mag'] ?? 0.0).toDouble();
      final latitude = (data['latitude'] ?? data['lat'] ?? 0.0).toDouble();
      final longitude = (data['longitude'] ?? data['lon'] ?? 0.0).toDouble();

      // Check magnitude threshold
      if (magnitude < minMagnitude) return;

      // Check if already processed
      final earthquakeId = '${latitude}_${longitude}_$magnitude';
      final processedIds = prefs.getStringList('processed_earthquakes') ?? [];
      if (processedIds.contains(earthquakeId)) return;

      // Check distance to user locations
      final userLocations = prefs.getStringList('user_locations') ?? [];
      bool isNearby = false;

      for (final locationJson in userLocations) {
        final location = jsonDecode(locationJson);
        final distance = _calculateDistance(
          latitude,
          longitude,
          location['latitude'],
          location['longitude'],
        );

        if (distance <= maxDistance) {
          isNearby = true;
          break;
        }
      }

      if (!isNearby) return;

      // Mark as processed
      processedIds.add(earthquakeId);
      await prefs.setStringList('processed_earthquakes', processedIds);

      // Send FCM notification
      await FirebaseFCMService.instance.sendEarthquakeAlert({
        'magnitude': magnitude,
        'location': data['location'] ?? data['place'] ?? 'Bilinmeyen',
        'latitude': latitude,
        'longitude': longitude,
        'time': data['time'] ?? DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      // Process earthquake error - continue silently
    }
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final double c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * (3.14159265359 / 180);

  void _stopMonitoring() {
    _isRunning = false;
    _pollingTimer?.cancel();
    _webSocketSubscription?.cancel();
    WebSocketService().disconnect();
  }

  Future<void> startService() async {
    await initialize();
    await FlutterBackgroundService().startService();
  }

  Future<void> stopService() async {
    _stopMonitoring();
    FlutterBackgroundService().invoke('stopService');
  }
}
