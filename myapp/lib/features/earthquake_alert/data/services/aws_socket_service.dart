// AWS EC2 Socket.IO Service - TURBO MODE
// Render yok, Supabase Edge Function yok, FCM yok
// Direkt: AWS Socket.IO Server → Flutter App → Local Notification
// 0-0.5 saniye hedefi!

import 'dart:async';
import 'dart:convert';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'alert_criteria_storage.dart';
import 'earthquake_history_service.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/enums/alert_severity.dart';
import '../../presentation/controllers/full_screen_alert_controller.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import 'alert_notification_service.dart';
import '../../../../core/services/service_locator.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';

/// AWS EC2 Socket.IO Service
///
/// Render'a gerek yok - direkt AWS sunucuya bağlan
/// 0-0.5 saniye hedefi: Socket.IO → Flutter → Local Notification
class AwsSocketService {
  static final AwsSocketService _instance = AwsSocketService._internal();
  factory AwsSocketService() => _instance;
  AwsSocketService._internal();

  io.Socket? _socket;
  bool _isConnected = false;
  bool _isListening = false;

  final Set<String> _processedQuakes = {};
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _notificationsInitialized = false;

  // AWS EC2 Socket.IO Server URL
  // Frankfurt sunucu: 18.192.122.3
  static const String _defaultServerUrl = 'http://18.192.122.3:3000';

  bool get isConnected => _isConnected;
  bool get isListening => _isListening;

