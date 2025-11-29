import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

/// Merkezi SOS konum yönetimi servisi - Singleton pattern
/// CANLI KONUM TAKİBİ: Sürekli konum güncellemesi yapar
/// İLK AÇILIŞTA: Tam izin (always) ister
/// SONRAKI AÇILIŞLARDA: Mevcut izni kontrol eder
class SosLocationService {
  static final SosLocationService _instance = SosLocationService._internal();
  factory SosLocationService() => _instance;
  SosLocationService._internal();

  Position? _cachedPosition;
  DateTime? _lastUpdateTime;
  bool _isRequestingPermission = false;
  bool _isListening = false;
  
  // Stream controller for location updates
  final _locationController = StreamController<Position?>.broadcast();
  
  // Canlı konum takibi stream subscription
  StreamSubscription<Position>? _positionStreamSubscription;
  
  // Cache duration: 5 seconds (canlı takip için kısa)
  static const Duration _cacheDuration = Duration(seconds: 5);
  
  // SharedPreferences key
  static const String _firstTimeKey = 'sos_location_first_time';

  /// Current position (cached)
  Position? get currentPosition => _cachedPosition;
  
  /// Location stream - dinleyiciler bu stream'i dinleyebilir
  Stream<Position?> get locationStream => _locationController.stream;
  
  bool get isRequestingPermission => _isRequestingPermission;
  bool get hasValidCache => _cachedPosition != null && 
      _lastUpdateTime != null && 
      DateTime.now().difference(_lastUpdateTime!) < _cacheDuration;

  /// İlk başlatma - sayfa açıldığında çağrılır
  /// CANLI KONUM TAKİBİ başlatır
  /// Her sayfa açılışında çalışır (canlı takip devam eder)
  Future<void> initialize() async {
    debugPrint('🔄 [SOS Location] Servis başlatılıyor (canlı konum takibi)...');
    
    // Eğer canlı takip zaten aktifse, mevcut konumu stream'e gönder
    if (_isListening) {
      debugPrint('✅ [SOS Location] Canlı takip zaten aktif');
      if (_cachedPosition != null) {
        debugPrint('📍 [SOS Location] Cached konum stream\'e gönderiliyor: ${_cachedPosition!.latitude}, ${_cachedPosition!.longitude}');
        _locationController.add(_cachedPosition);
      } else {
        debugPrint('⚠️ [SOS Location] Cached konum yok, yeni konum alınıyor...');
        // Cached konum yoksa yeni konum al
        try {
          final position = await getCurrentLocation(forceRefresh: true);
          if (position != null) {
            debugPrint('✅ [SOS Location] Yeni konum alındı ve stream\'e gönderildi');
          }
        } catch (e) {
          debugPrint('❌ [SOS Location] Konum alınamadı: $e');
        }
      }
      return;
    }
    
    // İzin kontrolü ve canlı konum takibini başlat
    await _requestPermissionAndStartListening();
  }

