import 'package:flutter/widgets.dart';
import 'dart:async';
import '../../presentation/controllers/full_screen_alert_controller.dart';
import 'firestore_history_sync_service.dart';

/// App Lifecycle Monitor - Uygulama durumuna göre monitoring yönetir
/// Firebase FCM tüm durumlarda çalışıyor, sadece pending alert'leri yönetiyoruz
class AppLifecycleMonitor {
  static AppLifecycleMonitor? _instance;
  static AppLifecycleMonitor get instance =>
      _instance ??= AppLifecycleMonitor._();

  AppLifecycleMonitor._();

  AppLifecycleState? _currentState;
  Timer? _historySyncTimer;

  /// Initialize lifecycle monitoring
  void initialize(WidgetsBindingObserver observer) {
    // Lifecycle changes are handled by the observer
  }

  /// Handle app lifecycle state change
  Future<void> handleLifecycleChange(AppLifecycleState state) async {
    if (_currentState == state) return;

    _currentState = state;

    switch (state) {
      case AppLifecycleState.resumed:
        // Uygulama açık ve aktif
        await _onAppResumed();
        break;
      case AppLifecycleState.inactive:
        // Uygulama geçici olarak pasif (ör: bildirim geldi)
        // Hiçbir şey yapma - monitoring devam etsin
        break;
      case AppLifecycleState.paused:
        // Uygulama arkaplanda
        await _onAppPaused();
        break;
      case AppLifecycleState.detached:
        // Uygulama kapatılıyor
        await _onAppDetached();
        break;
      case AppLifecycleState.hidden:
        // Uygulama gizlendi (Android 14+)
        await _onAppPaused();
        break;
    }
  }

  /// Uygulama açık ve aktif olduğunda
  Future<void> _onAppResumed() async {
    // Firebase FCM zaten tüm durumlarda çalışıyor (foreground + background)
    // Sadece pending alert'leri göster
    FullScreenAlertController.instance.onAppResumed();
    
    // CRITICAL: Uygulama açıldığında geçmiş depremleri sync et
    // Ve periyodik olarak yeni depremleri çek (5 dakikada bir)
    await FirestoreHistorySyncService.instance.syncLatest();
    _startHistorySyncTimer();
  }
  
  /// Periyodik olarak Firestore'dan yeni depremleri çek
  void _startHistorySyncTimer() {
    _historySyncTimer?.cancel();
    _historySyncTimer = Timer.periodic(
      const Duration(minutes: 5), // 5 dakikada bir geçmiş depremleri sync et
      (timer) async {
        try {
          await FirestoreHistorySyncService.instance.syncLatest();
        } catch (_) {
          // Sync hatası - kritik değil
        }
      },
    );
  }

  /// Uygulama arkaplanda olduğunda
  Future<void> _onAppPaused() async {
    // Firebase FCM arka planda da çalışmaya devam ediyor
    // Hiçbir şey yapma - Firebase push notification'ları dinlemeye devam ediyor
    _historySyncTimer?.cancel();
    _historySyncTimer = null;
  }

  /// Uygulama kapatılıyor
  Future<void> _onAppDetached() async {
    // Firebase FCM uygulama kapalıyken de çalışmaya devam ediyor
    // Hiçbir şey yapma
  }

  void dispose() {
    // Firebase FCM lifecycle'dan bağımsız çalışıyor
    // Timer'ları temizle
    _historySyncTimer?.cancel();
    _historySyncTimer = null;
  }
}
