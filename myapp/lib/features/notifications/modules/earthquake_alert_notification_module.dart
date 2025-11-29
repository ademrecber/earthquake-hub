import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../earthquake_alert/data/services/alert_criteria_storage.dart';
import '../../earthquake_alert/data/services/alert_notification_service.dart';
import '../../earthquake_alert/data/services/earthquake_history_service.dart';
import '../../earthquake_alert/data/services/firebase_health_monitor.dart';
import '../../earthquake_alert/data/services/full_screen_alert_storage.dart';
import '../../earthquake_alert/domain/entities/alert_criteria.dart';
import '../../earthquake_alert/domain/entities/earthquake_alert.dart';
import '../../earthquake_alert/domain/enums/alert_severity.dart';
import '../../earthquake_alert/presentation/controllers/full_screen_alert_controller.dart';
import '../../earthquake/data/models/earthquake_model.dart';
import '../core/notification_context.dart';
import '../core/notification_module.dart';
import '../../group_system/group_system_injection.dart';
import '../../group_system/data/services/group_earthquake_notification_manager.dart';
import '../../auth/data/services/google_auth_service.dart';

class EarthquakeAlertNotificationModule
    extends NotificationModule<EarthquakeAlert> {
  static const String moduleType = 'earthquake_alert';

  final AlertNotificationService _notificationService;
  final EarthquakeHistoryService _historyService;

  EarthquakeAlertNotificationModule({
    AlertNotificationService? notificationService,
    EarthquakeHistoryService? historyService,
  })  : _notificationService = notificationService ?? AlertNotificationService(),
        _historyService = historyService ?? EarthquakeHistoryService.instance;

  @override
  String get type => moduleType;

  @override
  Future<EarthquakeAlert?> parseRemoteMessage(RemoteMessage message) async {
    final incomingType = message.data['type'] ?? message.notification?.title;
    if (incomingType != moduleType) {
      return null;
    }
    return _buildAlertFromMessage(message);
  }

  @override
  Future<void> handlePayload(
    EarthquakeAlert alert,
    NotificationContext context,
  ) async {
    // CRITICAL: Deprem bildirimi geldi - logla
    if (kDebugMode) {
      print('🚨 DEPREM BİLDİRİMİ: M${alert.earthquake.magnitude} - ${alert.earthquake.location} (${alert.distanceFromUserKm.toStringAsFixed(1)} km)');
    }

    if (context.source.isFcm) {
      await FirebaseHealthMonitor.instance.onFcmMessageReceived();
    }

    final AlertCriteria criteria =
        context.metadataOf<AlertCriteria>('criteria') ??
            await AlertCriteriaStorage.load();

    // CRITICAL: CANLI DEPREM KONTROLÜ
    // Real-time listener'dan gelen depremler = YENİ KEŞFEDİLMİŞ = Full-screen alert göster
    // FCM'den gelen depremler = Sunucu tarafı = Sadece canlı depremler için full-screen
    final now = DateTime.now();
    final quakeTime = alert.earthquake.dateTime;
    final ageMinutes = now.difference(quakeTime).inMinutes;
    
    // CRITICAL: Çok eski depremler kullanıcılara iletilmemeli (TÜM kaynaklar için)
    // Real-time listener zaten 30 dakika kontrolü yapıyor ama güvenlik için burada da kontrol ediyoruz
    const maxAllowedAgeMinutes = 30.0; // 30 dakikadan eski ise tamamen skip
    if (ageMinutes > maxAllowedAgeMinutes) {
      if (kDebugMode) {
        print('⏱️ Eski deprem (${ageMinutes.toStringAsFixed(1)} dk) skip edildi - notification yok');
      }
      return;
    }

    // ERKEN UYARI: Canlı deprem mi? (son 3 dakika)
    // CRITICAL: Sadece 3 dakikadan yeni depremler için tam ekran widget göster
    // 3 dakikadan sonra artık canlı deprem sayılmaz - bildirim gönderilmez
    // Erken uyarı sistemi = deprem olduğu anda veya çok kısa süre içinde (MAX 3 dakika)
    final isLiveEarthquake = ageMinutes <= 3;
    
    // CRITICAL: Background'da bile full-screen intent ile notification gönder
    // Uygulama kapalıyken veya kilitli ekrandayken full-screen alert çalışmalı
    // Canlı depremler: Notification + full-screen intent + sound + vibration
    // Geçmiş depremler: Sadece notification (titreşim ve ses YOK)
    await _notificationService.triggerAlert(
      alert,
      criteria,
      notificationOnly: !isLiveEarthquake, // Geçmiş depremler için sadece notification (titreşim yok)
      forceFullScreen: isLiveEarthquake, // Canlı veya yeni keşfedilmiş = full-screen intent
    );

    // Full-screen alert: Canlı depremler VEYA yeni keşfedilmiş depremler için
    if (isLiveEarthquake) {
      if (context.isBackground) {
        // Background'da: Storage'ye kaydet (app açıldığında göster)
        // Ayrıca full-screen intent zaten notification ile gönderildi (kilitli ekranda çalışır)
        try {
          await FullScreenAlertStorage.addAlert(alert);
        } catch (_) {}
      } else {
        // Foreground'da: Hemen göster
        try {
          FullScreenAlertController.instance.showAlert(alert);
        } catch (e) {
          if (kDebugMode) {
            print('🚨 FullScreenAlertController ERROR: $e');
          }
        }
      }
    } else {
      // Geçmiş deprem - sadece push notification gösterildi (full-screen intent yok)
      if (kDebugMode) {
        print('⏰ Geçmiş deprem ($ageMinutes dakika önce) - Sadece push notification gösterildi');
      }
    }

    await _historyService.saveEarthquakesToHistory([alert.earthquake]);

    // GRUP BİLDİRİMLERİ ENTEGRASYONU
    // Kullanıcının grup üyesi olduğu gruplar için deprem bildirimi kontrol et
    await _checkAndNotifyGroupMembers(alert, criteria);
  }

  /// Grup üyelerine deprem bildirimi kontrol et ve gönder
  /// YENİ: GroupEarthquakeNotificationManager kullanarak tüm senaryoları yönet
  Future<void> _checkAndNotifyGroupMembers(
    EarthquakeAlert alert,
    AlertCriteria userCriteria,
  ) async {
    try {
      final userId = GoogleAuthService.userId;
      if (userId == null) return;

      // GroupEarthquakeNotificationManager'ı al
      final earthquakeManager = groupSystemLocator<GroupEarthquakeNotificationManager>();

      // Deprem bildirimlerini işle (tüm senaryolar)
      await earthquakeManager.processEarthquakeForGroups(
        earthquake: alert.earthquake,
      );
    } catch (e) {
      // Grup bildirimi hatası - kritik değil, sessizce devam et
      if (kDebugMode) {
        print('⚠️ Grup bildirimi hatası: $e');
      }
    }
  }

  @override
  Future<void> handleDirectPayload(
    dynamic payload,
    NotificationContext context,
  ) async {
    if (payload is EarthquakeAlert) {
      await handlePayload(payload, context);
      return;
    }

    if (kDebugMode) {
      print(
        'EarthquakeAlertNotificationModule received invalid payload: '
        '${payload.runtimeType}',
      );
    }
  }

  Future<EarthquakeAlert> _buildAlertFromMessage(
    RemoteMessage message,
  ) async {
    final data = message.data;

    final earthquake = EarthquakeModel(
      id: data['eventId'] ?? data['id'] ?? DateTime.now().toIso8601String(),
      magnitude: double.tryParse(data['magnitude'] ?? '0') ?? 0,
      location: data['location'] ?? message.notification?.title ?? 'Bilinmeyen',
      dateTime: _parseDateTime(data['occurredAt']),
      latitude: double.tryParse(data['latitude'] ?? '0') ?? 0,
      longitude: double.tryParse(data['longitude'] ?? '0') ?? 0,
      depth: double.tryParse(data['depth'] ?? '0') ?? 0,
      source: data['source'] ?? 'AFAD',
    );

    final distance =
        double.tryParse(data['distanceKm']?.toString() ?? '0') ?? 0.0;
    final nearest = data['nearestLocation'] ?? 'Kayıtlı Konum';

    return EarthquakeAlert(
      id: '${earthquake.id}_${DateTime.now().millisecondsSinceEpoch}',
      earthquake: earthquake,
      distanceFromUserKm: distance,
      nearestLocationName: nearest,
      alertTime: DateTime.now(),
      severity: AlertSeverityExtension.fromMagnitude(earthquake.magnitude),
      wasNotificationSent: true,
      wasSoundPlayed: false,
      wasVibrationTriggered: false,
      timestamp: DateTime.now(),
      message:
          'M${earthquake.magnitude} deprem $nearest yakınında (${distance.toStringAsFixed(1)} km)',
    );
  }

  DateTime _parseDateTime(String? value) {
    if (value == null) {
      // Eğer occurredAt yoksa, deprem zamanı bilinmiyor
      // Bu durumda şimdiki zamandan 1 saat öncesini döndür (geçmiş deprem olarak işaretle)
      // Böylece canlı deprem kontrolü doğru çalışır
      return DateTime.now().subtract(const Duration(hours: 1));
    }
    try {
      final parsed = DateTime.parse(value);
      // Eğer parse edilen zaman gelecekteyse, şimdiki zamanı döndür
      if (parsed.isAfter(DateTime.now())) {
        return DateTime.now();
      }
      return parsed.toLocal();
    } catch (_) {
      // Parse edilemezse, geçmiş bir zaman döndür (geçmiş deprem olarak işaretle)
      return DateTime.now().subtract(const Duration(hours: 1));
    }
  }
}

