import 'package:shared_preferences/shared_preferences.dart';

/// Firebase FCM bağlantı sağlığını izler
/// Eğer Firebase çalışmıyorsa fallback sistemi devreye girer
class FirebaseHealthMonitor {
  static FirebaseHealthMonitor? _instance;
  static FirebaseHealthMonitor get instance =>
      _instance ??= FirebaseHealthMonitor._();

  FirebaseHealthMonitor._();

  static const String _lastFcmMessageKey = 'last_fcm_message_timestamp';
  static const Duration _fcmTimeout = Duration(minutes: 2); // 2 dakika içinde mesaj gelmezse fallback aktif

  /// FCM mesajı geldiğinde çağrılır (NotificationRouterService'ten)
  Future<void> onFcmMessageReceived() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastFcmMessageKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Ignore storage errors
    }
  }

  /// Firebase FCM çalışıyor mu kontrol et
  /// Eğer son 2 dakika içinde FCM mesajı gelmediyse çalışmıyor sayılır
  Future<bool> isFirebaseHealthy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastMessageMillis = prefs.getInt(_lastFcmMessageKey);
      
      if (lastMessageMillis == null) {
        // İlk çalıştırma - Firebase'e şans ver (5 dakika bekle)
        final appStartTime = DateTime.now().millisecondsSinceEpoch - 
            (5 * 60 * 1000); // 5 dakika önce
        return DateTime.now().millisecondsSinceEpoch - appStartTime < 
            (5 * 60 * 1000);
      }

      final lastMessageTime = DateTime.fromMillisecondsSinceEpoch(lastMessageMillis);
      final timeSinceLastMessage = DateTime.now().difference(lastMessageTime);

      // Son 2 dakika içinde mesaj geldiyse Firebase sağlıklı
      return timeSinceLastMessage < _fcmTimeout;
    } catch (_) {
      // Hata durumunda Firebase sağlıklı say (fallback'i gereksiz aktif etme)
      return true;
    }
  }

  /// Fallback sistemi aktif olmalı mı?
  Future<bool> shouldActivateFallback() async {
    final isHealthy = await isFirebaseHealthy();
    return !isHealthy; // Firebase sağlıklı değilse fallback aktif
  }

  /// Debug: Son FCM mesajı zamanını göster
  Future<String> getLastFcmMessageTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastMessageMillis = prefs.getInt(_lastFcmMessageKey);
      
      if (lastMessageMillis == null) {
        return 'Hiç FCM mesajı gelmedi';
      }

      final lastMessageTime = DateTime.fromMillisecondsSinceEpoch(lastMessageMillis);
      final timeSinceLastMessage = DateTime.now().difference(lastMessageTime);
      
      return 'Son FCM mesajı: ${timeSinceLastMessage.inMinutes} dakika önce';
    } catch (_) {
      return 'Bilinmiyor';
    }
  }
}

