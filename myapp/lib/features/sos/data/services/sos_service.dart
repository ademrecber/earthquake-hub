import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../../domain/entities/sos_call_entity.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../presentation/services/sos_location_service.dart';
import 'dart:async';

/// SOS servisi - iş mantığı
class SosService {
  final SosRepository _repository;
  Timer? _locationUpdateTimer;

  SosService(this._repository);

  /// Free kullanıcı günlük limit kontrolü
  /// CRITICAL: Firebase'den kontrol et (uygulama sıfırlanınca da çalışsın)
  Future<bool> canSendSos() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (isPremium) return true; // Premium: sınırsız

    // Free: günde 1 kez - Firebase'den kontrol et
    try {
      final anonymousId = await _getOrCreateAnonymousUserId();
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      // Firebase'de bugün SOS gönderilmiş mi kontrol et
      final todaySosCalls = await _repository.getUserSosCallsByDate(anonymousId, today);
      
      // Bugün aktif veya tamamlanmış SOS var mı?
      final hasTodaySos = todaySosCalls.any((call) => 
        call.status == SosStatus.active || 
        call.status == SosStatus.helpComing
      );
      
      return !hasTodaySos;
    } catch (e) {
      // Firebase hatası - SharedPreferences'e fallback
      debugPrint('⚠️ [SOS] Firebase limit kontrolü hatası, SharedPreferences kullanılıyor: $e');
      final prefs = await SharedPreferences.getInstance();
      final lastSosDate = prefs.getString('last_sos_date');
      final today = DateTime.now().toIso8601String().split('T')[0];
      return lastSosDate != today;
    }
  }

  /// Free kullanıcılar için anonymous user ID oluştur veya mevcut olanı getir
  /// CRITICAL: Firebase Anonymous Authentication kullan (Firestore rules için)
  Future<String> _getOrCreateAnonymousUserId() async {
    try {
      final auth = FirebaseAuth.instance;
      
      // Eğer zaten anonymous kullanıcı giriş yapmışsa, onu kullan
      if (auth.currentUser != null && auth.currentUser!.isAnonymous) {
        return auth.currentUser!.uid;
      }
      
      // Eğer premium kullanıcı giriş yapmışsa, onu kullan
      if (auth.currentUser != null && !auth.currentUser!.isAnonymous) {
        return auth.currentUser!.uid;
      }
      
      // Anonymous kullanıcı girişi yap
      final userCredential = await auth.signInAnonymously();
      debugPrint('✅ [SOS] Firebase Anonymous Authentication başarılı: ${userCredential.user?.uid}');
      
      return userCredential.user!.uid;
    } catch (e) {
      // Firebase Anonymous Auth hatası - fallback olarak manuel ID oluştur
      debugPrint('⚠️ [SOS] Firebase Anonymous Auth hatası, fallback kullanılıyor: $e');
      final prefs = await SharedPreferences.getInstance();
      String? anonymousId = prefs.getString('anonymous_user_id');
      
      if (anonymousId == null || anonymousId.isEmpty) {
        // Yeni anonymous ID oluştur
        anonymousId = 'anonymous_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
        await prefs.setString('anonymous_user_id', anonymousId);
      }
      
      return anonymousId;
    }
  }

  /// SOS çağrısı gönder
  Future<String> sendSosCall({
    required String userName,
    required String phone,
    String? message,
    required double latitude,
    required double longitude,
  }) async {
    // Limit kontrolü
    if (!await canSendSos()) {
      throw Exception('Günlük SOS hakkınızı kullandınız. Premium\'a yükseltin.');
    }

    // CRITICAL: Free kullanıcılar için giriş zorunlu değil
    // Premium kullanıcılar için giriş zorunlu (geçmiş kaydediliyor)
    String userId;
    final isPremium = PremiumManager.instance.isPremium;
    
    if (isPremium) {
      // Premium: Giriş zorunlu (geçmiş kaydediliyor)
      final authUserId = PlatformAuthService.userId;
      if (authUserId == null) {
        throw Exception('Premium kullanıcılar için giriş yapmanız gerekiyor');
      }
      userId = authUserId;
    } else {
      // Free: Giriş zorunlu değil, anonymous ID kullan
      userId = await _getOrCreateAnonymousUserId();
    }

    final now = DateTime.now();

    if (isPremium) {
      // Premium: Veritabanına kaydet (geçmiş için)
      final expiresAt = now.add(const Duration(hours: 2)); // 2 saat sonra otomatik sonlandırma

      final sosCall = SosCallEntity(
        id: '', // Firestore otomatik oluşturacak
        userId: userId,
        userName: userName,
        phone: phone,
        message: message,
        location: SosLocation(
          latitude: latitude,
          longitude: longitude,
        ),
        status: SosStatus.active,
        createdAt: now,
        updatedAt: now,
        helpAcceptedBy: [],
        helpConfirmedBy: [],
        isPremium: isPremium,
        expiresAt: expiresAt,
      );

      final callId = await _repository.createSosCall(sosCall);

      // Konum güncelleme timer'ını başlat (3 dakikada bir)
      _startLocationUpdateTimer(callId);

      return callId;
    } else {
      // Free: Firebase'e kaydet (geçmiş olarak değil, sadece aktif durum için)
      // CRITICAL: Uygulama sıfırlanınca da limit kontrolü çalışsın
      final expiresAt = now.add(const Duration(hours: 2)); // 2 saat sonra otomatik sonlandırma

      final sosCall = SosCallEntity(
        id: '', // Firestore otomatik oluşturacak
        userId: userId,
        userName: userName,
        phone: phone,
        message: message,
        location: SosLocation(
          latitude: latitude,
          longitude: longitude,
        ),
        status: SosStatus.active,
        createdAt: now,
        updatedAt: now,
        helpAcceptedBy: [],
        helpConfirmedBy: [],
        isPremium: false,
        expiresAt: expiresAt,
      );

      // Firebase'e kaydet (geçmiş olarak değil, sadece aktif durum için)
      final callId = await _repository.createSosCall(sosCall);
      debugPrint('✅ [SOS] Free kullanıcı SOS çağrısı Firebase\'e kaydedildi: $callId');

      // Bildirim göndermek için Cloud Function'ı çağır
      try {
        final functions = FirebaseFunctions.instance;
        final callable = functions.httpsCallable('sendSosNotification');
        debugPrint('📤 [SOS] Cloud Function çağrılıyor...');
        final result = await callable.call({
          'userName': userName,
          'phone': phone,
          'message': message,
          'latitude': latitude,
          'longitude': longitude,
          'userId': userId,
          'isPremium': false,
        });
        debugPrint('✅ [SOS] Cloud Function başarılı: ${result.data}');
      } catch (e, stackTrace) {
        // Bildirim hatası kritik değil, devam et
        debugPrint('⚠️ [SOS] Bildirim gönderme hatası: $e');
        debugPrint('⚠️ [SOS] Stack trace: $stackTrace');
        // Cloud Function deploy edilmemiş olabilir, bu durumda devam et
      }

      // Free kullanıcılar için konum güncelleme timer'ı başlatma (maliyet)
      // Sadece bildirim gönderildi, aktif durum Firebase'de

      return callId;
    }
  }

  /// Konum güncelleme timer'ını başlat (3 dakikada bir)
  /// MERKEZI SERVIS: SosLocationService kullanılıyor
  void _startLocationUpdateTimer(String callId) {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 3), (timer) async {
      try {
        // Merkezi konum servisini kullan
        final locationService = SosLocationService();
        final position = await locationService.getCurrentLocation(forceRefresh: true);
        
        if (position != null) {
          await _repository.updateSosCallLocation(
            callId,
            SosLocation(
              latitude: position.latitude,
              longitude: position.longitude,
            ),
          );
        }
      } catch (e) {
        // Konum alınamadı - sessizce devam et
        debugPrint('⚠️ [SOS] Konum güncelleme hatası: $e');
      }
    });
  }

  /// Konum güncelleme timer'ını durdur
  void _stopLocationUpdateTimer() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }

  /// Kullanıcının aktif SOS çağrısını getir
  Future<SosCallEntity?> getActiveSosCall() async {
    final isPremium = PremiumManager.instance.isPremium;
    String userId;
    
    if (isPremium) {
      // Premium: Giriş yapılmış kullanıcı ID'si
      userId = PlatformAuthService.userId ?? '';
      if (userId.isEmpty) return null;
    } else {
      // Free: Anonymous ID
      userId = await _getOrCreateAnonymousUserId();
    }

    // Her iki durumda da Firebase'den getir
    final sosCall = await _repository.getUserActiveSosCall(userId);
    
    if (sosCall != null) {
      // Premium kullanıcılar için konum güncelleme timer'ı başlat
      if (isPremium) {
        _startLocationUpdateTimer(sosCall.id);
      }
      
      // Süresi dolmuş mu kontrol et (free kullanıcılar için)
      if (!isPremium && sosCall.expiresAt != null && 
          DateTime.now().isAfter(sosCall.expiresAt!)) {
        // Süresi dolmuş, sil
        await _repository.deleteSosCall(sosCall.id);
        return null;
      }
    }

    return sosCall;
  }

  /// Belirli bir kullanıcının aktif SOS çağrısını getir (grup sayfası için)
  Future<SosCallEntity?> getActiveSosCallForUser(String userId) async {
    return await _repository.getUserActiveSosCall(userId);
  }

  /// Yardım kabul et
  Future<void> acceptHelp(String callId) async {
    final userId = PlatformAuthService.userId;
    if (userId == null) {
      throw Exception('Giriş yapmanız gerekiyor');
    }

    await _repository.acceptHelp(callId, userId);
  }

  /// Yardımı onayla
  Future<void> confirmHelp(String callId) async {
    final userId = PlatformAuthService.userId;
    if (userId == null) {
      throw Exception('Giriş yapmanız gerekiyor');
    }

    await _repository.confirmHelp(callId, userId);
  }

  /// SOS çağrısını iptal et
  /// Free kullanıcılar için çağrı silinir, premium kullanıcılar için sadece status güncellenir
  Future<void> cancelSosCall(String callId) async {
    final isPremium = PremiumManager.instance.isPremium;
    
    if (isPremium) {
      // Premium: Sadece status güncelle, veritabanında kalsın (geçmiş için)
      await _repository.cancelSosCall(callId);
    } else {
      // Free: Firebase'den sil (geçmiş olarak saklanmaz)
      await _repository.deleteSosCall(callId);
    }
    
    _stopLocationUpdateTimer();
  }

  /// SOS çağrısını tamamla
  /// Free kullanıcılar için çağrı silinir, premium kullanıcılar için sadece status güncellenir
  Future<void> completeSosCall(String callId) async {
    final isPremium = PremiumManager.instance.isPremium;
    
    if (isPremium) {
      // Premium: Sadece status güncelle, veritabanında kalsın (geçmiş için)
      await _repository.completeSosCall(callId);
    } else {
      // Free: Firebase'den sil (geçmiş olarak saklanmaz)
      await _repository.deleteSosCall(callId);
    }
    
    _stopLocationUpdateTimer();
  }

  /// Yakındaki aktif SOS çağrılarını getir (kullanıcının kendi çağrısı hariç)
  Future<List<SosCallEntity>> getNearbySosCalls({
    required double latitude,
    required double longitude,
    double radiusKm = 30.0,
  }) async {
    debugPrint('🔍 [SOS] getNearbySosCalls başlatılıyor: $latitude, $longitude, ${radiusKm}km');
    
    // Tüm aktif çağrıları getir
    final allActiveCalls = await _repository.getActiveSosCalls(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );

    debugPrint('📊 [SOS] Tüm aktif çağrılar: ${allActiveCalls.length} adet');

    // Kullanıcının kendi çağrısını filtrele
    final isPremium = PremiumManager.instance.isPremium;
    String? currentUserId;
    
    if (isPremium) {
      currentUserId = PlatformAuthService.userId;
      debugPrint('👤 [SOS] Premium kullanıcı ID: $currentUserId');
    } else {
      currentUserId = await _getOrCreateAnonymousUserId();
      debugPrint('👤 [SOS] Free kullanıcı (anonymous) ID: $currentUserId');
    }

    // Kendi çağrısını filtrele
    final nearbyCalls = currentUserId != null
        ? allActiveCalls.where((call) {
            final isOwnCall = call.userId == currentUserId;
            if (isOwnCall) {
              debugPrint('🚫 [SOS] Kendi çağrısı filtrelendi: ${call.id}');
            }
            return !isOwnCall;
          }).toList()
        : allActiveCalls;

    debugPrint('✅ [SOS] Filtrelenmiş yakındaki çağrılar: ${nearbyCalls.length} adet');

    // Mesafeye göre sırala (en yakından en uzağa)
    nearbyCalls.sort((a, b) {
      final distA = Geolocator.distanceBetween(
        latitude,
        longitude,
        a.location.latitude,
        a.location.longitude,
      );
      final distB = Geolocator.distanceBetween(
        latitude,
        longitude,
        b.location.latitude,
        b.location.longitude,
      );
      return distA.compareTo(distB);
    });

    return nearbyCalls;
  }

  /// Yakındaki aktif SOS çağrılarını dinle (realtime)
  Stream<List<SosCallEntity>> watchNearbySosCalls({
    required double latitude,
    required double longitude,
    double radiusKm = 30.0,
  }) {
    return _repository.watchActiveSosCalls(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );
  }

  /// Premium kullanıcılar için geçmiş SOS çağrılarını getir
  /// Free kullanıcılar için boş liste döner
  Future<List<SosCallEntity>> getUserSosHistory() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (!isPremium) {
      // Free kullanıcılar için geçmiş yok
      return [];
    }

    final userId = PlatformAuthService.userId;
    if (userId == null) {
      return [];
    }

    // Premium: Tüm çağrıları getir (aktif, tamamlanan, iptal edilen)
    return await _repository.getUserSosCalls(userId);
  }

  /// Temizlik
  void dispose() {
    _stopLocationUpdateTimer();
  }
}
