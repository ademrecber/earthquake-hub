import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // kDebugMode için
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
// REMOVED: Unused imports (moved to EarthquakeCheckerService)
// import 'package:geolocator/geolocator.dart';
// import '../../../../core/services/earthquake_api_service.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart'; // Yeni import
// REMOVED: Unused imports
// import '../../../multi_location/data/services/multi_location_service.dart';
// import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import 'earthquake_history_service.dart';
import 'firebase_health_monitor.dart';
import 'aws_socket_service.dart'; // TURBO: AWS Socket.IO (Render yok, Supabase Edge Function yok!)
import 'alert_criteria_storage.dart'; // Tutarlılık için
// CRITICAL: DartPluginRegistrant import'u kaldırıldı - background worker'da gereksiz engine oluşturuyor
import '../../../notifications/core/notification_context.dart';
import '../../../notifications/core/notification_engine.dart';
import '../../../notifications/modules/earthquake_alert_notification_module.dart';
import 'earthquake_checker_service.dart';

class BackgroundAlertService {
  static const String _taskName = 'earthquake_monitor_task';
  static const String taskName =
      _taskName; // Public access for callbackDispatcher
  static const String _lastCheckKey = 'last_earthquake_check';
  static const String _alertHistoryKey = 'alert_history';
  static const String _alertCriteriaKey = 'alert_criteria';

  static BackgroundAlertService? _instance;
  static BackgroundAlertService get instance =>
      _instance ??= BackgroundAlertService._();

  BackgroundAlertService._();

  Timer? _monitoringTimer;
  bool _isMonitoring = false;
  // DateTime? _lastLogTime; // REMOVED: Unused

  // Callback for monitoring status changes
  VoidCallback? _onStatusChanged;

