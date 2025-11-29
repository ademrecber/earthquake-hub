import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/earthquake_alert.dart';
import '../../domain/entities/alert_criteria.dart';
import 'full_screen_alert_storage.dart';
import '../../presentation/controllers/full_screen_alert_controller.dart';
import 'alert_sound_manager.dart';
import 'alert_vibration_manager.dart';
import '../../domain/enums/alert_severity.dart';

class AlertNotificationService {
  static final AlertNotificationService _instance =
      AlertNotificationService._internal();
  factory AlertNotificationService() => _instance;
  AlertNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize notifications
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // CRITICAL: Notification tıklandığında uygulamayı açmak için callback
    await _notifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channel with MAX importance for full-screen intent
    await _createEarthquakeAlertChannel();

    _isInitialized = true;
  }

  /// Notification tıklandığında uygulamayı aç ve tam ekran alert göster
  /// CRITICAL: Bu callback notification tıklandığında çağrılır (foreground + background)
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    
    // Payload format: "earthquake_alert:${alert.id}"
    if (!payload.startsWith('earthquake_alert:')) return;
    
    try {
      final alertId = payload.substring('earthquake_alert:'.length);
      unawaited(_loadAndShowAlert(alertId));
    } catch (_) {
      // Payload parse hatası - ignore
    }
  }

  /// Storage'dan alert'i yükle ve tam ekran göster
  Future<void> _loadAndShowAlert(String alertId) async {
    try {
      final storedAlerts = await FullScreenAlertStorage.loadAlerts();
      
      final alert = storedAlerts.firstWhere(
        (a) => a.id == alertId,
        orElse: () => throw Exception('Alert not found'),
      );
      
      FullScreenAlertController.instance.showAlert(alert);
    } catch (_) {
      // Alert bulunamadı veya yüklenemedi - ignore
    }
  }

  /// Create notification channel with MAX importance for full-screen alerts
  Future<void> _createEarthquakeAlertChannel() async {
    const androidChannel = AndroidNotificationChannel(
      'earthquake_alerts',
      'Deprem Uyarıları',
      description: 'Kritik deprem uyarı bildirimleri - Tam ekran uyarı',
      importance: Importance.max, // MAX importance for full-screen intent
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  Future<void> triggerAlert(
    EarthquakeAlert alert,
    AlertCriteria criteria, {
    bool notificationOnly = false,
    bool forceFullScreen = false,
  }) async {
    await initialize();

    if (!notificationOnly) {
      // HAYAT KURTARICI: ASLA SESSİZ MOD YOK - 24/7 MAKSIMUM UYARI!
      
      // HAYAT KURTARICI: TÜM DEPREMLER İÇİN EKRANI AÇ VE UYANDIR!
      try {
        await WakelockPlus.enable(); // Ekranı açık tut
      } catch (_) {
        // Background/isolated contexts may not allow wakelock - ignore
      }
      
      // CRITICAL: Notification her zaman gösterilmeli
      try {
        await _showNotification(alert, forceFullScreen: forceFullScreen);
      } catch (e) {
        if (kDebugMode) {
          print('Notification gösterim hatası: $e');
        }
      }

      if (criteria.soundEnabled) {
        _runSilently(() => AlertSoundManager.instance.playAlertSound(alert.severity));
      }

      if (criteria.vibrationEnabled) {
        _runSilently(() => AlertVibrationManager.instance.triggerVibration(alert.severity));
      }

      // 60 saniye sonra wakelock'ı kapat
      Future.delayed(const Duration(seconds: 60), () async {
        try {
          await WakelockPlus.disable();
        } catch (_) {}
      });
    } else {
      // Background'da sadece notification göster (fullScreenIntent ile)
      try {
        await _showNotification(alert, forceFullScreen: forceFullScreen);
      } catch (e) {
        if (kDebugMode) {
          print('Notification gösterim hatası, tekrar deneniyor: $e');
        }
        // Retry logic
        _runSilently(() async {
          await Future.delayed(const Duration(milliseconds: 500));
          await _showNotification(alert, forceFullScreen: forceFullScreen);
        });
      }
    }
  }

  Future<void> _showNotification(
    EarthquakeAlert alert, {
    bool forceFullScreen = false,
  }) async {
    await _createEarthquakeAlertChannel();
    
    final isTestAlert = alert.earthquake.source == 'TEST' ||
        alert.earthquake.id.contains('test_') ||
        alert.id.contains('test_alert_');
    final shouldUseFullScreen = forceFullScreen || !isTestAlert;
    
    final now = DateTime.now();
    final quakeTime = alert.earthquake.dateTime;
    final ageMinutes = now.difference(quakeTime).inMinutes;
    // ERKEN UYARI: 3 dakikadan eski depremler için ses ve titreşim yok
    final isOldEarthquake = ageMinutes > 3 && !forceFullScreen;

    final androidDetails = AndroidNotificationDetails(
      'earthquake_alerts',
      'Deprem Uyarıları',
      channelDescription: 'Kritik deprem uyarı bildirimleri - Tam ekran uyarı',
      importance: Importance.max,
      priority: shouldUseFullScreen ? Priority.max : Priority.high,
      showWhen: true,
      enableVibration: !isOldEarthquake,
      playSound: !isOldEarthquake,
      fullScreenIntent: shouldUseFullScreen,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      ongoing: shouldUseFullScreen,
      autoCancel: !shouldUseFullScreen,
      timeoutAfter: shouldUseFullScreen ? 60000 : null,
      channelAction: AndroidNotificationChannelAction.update,
      styleInformation: BigTextStyleInformation(''),
    );

    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: !isOldEarthquake,
      interruptionLevel: isOldEarthquake 
          ? InterruptionLevel.passive 
          : InterruptionLevel.critical,
    );

    final title = isTestAlert
        ? '🧪 TEST - M${alert.earthquake.magnitude} Deprem Uyarısı'
        : '🚨 GERÇEK DEPREM - M${alert.earthquake.magnitude} ${alert.earthquake.location}';

    final timeDiff = now.difference(quakeTime);
    String timeText;
    if (timeDiff.inMinutes < 1) {
      timeText = 'Az önce';
    } else if (timeDiff.inMinutes < 60) {
      timeText = '${timeDiff.inMinutes} dakika önce';
    } else {
      timeText = '${timeDiff.inHours} saat önce';
    }

    final body = isTestAlert
        ? 'Test uyarısı - ${alert.distanceFromUserKm.toStringAsFixed(1)}km uzaklık'
        : '${alert.distanceFromUserKm.toStringAsFixed(1)}km uzaklıkta - ${_getSeverityText(alert.severity)} seviye - $timeText';

    final payload = 'earthquake_alert:${alert.id}';

    await _notifications.show(
      alert.id.hashCode,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: payload,
    );
  }

  String _getSeverityText(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.low:
        return 'DÜŞÜK';
      case AlertSeverity.medium:
        return 'ORTA';
      case AlertSeverity.high:
        return 'YÜKSEK';
      case AlertSeverity.critical:
        return 'KRİTİK';
    }
  }

  Future<void> stopAllAlerts() async {
    await AlertSoundManager.instance.stopSound();
    await AlertVibrationManager.instance.stopVibration();
    WakelockPlus.disable();
  }

  void _runSilently(Future<void> Function() task) {
    unawaited(Future<void>(() async {
      try {
        await task();
      } catch (_) {}
    }));
  }
}