  /// İzin iste ve canlı konum takibini başlat
  Future<void> _requestPermissionAndStartListening() async {
    if (_isRequestingPermission) {
      debugPrint('⚠️ [SOS Location] İzin zaten isteniyor...');
      return;
    }

    try {
      _isRequestingPermission = true;

      // İlk açılış kontrolü
      final prefs = await SharedPreferences.getInstance();
      final isFirstTime = prefs.getBool(_firstTimeKey) ?? true;

      // Mevcut izin durumunu kontrol et
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint('🔍 [SOS Location] Mevcut izin durumu: $permission');
      debugPrint('🔍 [SOS Location] İlk açılış: $isFirstTime');

      // İlk açılışta tam izin (always) iste
      if (isFirstTime) {
        debugPrint('🆕 [SOS Location] İlk açılış - tam izin (always) isteniyor...');
        
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          debugPrint('🔍 [SOS Location] İzin istendi, yeni durum: $permission');
        }

        // Eğer whileInUse verildiyse, always'a yükseltmeyi dene
        // NOT: Android'de whileInUse'dan always'a yükseltme için kullanıcı ayarlara gitmeli
        // Bu yüzden sadece bilgilendirme yapıyoruz
        if (permission == LocationPermission.whileInUse) {
          debugPrint('⚠️ [SOS Location] whileInUse verildi (always için ayarlara gitmeniz gerekebilir)');
          // whileInUse yeterli, canlı takip çalışır
        }

        // İlk açılış flag'ini kaydet
        await prefs.setBool(_firstTimeKey, false);
      }

      // İzin durumuna göre işlem yap
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        debugPrint('✅ [SOS Location] İzin verilmiş, canlı konum takibi başlatılıyor...');
        await _startLocationStream();
      } else if (permission == LocationPermission.denied) {
        debugPrint('⚠️ [SOS Location] İzin reddedilmiş');
        _locationController.add(null);
      } else if (permission == LocationPermission.deniedForever) {
        debugPrint('❌ [SOS Location] İzin kalıcı olarak reddedilmiş');
        _locationController.add(null);
      }
    } catch (e) {
      debugPrint('❌ [SOS Location] İzin kontrolü hatası: $e');
      _locationController.add(null);
    } finally {
      _isRequestingPermission = false;
    }
  }

  /// Canlı konum takibini başlat (stream-based)
  Future<void> _startLocationStream() async {
    if (_isListening) {
      debugPrint('✅ [SOS Location] Canlı takip zaten aktif');
      return;
    }

    try {
      // Konum servislerinin açık olup olmadığını kontrol et
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      debugPrint('📍 [SOS Location] Konum servisleri açık mı: $serviceEnabled');

      if (!serviceEnabled) {
        debugPrint('❌ [SOS Location] Konum servisleri kapalı');
        _locationController.add(null);
        return;
      }

      debugPrint('🔄 [SOS Location] Canlı konum takibi başlatılıyor...');
      _isListening = true;

      // İlk konumu al
      final initialPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _updatePosition(initialPosition);

      // Canlı konum stream'ini başlat
      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10, // 10 metre değişiklikte güncelle
        ),
      ).listen(
        (position) {
          _updatePosition(position);
        },
        onError: (error) {
          debugPrint('❌ [SOS Location] Konum stream hatası: $error');
          _locationController.add(null);
        },
      );

      debugPrint('✅ [SOS Location] Canlı konum takibi başlatıldı');
    } catch (e) {
      debugPrint('❌ [SOS Location] Canlı takip başlatma hatası: $e');
      _isListening = false;
      _locationController.add(null);
    }
  }

  /// Konumu güncelle ve stream'e gönder
  void _updatePosition(Position position) {
    _cachedPosition = position;
    _lastUpdateTime = DateTime.now();

    debugPrint(
        '📍 [SOS Location] Konum güncellendi: ${position.latitude}, ${position.longitude}');

    // Stream'e bildir
    _locationController.add(position);
  }

  /// İzin durumunu kontrol et (izin varsa direkt konum al)
  Future<void> checkPermissionAndGetLocation() async {
    // Eğer zaten izin isteniyorsa, bekle
    if (_isRequestingPermission) {
      debugPrint('⚠️ [SOS Location] İzin zaten isteniyor, bekleniyor...');
      return;
    }

    // Eğer canlı takip aktifse, zaten konum geliyor
    if (_isListening) {
      debugPrint('✅ [SOS Location] Canlı takip aktif, konum zaten geliyor');
      if (_cachedPosition != null) {
        _locationController.add(_cachedPosition);
      }
      return;
    }

    // Canlı takip yoksa başlat
    await _requestPermissionAndStartListening();
  }

  /// Konum al (cache kontrolü ile)
  Future<Position?> getCurrentLocation({bool forceRefresh = false}) async {
    // Force refresh değilse ve geçerli cache varsa, cache'i döndür
    if (!forceRefresh && hasValidCache) {
      debugPrint('✅ [SOS Location] Cache\'den konum döndürülüyor');
      return _cachedPosition;
    }

    // Canlı takip aktifse, mevcut konumu döndür
    if (_isListening && _cachedPosition != null) {
      return _cachedPosition;
    }

    // Canlı takip yoksa başlat
    await _requestPermissionAndStartListening();
    
    // Kısa bir delay ile konum gelmesini bekle
    await Future.delayed(const Duration(milliseconds: 500));
    return _cachedPosition;
  }

  /// Canlı konum takibini durdur
  void stopLocationStream() {
    if (_isListening) {
      debugPrint('🛑 [SOS Location] Canlı konum takibi durduruluyor...');
      _positionStreamSubscription?.cancel();
      _positionStreamSubscription = null;
      _isListening = false;
    }
  }

  /// Cache'i temizle (sayfa kapatıldığında veya logout'ta)
  void clearCache() {
    debugPrint('🗑️ [SOS Location] Cache temizleniyor...');
    _cachedPosition = null;
    _lastUpdateTime = null;
    _locationController.add(null);
  }

  /// Servisi temizle (dispose)
  void dispose() {
    stopLocationStream();
    _locationController.close();
  }
}