  /// Socket.IO bağlantısını başlat
  Future<void> start() async {
    if (_isListening) {
      if (kDebugMode) {
        debugPrint('⚠️ [AWS Socket] Already listening');
      }
      return;
    }

    try {
      await _initializeNotifications();

      // Server URL'i .env'den oku (veya default kullan)
      final serverUrl = _getServerUrl();

      if (kDebugMode) {
        debugPrint('[AWS Socket] Connecting to: $serverUrl');
      }

      _socket = io.io(
        serverUrl,
        io.OptionBuilder()
            .setTransports(['websocket']) // Sadece WebSocket (hız için)
            .disableAutoConnect() // Manuel kontrol (başlangıçta değil)
            .enableReconnection()
            .setReconnectionDelay(1000)
            .setReconnectionDelayMax(5000)
            .setReconnectionAttempts(10)
            .build(),
      );

      _socket!.connect(); // Manuel bağlan (async olması için)

      _socket!.onConnect((_) {
        _isConnected = true;
        _isListening = true;
        if (kDebugMode) {
          debugPrint(
              '✅ [AWS Socket] BAĞLANDI! 18.192.122.3 Sunucusu dinleniyor...');
        }
      });

      _socket!.onDisconnect((_) {
        _isConnected = false;
        if (kDebugMode) {
          debugPrint('❌ [AWS Socket] Disconnected');
        }
      });

      _socket!.onConnectError((error) {
        _isConnected = false;
        if (kDebugMode) {
          debugPrint('❌ [AWS Socket] Connection error: $error');
        }
      });

      // Deprem mesajını dinle
      _socket!.on('earthquake', (data) {
        if (kDebugMode) {
          debugPrint('⚡ [AWS Socket] DEPREM GELDİ: $data');
        }
        _handleEarthquake(data);
      });

      // Test için: new_earthquake event'i de dinle (sunucu test için kullanabilir)
      _socket!.on('new_earthquake', (data) {
        if (kDebugMode) {
          debugPrint('⚡ [AWS Socket] TEST DEPREM: $data');
        }
        _handleEarthquake(data);
      });

      // Health check (ping-pong)
      _socket!.on('pong', (data) {
        if (kDebugMode) {
          debugPrint('[AWS Socket] Pong received');
        }
      });

      // Ping gönder (her 30 saniyede bir)
      Timer.periodic(const Duration(seconds: 30), (timer) {
        if (_isConnected) {
          _socket?.emit('ping');
        } else {
          timer.cancel();
        }
      });

      // Cache temizleme (10 dakikada bir)
      Timer.periodic(const Duration(minutes: 10), (timer) {
        _processedQuakes.clear();
        if (kDebugMode) {
          debugPrint('[AWS Socket] Processed quakes cache cleared');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [AWS Socket] Start error: $e');
      }
      _isConnected = false;
    }
  }

  /// Socket.IO bağlantısını durdur
  Future<void> stop() async {
    _isListening = false;
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
    if (kDebugMode) {
      debugPrint('[AWS Socket] Stopped');
    }
  }

  /// Deprem mesajını işle
  Future<void> _handleEarthquake(dynamic data) async {
    try {
      // Sunucu formatı: {id, lat, lon, mag, place, time, source}
      // Kod formatı: {id, latitude, longitude, magnitude, location, occurredAt, source}

      final quakeId =
          'AWS_${data['id'] ?? DateTime.now().millisecondsSinceEpoch}';

      // Duplicate kontrolü
      if (_processedQuakes.contains(quakeId)) {
        return;
      }

      // Tarih parse et (sunucu 'time' gönderiyor, kod 'occurredAt' bekliyor)
      DateTime? occurredAt;
      try {
        final timeStr = data['time'] ?? data['occurredAt'];
        if (timeStr != null) {
          occurredAt = DateTime.parse(timeStr.toString());
        } else {
          occurredAt = DateTime.now();
        }
      } catch (e) {
        occurredAt = DateTime.now();
      }

      // Yaş kontrolü (3 dakika)
      final now = DateTime.now();
      final ageMs = now.difference(occurredAt).inMilliseconds;
      final ageMinutes = ageMs / (1000 * 60);

      if (ageMinutes > 3) {
        if (kDebugMode) {
          debugPrint(
              '[AWS Socket] Quake too old: ${ageMinutes.toStringAsFixed(1)} min');
        }
        return;
      }

      // Magnitude kontrolü (sunucu 'mag' gönderiyor, kod 'magnitude' bekliyor)
      final magnitude = (data['mag'] ?? data['magnitude'] ?? 0.0).toDouble();
      // Ön filtre kaldırıldı - kullanıcı kriterleri _checkAndNotify'da kontrol ediliyor

      _processedQuakes.add(quakeId);

      // Location (sunucu 'place' gönderiyor, kod 'location' bekliyor)
      final location = data['place'] ?? data['location'] ?? 'Unknown Location';

      if (kDebugMode) {
        debugPrint('[AWS Socket] New quake: ${magnitude}M @ $location');
      }

      // Veriyi normalize et (kod formatına çevir)
      final normalizedData = {
        'id': data['id'] ?? quakeId,
        'magnitude': magnitude,
        'latitude': (data['lat'] ?? data['latitude'] ?? 0.0).toDouble(),
        'longitude': (data['lon'] ?? data['longitude'] ?? 0.0).toDouble(),
        'depth': (data['depth'] ?? 0.0).toDouble(),
        'location': location,
        'occurredAt': occurredAt.toIso8601String(),
        'source': data['source'] ?? 'EMSC',
      };

      // Kullanıcı kriterlerine göre kontrol et ve bildirim gönder
      await _checkAndNotify(normalizedData);
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [AWS Socket] Handle earthquake error: $e');
        debugPrint('📚 Stack: $stackTrace');
        debugPrint('📦 Data: $data');
      }
    }
  }

  /// Kullanıcı kriterlerine göre kontrol et ve bildirim gönder
  Future<void> _checkAndNotify(Map<String, dynamic> quakeData) async {
    try {
      if (kDebugMode) {
        debugPrint('🔍 [AWS Socket] Kriter kontrolü başlatılıyor...');
      }

      // Kullanıcı kriterlerini yükle
      final criteria = await AlertCriteriaStorage.load();
      if (!criteria.isActive) {
        if (kDebugMode) {
          debugPrint('⚠️ [AWS Socket] Bildirimler kapalı (isActive=false)');
        }
        return;
      }

      // MULTI-LOCATION: Tüm aktif konumları kontrol et
      // OPTIMIZE: Service locator'dan al (singleton, performans için)
      MultiLocationService? multiLocationService;
      try {
        multiLocationService = sl<MultiLocationService>();
      } catch (e) {
        // Service locator'da yoksa yeni oluştur (fallback)
        if (kDebugMode) {
          debugPrint('⚠️ [AWS Socket] MultiLocationService not in service locator, creating new instance');
        }
        multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      }
      final activeLocations = await multiLocationService.getActiveLocations();

      // Fallback: Eğer aktif konum yoksa SharedPreferences'ten eski konumu kullan
      List<Map<String, dynamic>> userLocations = [];
      if (activeLocations.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final userLat = prefs.getDouble('user_latitude');
        final userLng = prefs.getDouble('user_longitude');
        final address = prefs.getString('user_address') ?? 'Mevcut Konum';
        
        if (userLat != null && userLng != null) {
          userLocations = [
            {'lat': userLat, 'lng': userLng, 'name': address}
          ];
        }
      } else {
        // Multi-location'dan aktif konumları al
        userLocations = activeLocations
            .map((l) => {
                  'lat': l.latitude,
                  'lng': l.longitude,
                  'name': l.name,
                })
            .toList();
      }

      if (userLocations.isEmpty) {
        if (kDebugMode) {
          debugPrint('⚠️ [AWS Socket] Kullanıcı konumu yok');
        }
        return;
      }

      if (kDebugMode) {
        debugPrint('📍 [AWS Socket] ${userLocations.length} aktif konum kontrol ediliyor');
      }

      // Deprem bilgileri
      final quakeLat = (quakeData['latitude'] ?? 0.0).toDouble();
      final quakeLng = (quakeData['longitude'] ?? 0.0).toDouble();
      final magnitude = (quakeData['magnitude'] ?? 0.0).toDouble();

      // Kullanıcı kriterlerine göre kontrol
      if (magnitude < criteria.minMagnitude) {
        if (kDebugMode) {
          debugPrint(
              '⚠️ [AWS Socket] Şiddet yetersiz: $magnitude < ${criteria.minMagnitude}');
        }
        return;
      }

      // MULTI-LOCATION: Her konum için ayrı ayrı kontrol et ve bildirim gönder
      // Kullanıcı farklı konumlar için (kardeş, dede, kendisi) ayrı bildirim almak istiyor
      bool hasAnyLocationMatch = false;

      for (final location in userLocations) {
        final lat = location['lat'] as double;
        final lng = location['lng'] as double;
        final name = location['name'] as String? ?? 'Bilinmeyen Konum';

        final distanceKm = Geolocator.distanceBetween(
              lat,
              lng,
              quakeLat,
              quakeLng,
            ) /
            1000;

        if (kDebugMode) {
          debugPrint(
              '📊 [AWS Socket] Konum "$name": mag=$magnitude (min=${criteria.minMagnitude}), dist=${distanceKm.toStringAsFixed(1)}km (max=${criteria.maxDistanceKm}km)');
        }

        // Bu konum için kriterlere uyuyor mu?
        if (distanceKm <= criteria.maxDistanceKm) {
          hasAnyLocationMatch = true;
          
          if (kDebugMode) {
            debugPrint(
                '✅ [AWS Socket] Konum "$name" için kriterler uygun! Bildirim gönderiliyor (${distanceKm.toStringAsFixed(1)}km)');
          }

          // Bu konum için bildirim gönder
          await _showAlertDirectly(quakeData, distanceKm, criteria, name);
        } else {
          if (kDebugMode) {
            debugPrint(
                '⚠️ [AWS Socket] Konum "$name" için mesafe fazla: ${distanceKm.toStringAsFixed(1)}km > ${criteria.maxDistanceKm}km');
          }
        }
      }

      // Hiçbir konum kriterlere uymuyorsa çık
      if (!hasAnyLocationMatch) {
        if (kDebugMode) {
          debugPrint(
              '⚠️ [AWS Socket] Hiçbir konum için kriterler uygun değil');
        }
        return;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [AWS Socket] Check and notify error: $e');
        debugPrint('📚 Stack: $stackTrace');
      }
    }
  }

  /// Direkt AlertNotificationService kullan (BASİT VE GÜVENİLİR)
  Future<void> _showAlertDirectly(
    Map<String, dynamic> quakeData,
    double distanceKm,
    AlertCriteria criteria,
    String? nearestLocationName,
  ) async {
    try {
      final magnitude = (quakeData['magnitude'] ?? 0.0).toDouble();
      final location = quakeData['location'] ?? 'Unknown';

      final severity = magnitude >= 6.0
          ? AlertSeverity.critical
          : (magnitude >= 5.0 ? AlertSeverity.high : AlertSeverity.medium);

      final earthquakeEntity = EarthquakeEntity(
        id: quakeData['id'].toString(),
        magnitude: magnitude,
        location: location,
        latitude: (quakeData['latitude'] ?? 0.0).toDouble(),
        longitude: (quakeData['longitude'] ?? 0.0).toDouble(),
        depth: (quakeData['depth'] ?? 0.0).toDouble(),
        dateTime: DateTime.parse(quakeData['occurredAt']),
        source: quakeData['source'] ?? 'AWS',
      );

      // Her konum için unique alert ID (aynı deprem için farklı konumlar = farklı alert)
      final alert = EarthquakeAlert(
        id: '${quakeData['id']}_${DateTime.now().millisecondsSinceEpoch}_${nearestLocationName ?? 'default'}',
        earthquake: earthquakeEntity,
        distanceFromUserKm: distanceKm,
        nearestLocationName: nearestLocationName ?? location,
        alertTime: DateTime.now(),
        severity: severity,
        wasNotificationSent: true,
        wasSoundPlayed: true,
        wasVibrationTriggered: true,
        timestamp: DateTime.now(),
        message: '${magnitude.toStringAsFixed(1)}M büyüklüğünde deprem!',
      );

      // CRITICAL: Duplicate kontrolü - alert.id bazlı (multi-location için)
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(alert.id);
      if (isProcessed) {
        if (kDebugMode) {
          debugPrint('⚠️ [AWS Socket] Alert already processed: ${alert.id}');
        }
        return; // Already processed - don't send alert again
      }

      // Mark as processed immediately to prevent duplicates
      await EarthquakeHistoryService.instance
          .markEarthquakeAsProcessed(alert.id);

      // BASİT VE GÜVENİLİR: AlertNotificationService direkt kullan
      // Bu servis zaten tüm senaryoları handle ediyor (foreground, background, terminated, locked)
      await AlertNotificationService().triggerAlert(
        alert,
        criteria,
        notificationOnly: false, // Full-screen + notification
        forceFullScreen: true, // Kritik depremler için tam ekran
      );

      // FullScreenAlertController ile tam ekran göster (foreground için)
      try {
        FullScreenAlertController.instance.showAlert(alert);
      } catch (e) {
        // Background'da gösterilemez - notification yeterli
        if (kDebugMode) {
          debugPrint('⚠️ [AWS Socket] FullScreenAlertController error (normal background): $e');
        }
      }

      if (kDebugMode) {
        debugPrint('✅ [AWS Socket] Bildirim gönderildi: M$magnitude @ $location');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [AWS Socket] Alert error: $e');
      }
      // Fallback: Eski yöntemle gönder
      await _showNotification(quakeData, distanceKm);
    }
  }

  /// Local notification göster (FALLBACK - AlertCoordinator başarısız olursa)
  Future<void> _showNotification(
      Map<String, dynamic> quakeData, double distanceKm) async {
    try {
      if (!_notificationsInitialized) {
        await _initializeNotifications();
      }

      final magnitude = (quakeData['magnitude'] ?? 0.0).toDouble();
      final location = quakeData['location'] ?? 'Unknown';

      // NOTIFICATION DETAILS
      // 1. Önce özel ses ile dene
      AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'earthquake_alerts',
        'Deprem Uyarıları',
        channelDescription: 'Gerçek zamanlı deprem uyarıları',
        importance: Importance.max,
        priority: Priority.max, // MAX priority (Alarm gibi davranması için)
        playSound: true,
        enableVibration: true,
        sound: const RawResourceAndroidNotificationSound('earthquake_alert'),
        fullScreenIntent: true, // KRİTİK: Tam ekran bildirimi tetikler
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.alarm, // ALARM Kategorisi
        audioAttributesUsage: AudioAttributesUsage.alarm, // Alarm Sesi
      );

      DarwinNotificationDetails iosDetails = const DarwinNotificationDetails(
        sound: 'earthquake_alert.aiff',
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.critical,
      );

      NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // FULL SCREEN ALERT (Uygulama açıksa veya açılabilirse)
      try {
        final severity = magnitude >= 6.0
            ? AlertSeverity.critical
            : (magnitude >= 5.0 ? AlertSeverity.high : AlertSeverity.medium);

        final earthquakeEntity = EarthquakeEntity(
          id: quakeData['id'].toString(),
          magnitude: magnitude,
          location: location,
          latitude: (quakeData['latitude'] ?? 0.0).toDouble(),
          longitude: (quakeData['longitude'] ?? 0.0).toDouble(),
          depth: (quakeData['depth'] ?? 0.0).toDouble(),
          dateTime: DateTime.parse(quakeData['occurredAt']),
          source: quakeData['source'] ?? 'AWS',
        );

        final alert = EarthquakeAlert(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          earthquake: earthquakeEntity,
          distanceFromUserKm: distanceKm,
          nearestLocationName: location,
          alertTime: DateTime.now(),
          severity: severity,
          wasNotificationSent: true,
          wasSoundPlayed: true,
          wasVibrationTriggered: true,
          timestamp: DateTime.now(),
          message: '${magnitude.toStringAsFixed(1)}M büyüklüğünde deprem!',
        );

        // Controller üzerinden tam ekran alarmı göster
        FullScreenAlertController.instance.showAlert(alert);

        if (kDebugMode) {
          debugPrint('✅ [AWS Socket] Full Screen Alert tetiklendi');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('❌ [AWS Socket] Full Screen Alert error: $e');
        }
      }

      // LOCAL NOTIFICATION
      try {
        await _localNotifications.show(
          quakeData['id'].hashCode,
          '🚨 ${magnitude.toStringAsFixed(1)}M Deprem',
          '$location - ${distanceKm.toStringAsFixed(0)} km',
          details,
          payload: jsonEncode(quakeData),
        );
      } catch (e) {
        // HATA: Ses dosyası bulunamadıysa varsayılan ses ile tekrar dene
        if (e.toString().contains('invalid_sound')) {
          if (kDebugMode) {
            debugPrint(
                '⚠️ [AWS Socket] Özel ses bulunamadı, varsayılan ses kullanılıyor...');
          }

          androidDetails = const AndroidNotificationDetails(
            'earthquake_alerts',
            'Deprem Uyarıları',
            channelDescription: 'Gerçek zamanlı deprem uyarıları',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            fullScreenIntent: true, // KRİTİK
            visibility: NotificationVisibility.public,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            // sound: null, // Varsayılan ses
          );

          details = NotificationDetails(
            android: androidDetails,
            iOS: iosDetails,
          );

          await _localNotifications.show(
            quakeData['id'].hashCode,
            '🚨 ${magnitude.toStringAsFixed(1)}M Deprem',
            '$location - ${distanceKm.toStringAsFixed(0)} km',
            details,
            payload: jsonEncode(quakeData),
          );
        } else {
          rethrow;
        }
      }

      if (kDebugMode) {
        debugPrint(
            '✅ [AWS Socket] BİLDİRİM GÖNDERİLDİ: ${magnitude}M @ ${distanceKm.toStringAsFixed(0)}km');
        debugPrint('📱 [AWS Socket] Bildirim ID: ${quakeData['id'].hashCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [AWS Socket] Notification error: $e');
      }
    }
  }

  /// Server URL'i al (.env'den veya default)
  String _getServerUrl() {
    // TODO: .env dosyasından oku
    // final url = dotenv.env['AWS_SOCKET_SERVER_URL'];
    // return url ?? _defaultServerUrl;
    return _defaultServerUrl; // Geçici
  }

  /// Notifications initialize
  Future<void> _initializeNotifications() async {
    if (_notificationsInitialized) return;

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(settings);
    _notificationsInitialized = true;
  }

  void dispose() {
    stop();
    _processedQuakes.clear();
  }
}
