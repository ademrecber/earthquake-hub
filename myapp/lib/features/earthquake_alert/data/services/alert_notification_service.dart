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
import 'shake_intensity_calculator.dart';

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

  /// Bildirim göster - TÜM SENARYOLAR İÇİN ÇALIŞIR
  /// 
  /// GERÇEK SENARYOLAR:
  /// 1. Foreground: FullScreenAlertController.showAlert() → Direkt tam ekran
  /// 2. Background: fullScreenIntent: true → Android otomatik tam ekran gösterir
  /// 3. Terminated: fullScreenIntent: true → Android uygulamayı açıp tam ekran gösterir
  /// 4. Locked: showWhenLocked="true" → Android ekranı uyandırıp tam ekran gösterir
  /// 
  /// OPTIMIZE: Storage non-blocking, retry mekanizması var
  Future<void> triggerAlert(
    EarthquakeAlert alert,
    AlertCriteria criteria, {
    bool notificationOnly = false,
    bool forceFullScreen = false,
  }) async {
    await initialize();

    // Storage'a kaydet (NON-BLOCKING - uygulama kapalıyken gelen bildirimler için)
    unawaited(FullScreenAlertStorage.addAlert(alert));

    if (!notificationOnly) {
      // Foreground senaryosu: Tam ekran + notification + ses + titreşim
      
      // Ekranı açık tut (NON-BLOCKING)
      unawaited(_enableWakelock());

      // Notification göster (fullScreenIntent ile - tüm senaryolarda çalışır)
      try {
        await _showNotification(alert, forceFullScreen: forceFullScreen);
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ [AlertNotification] Notification hatası: $e');
        }
        // Retry (NON-BLOCKING)
        _runSilently(() async {
          await Future.delayed(const Duration(milliseconds: 500));
          try {
            await _showNotification(alert, forceFullScreen: forceFullScreen);
          } catch (_) {}
        });
      }

      // Foreground için tam ekran göster
      try {
        FullScreenAlertController.instance.showAlert(alert);
      } catch (e) {
        // Background'da gösterilemez - normal (notification yeterli)
        if (kDebugMode) {
          print('ℹ️ [AlertNotification] FullScreenAlertController (background normal): $e');
        }
      }

      // Ses ve titreşim (NON-BLOCKING)
      if (criteria.soundEnabled) {
        _runSilently(
            () => AlertSoundManager.instance.playAlertSound(alert.severity));
      }

      if (criteria.vibrationEnabled) {
        _runSilently(() =>
            AlertVibrationManager.instance.triggerVibration(alert.severity));
      }
    } else {
      // Background/Terminated/Locked senaryosu: Sadece notification (fullScreenIntent ile)
      // Android otomatik olarak tam ekran gösterir (ekran kilitliyken bile)
      try {
        await _showNotification(alert, forceFullScreen: forceFullScreen);
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ [AlertNotification] Notification hatası, retry: $e');
        }
        // Retry (NON-BLOCKING)
        _runSilently(() async {
          await Future.delayed(const Duration(milliseconds: 500));
          try {
            await _showNotification(alert, forceFullScreen: forceFullScreen);
          } catch (_) {}
        });
      }
    }
  }

  /// Wakelock'ı etkinleştir (NON-BLOCKING)
  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
      // 60 saniye sonra kapat
      Future.delayed(const Duration(seconds: 60), () async {
        try {
          await WakelockPlus.disable();
        } catch (_) {}
      });
    } catch (_) {
      // Background/isolated contexts may not allow wakelock - ignore
    }
  }

  Future<void> _showNotification(
    EarthquakeAlert alert, {
    bool forceFullScreen = false,
  }) async {
    await _createEarthquakeAlertChannel();

    // AWS Socket Service'den gelen çağrılarda test kontrolü zaten yapılıyor
    // Test butonu ile çağrıldığında isTestAlert true olacak
    final isTestAlert = alert.earthquake.source == 'TEST' ||
        alert.earthquake.id.contains('test_') ||
        alert.id.contains('test_alert_');

    // KRİTİK: Test uyarısı olsa bile forceFullScreen true ise tam ekran göster
    // Gerçek depremlerde her zaman tam ekran göster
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
      sound: const RawResourceAndroidNotificationSound(
          'earthquake_alert'), // ÖZEL SES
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
      sound: 'earthquake_alert.aiff',
      presentAlert: true,
      presentBadge: true,
      presentSound: !isOldEarthquake,
      interruptionLevel: isOldEarthquake
          ? InterruptionLevel.passive
          : InterruptionLevel.critical,
    );

    // Başlık: Deprem büyüklüğü ve bölge adı
    final title = isTestAlert
        ? '🧪 TEST - M${alert.earthquake.magnitude.toStringAsFixed(1)} Deprem Uyarısı'
        : '🚨 M${alert.earthquake.magnitude.toStringAsFixed(1)} - ${alert.earthquake.location}';

    // Mesafe bilgisi
    final distanceText = alert.distanceFromUserKm < 1
        ? '${(alert.distanceFromUserKm * 1000).toInt()} metre'
        : '${alert.distanceFromUserKm.toStringAsFixed(1)} km';

    // Sarsıntı tahmini
    final shakeIntensity = ShakeIntensityCalculator.getShakeIntensityFromAlert(alert);
    final shakeText = ShakeIntensityCalculator.getShakeIntensityText(shakeIntensity);

    // Zaman bilgisi
    final timeDiff = now.difference(quakeTime);
    String timeText;
    if (timeDiff.inSeconds < 30) {
      timeText = 'Az önce';
    } else if (timeDiff.inMinutes < 1) {
      timeText = '${timeDiff.inSeconds} saniye önce';
    } else if (timeDiff.inMinutes < 60) {
      timeText = '${timeDiff.inMinutes} dakika önce';
    } else {
      timeText = '${timeDiff.inHours} saat önce';
    }

    // Bildirim mesajı: Yakınlık, bölge, sarsıntı tahmini
    final body = isTestAlert
        ? 'Test uyarısı - $distanceText uzaklık - $shakeText'
        : '$distanceText uzaklıkta - $shakeText yaşayacaksınız - $timeText';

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
