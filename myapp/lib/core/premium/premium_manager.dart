import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../services/supabase_service.dart';
import '../../features/group_system/data/services/group_earthquake_service.dart';
import '../../features/group_system/data/services/premium_expiry_handler.dart';
import 'platform_billing_service.dart';

/// Merkezi premium kontrol sistemi
/// PROJECT_PLAN.md: lib/core/premium/premium_manager.dart
class PremiumManager {
  static PremiumManager? _instance;
  static PremiumManager get instance => _instance ??= PremiumManager._();
  
  PremiumManager._();

  final _storage = const FlutterSecureStorage(); // Secure storage for sensitive data
  
  bool _isPremium = false;
  String? _subscriptionType;
  PremiumExpiryHandler? _expiryHandler;
  
  // Premium status change stream
  final _statusController = StreamController<bool>.broadcast();
  Stream<bool> get statusStream => _statusController.stream;

  /// Premium durumu kontrolü
  /// CRITICAL: Premium durumu SADECE platform billing'den gelir (Google Play / App Store)
  /// Local cache sadece platform billing'den premium geldiğinde kullanılır
  /// Platform billing'den premium yoksa, local cache'deki premium durumu YOK SAYILIR
  bool get isPremium {
    // ÖNCE platform billing'den premium durumunu kontrol et (Android: Google Play, iOS: App Store)
    final billingPremium = PlatformBillingService.instance.isPremium;
    
    // CRITICAL: Platform billing'den premium gelmiyorsa, local cache'deki premium durumu YOK SAYILIR
    if (!billingPremium) {
      return false; // Platform billing'den premium yok - premium değil
    }
    
    // Platform billing'den premium var - direkt true döndür
    // _isPremium sadece offline durumlar için kullanılır, ama billing'den premium varsa direkt true
    return true;
  }

  /// Subscription tipi
  String get subscriptionType => _subscriptionType ?? 'free';

  bool _isLoading = false; // Premium durumu yükleniyor mu?

  /// Premium durumunu yükle - Platform billing'den kontrol et
  /// CRITICAL: Premium durumu platform'dan gelir (Android: Google Play, iOS: App Store)
  /// Giriş yapmaya gerek yok - Platform zaten kullanıcıyı tanıyor
  /// Local cache sadece platform billing'den premium geldiğinde kullanılır
  Future<void> loadPremiumStatus() async {
    // Zaten yükleniyorsa tekrar yükleme
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    try {
      // Platform Billing Service'i başlat (Android: Google Play, iOS: App Store)
      // initialize() içinde zaten tekrar kontrol var, burada sadece bir kez çağrılıyor
      await PlatformBillingService.instance.initialize();
      
      // Restore purchases işleminin tamamlanması için kısa bir süre bekle
      // Bu, purchase stream'den purchase'ların gelmesi için zaman verir
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // ÖNCE platform billing'den premium durumunu kontrol et
      final billingPremium = PlatformBillingService.instance.isPremium;
      
      if (kDebugMode) {
        print('🔍 Premium durumu kontrol ediliyor: billingPremium=$billingPremium');
      }
      
      // CRITICAL: Platform billing'den premium gelmiyorsa, local cache'i temizle
      if (!billingPremium) {
        // Platform billing'den premium yok - local cache'i temizle
        await _clearLocalCache();
        
        _isPremium = false;
        _subscriptionType = 'free';
      } else {
        // Platform billing'den premium var - local cache'i güncelle
        await _updateSecureCache(true, 'premium', null);
        
        _isPremium = true;
        _subscriptionType = 'premium';
        
        // Firestore'a senkronize et (Server-side check için)
        await _syncStatusToFirestore(true);
      }
      
      // Stream'e bildir - billingPremium değerini kullan (isPremium getter'ı ile tutarlı)
      _statusController.add(billingPremium);
      
      // Platform billing stream'ini dinle
      PlatformBillingService.instance.premiumStatusStream.listen((isPremium) {
        _isPremium = isPremium;
        _statusController.add(isPremium);
        
        // Platform billing'den premium gelmiyorsa local cache'i temizle
        if (!isPremium) {
          _clearLocalCache();
        }
      });
    } catch (e) {
      // Hata durumunda premium'i deaktif et
      _isPremium = false;
      _subscriptionType = 'free';
      _statusController.add(false);
      
      // Local cache'i temizle
      await _clearLocalCache();
    } finally {
      _isLoading = false;
    }
  }
  