  /// Initialize background monitoring
  Future<void> initialize() async {
    try {
      // Temizlik: Başlangıçta eski taskları temizle
      await Workmanager().cancelAll();

      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false, // WorkManager debug mesajlarını kapat
      );

      // Background Alert Service initialized
    } catch (e) {
      // Failed to initialize Background Alert Service
    }
  }

  /// Start earthquake monitoring (FALLBACK SİSTEMİ)
  /// Sadece Firebase FCM çalışmıyorsa aktif olur - PIL DOSTU!
  Future<void> startMonitoring() async {
    if (_isMonitoring) return;

    try {
      // Firebase sağlıklı mı kontrol et
      final shouldActivate =
          await FirebaseHealthMonitor.instance.shouldActivateFallback();

      if (!shouldActivate) {
        // Firebase çalışıyor - FALLBACK TAMAMEN KAPALI (pil için)
        // Sadece periyodik sağlık kontrolü yap (2 dakikada bir - çok hafif)
        _startHealthCheckOnly();
        _isMonitoring = true;
        return;
      }

      // Firebase çalışmıyor - FALLBACK AKTİF!
      _isMonitoring = true;

      // TURBO MODE: AWS Socket.IO başlat (Render yok, Supabase Edge Function yok!)
      // 0-0.5 saniye hedefi: AWS Socket.IO → Flutter → Local Notification
      await AwsSocketService().start();

      // POLLING KAPATILDI - Sadece Socket.IO kullanılacak
      // Kullanıcı isteği: "iki farklı tam erkan aolmamalı"
      // Socket.IO zaten çalışıyor, polling (30sn) ile duplicate alert oluşmasını engelliyoruz.

      _onStatusChanged?.call(); // Notify listeners

      if (kDebugMode) {
        print(
            '🚀 Background Service: AWS Socket.IO başlatıldı, Polling devre dışı bırakıldı (Duplicate önleme)');
      }

      // FALLBACK: Earthquake monitoring started - 30-60 saniye aralıkla
    } catch (e) {
      // Failed to start monitoring
    }
  }

  /// Sadece Firebase sağlık kontrolü yap (pil dostu - çok hafif)
  /// Firebase çalışıyorsa fallback'i durdur, çalışmıyorsa başlat
  void _startHealthCheckOnly() {
    _monitoringTimer?.cancel();
    _monitoringTimer = Timer.periodic(
      const Duration(seconds: 30), // 30 saniyede bir kontrol (daha hızlı)
      (timer) async {
        final shouldActivate =
            await FirebaseHealthMonitor.instance.shouldActivateFallback();

        if (shouldActivate) {
          // Firebase çalışmıyor - FALLBACK'i başlat
          timer.cancel();
          await stopMonitoring(); // Önce mevcut timer'ları temizle
          await startMonitoring(); // Fallback'i başlat
        }
        // Firebase çalışıyorsa hiçbir şey yapma - timer devam etsin
      },
    );
  }

  /// Schedule next background check (30-60 saniye sonra - FALLBACK)
  /// Sadece Firebase çalışmıyorsa çağrılır
  Future<void> _scheduleNextCheck() async {
    try {
      // Firebase sağlıklı mı kontrol et
      final isFirebaseHealthy =
          await FirebaseHealthMonitor.instance.isFirebaseHealthy();

      if (isFirebaseHealthy) {
        // Firebase çalışıyor - FALLBACK'i durdur (pil için)
        await stopMonitoring();
        await startMonitoring(); // Sadece health check moduna geç
        return;
      }

      // Firebase çalışmıyor - FALLBACK MODU: 15-30 saniye arası rastgele (daha hızlı)
      final random = DateTime.now().millisecondsSinceEpoch % 16; // 0-15 arası
      final delaySeconds = 15 + random; // 15-30 saniye arası

      // CRITICAL: registerOneOffTask kullan ve replace stratejisi izle
      // Bu sayede task birikmesi ve memory leak önlenir
      await Workmanager().registerOneOffTask(
        '${_taskName}_chain', // Sabit unique name
        _taskName,
        existingWorkPolicy:
            ExistingWorkPolicy.replace, // Varsa eskisini iptal et
        initialDelay: Duration(seconds: delaySeconds),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: false,
          requiresCharging: false,
          requiresDeviceIdle: false,
        ),
      );
    } catch (e) {
      // Failed to schedule - try again later
    }
  }

  /// Public method to schedule next check (for callbackDispatcher)
  Future<void> scheduleNextCheck() async {
    await _scheduleNextCheck();
  }

  /// Stop earthquake monitoring
  Future<void> stopMonitoring() async {
    try {
      // AWS Socket.IO'yu durdur
      await AwsSocketService().stop();

      // Tüm scheduled task'ları iptal et
      await Workmanager().cancelByUniqueName(_taskName);
      // Tüm one-off task'ları da iptal etmek için pattern kullan
      try {
        await Workmanager().cancelAll();
      } catch (_) {
        // Ignore cancel errors
      }
      _monitoringTimer?.cancel();
      _monitoringTimer = null;
      _isMonitoring = false;
      _onStatusChanged?.call(); // Notify listeners

      // Earthquake monitoring stopped
    } catch (e) {
      // Failed to stop monitoring
    }
  }

  /// Check for new earthquakes (public for WorkManager)
  Future<void> checkForEarthquakes() async {
    return _checkForEarthquakes();
  }

  /// Internal earthquake check method
  Future<void> _checkForEarthquakes() async {
    try {
      // MODÜLER YAPI: Tüm karmaşık logic EarthquakeCheckerService'e taşındı
      // Bu servis sadece "Orkestratör" görevi görüyor.
      final alerts = await EarthquakeCheckerService().checkAndGetAlerts();

      if (alerts.isEmpty) return;

      final criteria = await getAlertCriteria();

      for (final alert in alerts) {
        await triggerAlert(alert, criteria);
      }

      // Update last check time
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastCheckKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Error checking earthquakes
    }
  }

  /// REMOVED: Logic moved to EarthquakeCheckerService
  // Future<List<EarthquakeEntity>> _fetchRecentEarthquakes() ...
  // Future<void> _processNewEarthquakes(...) ...
  // Future<List<Map<String, dynamic>>> _getUserLocations() ...

  /// Trigger alert notifications
  Future<void> triggerAlert(
    EarthquakeAlert alert,
    AlertCriteria criteria, {
    bool forceFullScreen = false,
  }) async {
    try {
      final isForeground = _isAppInForeground();
      // CRITICAL FIX: alert.id kullan (multi-location için - her konum için ayrı alert)
      // alert.earthquake.id kullanırsak, sadece ilk konum için bildirim gönderilir!
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(alert.id);
      if (isProcessed) {
        return; // Already processed - don't send alert again
      }

      await EarthquakeHistoryService.instance
          .markEarthquakeAsProcessed(alert.id);

      await NotificationEngine.instance.dispatchPayload(
        EarthquakeAlertNotificationModule.moduleType,
        alert,
        context: NotificationContext(
          source: NotificationSource.fallback,
          isBackground: !isForeground,
          metadata: {
            'criteria': criteria,
            'forceFullScreen': forceFullScreen,
          },
        ),
      );

      final updatedAlert = alert.copyWith(
        wasNotificationSent: true,
        wasSoundPlayed: isForeground && criteria.soundEnabled,
        wasVibrationTriggered: isForeground && criteria.vibrationEnabled,
      );

      await _saveAlertToHistory(updatedAlert);

      // Alert triggered for earthquake
    } catch (e) {
      // Error triggering alert
    }
  }

  /// Trigger test alert (for testing purposes)
  Future<void> triggerTestAlert() async {
    try {
      final testEarthquake = EarthquakeEntity(
        id: 'test_${DateTime.now().millisecondsSinceEpoch}',
        magnitude: 4.5,
        latitude: 41.0082,
        longitude: 28.9784,
        depth: 10.0,
        location: 'İstanbul Test',
        dateTime: DateTime.now(),
        source: 'TEST',
      );

      final testAlert = EarthquakeAlert(
        id: 'test_alert_${DateTime.now().millisecondsSinceEpoch}',
        earthquake: testEarthquake,
        distanceFromUserKm: 15.0,
        nearestLocationName: 'İstanbul',
        alertTime: DateTime.now(),
        severity:
            AlertSeverityExtension.fromMagnitude(testEarthquake.magnitude),
        wasNotificationSent: false,
        wasSoundPlayed: false,
        wasVibrationTriggered: false,
        timestamp: DateTime.now(),
        message: '🧪 TEST: M${testEarthquake.magnitude.toStringAsFixed(1)}',
      );

      // Test notification gönder
      final criteria = await getAlertCriteria();
      await triggerAlert(
        testAlert,
        criteria,
        forceFullScreen: true,
      );
    } catch (e) {
      // Error triggering test alert
    }
  }

  /// REMOVED: Logic moved to EarthquakeCheckerService
  // _getUserLocations() ...

  /// Save alert to history
  Future<void> _saveAlertToHistory(EarthquakeAlert alert) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_alertHistoryKey) ?? '[]';
      final history = List<Map<String, dynamic>>.from(json.decode(historyJson));

      history.insert(0, alert.toJson());

      // Keep only last 100 alerts
      if (history.length > 100) {
        history.removeRange(100, history.length);
      }

      await prefs.setString(_alertHistoryKey, json.encode(history));
    } catch (e) {
      // Error saving alert to history
    }
  }

  /// Get alert criteria - AlertCriteriaStorage kullan (tutarlılık için)
  Future<AlertCriteria> getAlertCriteria() async {
    try {
      return await AlertCriteriaStorage.load();
    } catch (e) {
      // Error getting alert criteria - fallback to default
      return AlertCriteria.defaultCriteria;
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
      // Error saving alert criteria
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
      // Error getting alert history
      return [];
    }
  }

  bool get isMonitoring => _isMonitoring;

  void setStatusChangeCallback(VoidCallback? callback) {
    _onStatusChanged = callback;
  }

  bool _isAppInForeground() {
    try {
      final binding = WidgetsBinding.instance;
      return binding.lifecycleState == AppLifecycleState.resumed;
    } catch (_) {
      return false;
    }
  }
}

