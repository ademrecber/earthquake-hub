import 'dart:async';
import 'dart:math';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

import 'firebase_fcm_service.dart';
import 'websocket_service.dart';
import '../../../earthquake_alert/data/services/alert_notification_service.dart';
import '../../../earthquake_alert/data/services/alert_criteria_storage.dart';
import '../../../earthquake_alert/data/services/earthquake_history_service.dart';
import '../../../earthquake_alert/data/services/aws_socket_service.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../../../core/services/service_locator.dart';

/// Background service for earthquake monitoring
/// CRITICAL: Must be annotated for native code access
@pragma('vm:entry-point')
class EnhancedBackgroundService {
  static final EnhancedBackgroundService _instance =
      EnhancedBackgroundService._internal();
  factory EnhancedBackgroundService() => _instance;
  EnhancedBackgroundService._internal();

  final Dio _dio = Dio();
  Timer? _pollingTimer;
  StreamSubscription? _webSocketSubscription;
  AwsSocketService? _awsSocketService;
  bool _isRunning = false;

  Future<void> initialize() async {
    // CRITICAL FIX: Create notification channel BEFORE configuring service
    // Android 12+ requires notification channel to exist before starting foreground service
    await _createNotificationChannel();
    
    // CRITICAL FIX: Background service'i aktif et - AWS Socket.IO için gerekli
    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true, // Otomatik başlat (background/terminated için)
        isForegroundMode: true,
        notificationChannelId: 'earthquake_background',
        initialNotificationTitle: 'Earthquake Hub',
        initialNotificationContent: 'Deprem takibi aktif',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true, // Otomatik başlat (background/terminated için)
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  /// Create notification channel for foreground service
  /// CRITICAL: Must be called before starting foreground service on Android 12+
  Future<void> _createNotificationChannel() async {
    try {
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
      
      const androidChannel = AndroidNotificationChannel(
        'earthquake_background',
        'Deprem Takibi',
        description: 'Arka planda deprem takibi servisi',
        importance: Importance.low, // Foreground service için low yeterli
        playSound: false,
        enableVibration: false,
        showBadge: false,
      );

      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(androidChannel);
          
      if (kDebugMode) {
        print('✅ [EnhancedBackgroundService] Notification channel created');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ [EnhancedBackgroundService] Failed to create notification channel: $e');
      }
      // Continue anyway - channel might already exist
    }
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    final enhancedService = EnhancedBackgroundService();
    await enhancedService._startMonitoring(service);
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    // iOS background handler - minimal implementation
    return true;
  }

  Future<void> _startMonitoring(ServiceInstance service) async {
    _isRunning = true;

    // Initialize services
    await FirebaseFCMService.instance.initialize();
    final alertService = AlertNotificationService();
    await alertService.initialize(); // CRITICAL: Notification service'i initialize et

    // CRITICAL FIX: AWS Socket.IO'yu background isolate'te başlat
    // Bu sayede background/terminated'da da çalışır
    try {
      _awsSocketService = AwsSocketService();
      await _awsSocketService!.start();
      
      // Update service notification
      service.invoke('update', {
        'title': 'Earthquake Hub',
        'content': 'AWS Socket.IO bağlı - Deprem takibi aktif',
      });
    } catch (e) {
      // AWS Socket.IO başlatma hatası - fallback polling kullan
      service.invoke('update', {
        'title': 'Earthquake Hub',
        'content': 'AWS Socket.IO hatası - Polling modu',
      });
    }

    // Fallback: WebSocket connection (eski sistem - AWS Socket.IO çalışmazsa)
    final webSocketService = WebSocketService();
    try {
      await webSocketService.connect();
      _webSocketSubscription = webSocketService.earthquakeStream.listen((data) {
        _processEarthquakeData(data, alertService);
      });
    } catch (e) {
      // WebSocket hatası - AWS Socket.IO zaten çalışıyor
    }

    // Fallback polling every 30 seconds (AWS Socket.IO çalışmazsa)
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      if (!_isRunning) {
        timer.cancel();
        return;
      }

      // AWS Socket.IO çalışıyorsa polling'e gerek yok
      if (_awsSocketService?.isConnected == true) {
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
      // Get user alert criteria - AlertCriteriaStorage kullan (tutarlılık için)
      final criteria = await AlertCriteriaStorage.load();
      if (!criteria.isActive) return;
      
      final minMagnitude = criteria.minMagnitude;
      final maxDistanceKm = criteria.maxDistanceKm;

      // Extract earthquake info
      final magnitude = (data['magnitude'] ?? data['mag'] ?? 0.0).toDouble();
      final latitude = (data['latitude'] ?? data['lat'] ?? 0.0).toDouble();
      final longitude = (data['longitude'] ?? data['lon'] ?? 0.0).toDouble();

      // Check magnitude threshold
      if (magnitude < minMagnitude) return;

      // CRITICAL: EarthquakeHistoryService ile duplicate kontrolü (tutarlılık için)
      // Her konum için unique alert ID oluştur (multi-location desteği)
      final alertId = '${latitude}_${longitude}_${magnitude}_${DateTime.now().millisecondsSinceEpoch}';
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(alertId);
      if (isProcessed) return;
      
      // Mark as processed immediately
      await EarthquakeHistoryService.instance
          .markEarthquakeAsProcessed(alertId);

      // MULTI-LOCATION: Tüm aktif konumları kontrol et
      List<Map<String, dynamic>> userLocations = [];
      try {
        // Service locator'dan MultiLocationService al
        MultiLocationService? multiLocationService;
        try {
          multiLocationService = sl<MultiLocationService>();
        } catch (e) {
          // Service locator'da yoksa yeni oluştur (fallback)
          multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
        }
        
        final activeLocations = await multiLocationService.getActiveLocations();
        if (activeLocations.isNotEmpty) {
          userLocations = activeLocations
              .map((l) => {
                    'lat': l.latitude,
                    'lng': l.longitude,
                    'name': l.name,
                  })
              .toList();
        }
      } catch (e) {
        // MultiLocationService hatası - eski sisteme fallback
      }
      
      // Fallback: Eğer aktif konum yoksa SharedPreferences'ten eski konumu kullan
      if (userLocations.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final userLat = prefs.getDouble('user_latitude');
        final userLng = prefs.getDouble('user_longitude');
        if (userLat != null && userLng != null) {
          userLocations = [
            {'lat': userLat, 'lng': userLng, 'name': 'Mevcut Konum'}
          ];
        }
      }
      
      if (userLocations.isEmpty) {
        return; // Konum yok
      }
      
      // Her konum için mesafe kontrolü
      bool isNearby = false;
      for (final location in userLocations) {
        final distance = _calculateDistance(
          latitude,
          longitude,
          location['lat'] as double,
          location['lng'] as double,
        );

        if (distance <= maxDistanceKm) {
          isNearby = true;
          break;
        }
      }

      if (!isNearby) return;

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
    _awsSocketService?.stop(); // CRITICAL: AWS Socket.IO'yu durdur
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