  /// Local cache'i temizle (Secure Storage + SharedPreferences)
  Future<void> _clearLocalCache() async {
    try {
      // Secure storage temizle
      await _storage.delete(key: 'is_premium');
      await _storage.delete(key: 'subscription_type');
      await _storage.delete(key: 'premium_expiry');
      
      // Legacy SharedPreferences temizle (Migration için)
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_premium');
      await prefs.remove('subscription_type');
      await prefs.remove('premium_expiry');
      
      // Firestore'a senkronize et (Premium değil olarak)
      await _syncStatusToFirestore(false);
    } catch (e) {
      // Cache temizleme hatası
    }
  }

  /// Secure Cache güncelle
  Future<void> _updateSecureCache(bool isPremium, String type, DateTime? expiry) async {
    try {
      await _storage.write(key: 'is_premium', value: isPremium.toString());
      await _storage.write(key: 'subscription_type', value: type);
      if (expiry != null) {
        await _storage.write(key: 'premium_expiry', value: expiry.millisecondsSinceEpoch.toString());
      }
    } catch (e) {
      // Write error
    }
  }

  /// Premium durumunu Supabase'e senkronize et
  /// DISABLED: Firestore kaldırıldı - Supabase'e geçiş yaptık
  /// Server-side validation için kritik önem taşır
  Future<void> _syncStatusToFirestore(bool isPremium) async {
    try {
      // FCM token'ı direkt al (Firebase Auth'a bağımlılık yok)
      final fcmToken = await _getFCMToken();
      if (fcmToken == null) {
        if (kDebugMode) {
          print('⚠️ Premium sync: FCM token bulunamadı');
        }
        return;
      }

      // Supabase'de users tablosuna premium durumunu kaydet
      await SupabaseService.instance.client
          .from('users')
          .update({
            'is_premium': isPremium,
            'premium_updated_at': DateTime.now().toIso8601String(),
          })
          .eq('fcm_token', fcmToken);
    } catch (e) {
      // Sync error - silent fail
      if (kDebugMode) {
        print('⚠️ Premium status sync hatası: $e');
      }
    }
  }

  /// FCM token'ı al (Firebase Auth'a bağımlılık yok)
  Future<String?> _getFCMToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('fcm_token');
    } catch (e) {
      return null;
    }
  }

  /// Premium durumunu kaydet (Local cache için)
  /// CRITICAL: Asıl premium durumu Google Play Billing'den gelir
  /// Bu metod sadece local cache için kullanılır
  Future<void> savePremiumStatus({
    required bool isPremium,
    DateTime? expiryDate,
    String? subscriptionType,
  }) async {
    try {
      final oldStatus = _isPremium;
      _isPremium = isPremium;
      _subscriptionType = subscriptionType ?? 'free';
      
      // Secure Storage'a kaydet
      await _updateSecureCache(isPremium, _subscriptionType!, expiryDate);
      
      // Firestore'a senkronize et
      await _syncStatusToFirestore(isPremium);
      
      // Notify listeners if status changed
      if (oldStatus != isPremium) {
        _statusController.add(isPremium);
        
        // Modül entegrasyonu
        if (isPremium) {
          await _enablePremiumServices();
        } else {
          await _disablePremiumServices();
          // Premium bitti - expiry handler'ı başlat
          _expiryHandler ??= PremiumExpiryHandler();
          await _expiryHandler!.handlePremiumStatusChange(isPremium);
        }
      }
    } catch (e) {
      // Error saving premium status
    }
  }

  /// Restore Purchase - "Hesabım Var" özelliği
  /// Platform'dan mevcut satın alımları geri yükler (Android: Google Play, iOS: App Store)
  Future<bool> restorePurchases() async {
    try {
      final restored = await PlatformBillingService.instance.restorePurchases();
      
      if (restored) {
        // Premium durumunu güncelle
        await loadPremiumStatus();
      }
      
      return restored;
    } catch (e) {
      return false;
    }
  }

  /// ⚠️ REMOVED: Test premium kaldırıldı
  /// CRITICAL: Artık sadece platform billing (Google Play / App Store) kullanılıyor
  /// Test için gerçek platform billing ile test edilmeli

  /// Premium'u deaktif et
  Future<void> disablePremium() async {
    await savePremiumStatus(
      isPremium: false,
      subscriptionType: 'free',
    );
  }
  
  /// Premium servisleri aktifleştir
  Future<void> _enablePremiumServices() async {
    try {
      // Grup deprem izleme başlat
      await GroupEarthquakeService.startGroupEarthquakeMonitoring();
    } catch (e) {
      // Service activation error
    }
  }
  
  /// Premium servisleri deaktifleştir
  Future<void> _disablePremiumServices() async {
    try {
      // Grup deprem izleme durdur
      GroupEarthquakeService.stopGroupEarthquakeMonitoring();
    } catch (e) {
      // Service deactivation error
    }
  }
  
  /// Dispose stream controller
  void dispose() {
    _statusController.close();
  }
}