/// Background task callback (FALLBACK SİSTEMİ)
/// Sadece Firebase çalışmıyorsa deprem kontrolü yapar
/// CRITICAL: Bu callback ayrı bir isolate'de çalışır, bu yüzden minimal Flutter initialization yapılmalı
@pragma('vm:entry-point')
void callbackDispatcher() {
  // CRITICAL: Sadece gerekli initialization - gereksiz plugin registration yapma
  // Bu sayede her worker için yeni Flutter engine oluşturulması minimize edilir
  try {
    WidgetsFlutterBinding.ensureInitialized();
    // CRITICAL: Sadece gerekli plugin'leri register et, Geolocator gibi ağır plugin'leri atla
    // Background worker'da konum servisi kullanılmıyor, sadece HTTP istekleri yapılıyor
    // DartPluginRegistrant.ensureInitialized(); // KALDIRILDI - gereksiz engine oluşturuyor
  } catch (e) {
    // Initialization failed - continue anyway
  }

  Workmanager().executeTask((task, inputData) async {
    try {
      if (task.startsWith(BackgroundAlertService.taskName)) {
        // Firebase sağlıklı mı kontrol et
        final isFirebaseHealthy =
            await FirebaseHealthMonitor.instance.isFirebaseHealthy();

        if (isFirebaseHealthy) {
          // Firebase çalışıyor - FALLBACK'i durdur (pil için)
          final service = BackgroundAlertService.instance;
          await service.stopMonitoring();
          await service.startMonitoring(); // Sadece health check moduna geç
          return Future.value(true);
        }

        // Firebase çalışmıyor - FALLBACK AKTİF: Deprem kontrolü yap
        final service = BackgroundAlertService.instance;
        await service.checkForEarthquakes();
        // Her kontrol sonrası yeni görev schedule et (30-60 saniye sonra)
        await service.scheduleNextCheck();
        return Future.value(true);
      }
      return Future.value(false);
    } catch (e) {
      // Background task error - yine de sonraki görevi schedule et (sadece Firebase çalışmıyorsa)
      try {
        final isFirebaseHealthy =
            await FirebaseHealthMonitor.instance.isFirebaseHealthy();
        if (!isFirebaseHealthy) {
          final service = BackgroundAlertService.instance;
          await service.scheduleNextCheck();
        }
      } catch (_) {}
      return Future.value(false);
    }
  });
}
