import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/enums/alert_severity.dart'; // Yeni import
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../../multi_location/domain/entities/saved_location.dart';
import 'alert_criteria_storage.dart';
import 'earthquake_history_service.dart';
import '../../../notifications/core/notification_context.dart';
import '../../../notifications/core/notification_engine.dart';
import '../../../notifications/modules/earthquake_alert_notification_module.dart';

/// Firestore real-time listener - EN HIZLI BİLDİRİM SİSTEMİ
/// Yeni depremler Firestore'a yazıldığı anda (1-2 saniye içinde) bildirim gönderir
/// Modüler yapı - diğer sistemlerle çakışmaz
class FirestoreRealtimeListener {
  static FirestoreRealtimeListener? _instance;
  static FirestoreRealtimeListener get instance =>
      _instance ??= FirestoreRealtimeListener._();

  FirestoreRealtimeListener._();

  StreamSubscription<QuerySnapshot>? _subscription;
  bool _isListening = false;
  final Set<String> _processedEarthquakeIds = {}; // Duplicate kontrolü

  // PERFORMANCE: Cache for criteria and locations (refresh every 30 seconds)
  AlertCriteria? _cachedCriteria;
  List<SavedLocation>? _cachedLocations;
  DateTime? _cacheTimestamp;
  static const _cacheValidityDuration = Duration(seconds: 30);

  /// Real-time listener'ı başlat
  Future<void> startListening() async {
    if (_isListening) return;

    try {
      _isListening = true;
      
      // Son 1 saat içindeki depremleri dinle (çok eski depremler için bildirim gönderme)
      // CRITICAL: occurredAt Timestamp olarak kaydediliyor, Timestamp karşılaştırması yapmalıyız
      final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
      final oneHourAgoTimestamp = Timestamp.fromDate(oneHourAgo);
      
      _subscription = FirebaseFirestore.instance
          .collection('earthquakes')
          .where('occurredAt', isGreaterThan: oneHourAgoTimestamp) // Timestamp karşılaştırması
          .orderBy('occurredAt', descending: true)
          .limit(50) // Son 50 deprem
          .snapshots()
          .listen(
            _onEarthquakeSnapshot,
            onError: (error) {
              if (kDebugMode) {
                print('🚨 FirestoreRealtimeListener ERROR: $error');
              }
              // Hata durumunda listener'ı yeniden başlatmayı dene
              _isListening = false;
              Future.delayed(const Duration(seconds: 5), () {
                if (!_isListening) {
                  startListening();
                }
              });
            },
          );

      if (kDebugMode) {
        print('✅ FirestoreRealtimeListener started');
      }
    } catch (e) {
      _isListening = false;
      if (kDebugMode) {
        print('🚨 FirestoreRealtimeListener start error: $e');
      }
    }
  }

  /// Real-time listener'ı durdur
  Future<void> stopListening() async {
    _isListening = false;
    await _subscription?.cancel();
    _subscription = null;
    _processedEarthquakeIds.clear();
    
    if (kDebugMode) {
      print('⏹️ FirestoreRealtimeListener stopped');
    }
  }

  /// Firestore snapshot'ı geldiğinde çağrılır
  Future<void> _onEarthquakeSnapshot(QuerySnapshot snapshot) async {
    if (!_isListening) return;

    try {
      // Sadece yeni eklenen depremleri işle (documentChanges)
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final doc = change.doc;
          final earthquakeId = doc.id;
          
          // Duplicate kontrolü
          if (_processedEarthquakeIds.contains(earthquakeId)) {
            continue;
          }
          _processedEarthquakeIds.add(earthquakeId);

          // Firestore document'ını EarthquakeEntity'ye çevir
          final earthquake = _mapToEntity(doc.data() as Map<String, dynamic>, earthquakeId);
          
          // Kullanıcı kriterlerine göre kontrol et
          await _checkAndNotify(earthquake);
        }
      }

      // Eski ID'leri temizle (memory leak önleme)
      if (_processedEarthquakeIds.length > 1000) {
        _processedEarthquakeIds.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 FirestoreRealtimeListener process error: $e');
      }
    }
  }

  /// Kullanıcı kriterlerine göre kontrol et ve bildirim gönder
  /// PERFORMANCE: Cache kullanarak her deprem için tekrar yükleme yapmaz
  Future<void> _checkAndNotify(EarthquakeEntity earthquake) async {
    try {
      // PERFORMANCE: Cache'den kriterleri al (30 saniye içinde)
      final now = DateTime.now();
      AlertCriteria criteria;
      if (_cachedCriteria != null &&
          _cacheTimestamp != null &&
          now.difference(_cacheTimestamp!) < _cacheValidityDuration) {
        criteria = _cachedCriteria!;
      } else {
        criteria = await AlertCriteriaStorage.load();
        _cachedCriteria = criteria;
        _cacheTimestamp = now;
      }

      if (!criteria.isActive) {
        return; // Bildirimler kapalı
      }

      // Magnitude kontrolü
      if (earthquake.magnitude < criteria.minMagnitude) {
        return; // Kriterleri karşılamıyor
      }

      // PERFORMANCE: Cache'den konumları al (30 saniye içinde)
      List<SavedLocation> userLocations;
      if (_cachedLocations != null &&
          _cacheTimestamp != null &&
          now.difference(_cacheTimestamp!) < _cacheValidityDuration) {
        userLocations = _cachedLocations!;
      } else {
        final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
        userLocations = await multiLocationService.getActiveLocations();
        _cachedLocations = userLocations;
        _cacheTimestamp = now;
      }

      // Kullanıcı konumlarını yükle - SADECE AKTİF konumlar için bildirim gönder
      // CRITICAL: Pasif konumlar için bildirim gönderilmemeli
      if (userLocations.isEmpty) {
        return; // Aktif konum yok
      }

      // Eski deprem kontrolü - 30 dakikadan eskiyse bildirim gönderme
      // NOT: Firebase Cloud Functions depremleri Firestore'a yazarken gecikme olabilir
      // Bu yüzden 30 dakika eşiği kullanıyoruz (AFAD API gecikmesi için)
      final ageMinutes =
          DateTime.now().difference(earthquake.dateTime).inMinutes;
      if (ageMinutes > 30) {
        if (kDebugMode) {
          print(
            '⏱️ FirestoreRealtimeListener eski depremi atladı: '
            'M${earthquake.magnitude} ($ageMinutes dk)',
          );
        }
        return;
      }

      // En yakın konumu bul
      double nearestDistance = double.infinity;
      String? nearestLocationName;
      
      for (final location in userLocations) {
        final distance = _calculateDistance(
          earthquake.latitude,
          earthquake.longitude,
          location.latitude,
          location.longitude,
        );
        
        if (distance < nearestDistance) {
          nearestDistance = distance;
          nearestLocationName = location.name;
        }
      }

      // Mesafe kontrolü
      if (nearestDistance > criteria.maxDistanceKm) {
        return; // Çok uzak
      }

      // Duplicate kontrolü (history service ile)
      final isProcessed = await EarthquakeHistoryService.instance
          .isEarthquakeProcessed(earthquake.id);
      if (isProcessed) {
        return; // Zaten işlenmiş
      }

      // Mark as processed
      await EarthquakeHistoryService.instance.markEarthquakeAsProcessed(earthquake.id);

      // Depremin yaşını kontrol et - 5 dakikadan eskiyse sadece push notification
      // 5 dakikadan yeni ise tam ekran widget göster
      final isRecentEarthquake = ageMinutes <= 5;

      // Alert oluştur
      final alert = EarthquakeAlert(
        id: '${earthquake.id}_${DateTime.now().millisecondsSinceEpoch}',
        earthquake: earthquake,
        distanceFromUserKm: nearestDistance,
        nearestLocationName: nearestLocationName ?? 'Kayıtlı Konum',
        alertTime: DateTime.now(),
        severity: AlertSeverityExtension.fromMagnitude(earthquake.magnitude),
        wasNotificationSent: false,
        wasSoundPlayed: false,
        wasVibrationTriggered: false,
        timestamp: DateTime.now(),
        message:
            'M${earthquake.magnitude} deprem ${nearestLocationName ?? "Kayıtlı Konum"} yakınında (${nearestDistance.toStringAsFixed(1)} km)',
      );

      // NotificationEngine ile bildirim gönder (modüler)
      // CRITICAL: Sadece 5 dakikadan yeni depremler için tam ekran widget göster
      // Eski depremler için sadece push notification göster
      await NotificationEngine.instance.dispatchPayload(
        EarthquakeAlertNotificationModule.moduleType,
        alert,
        context: NotificationContext(
          source: NotificationSource.firestoreRealtime, // Real-time listener
          isBackground: false, // Real-time listener foreground'da çalışır
          metadata: {
            'criteria': criteria,
            'forceFullScreen': isRecentEarthquake, // Sadece yeni depremler için tam ekran
            'isNewlyDiscovered': isRecentEarthquake, // Yeni keşfedilmiş flag
            'earthquakeAgeMinutes': ageMinutes, // Deprem yaşı (log için)
          },
        ),
      );

      // History'ye kaydet
      await EarthquakeHistoryService.instance.saveEarthquakesToHistory([earthquake]);

      if (kDebugMode) {
        print('🚨 REAL-TIME ALERT: M${earthquake.magnitude} - ${earthquake.location} (${nearestDistance.toStringAsFixed(1)} km)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 FirestoreRealtimeListener checkAndNotify error: $e');
      }
    }
  }

  /// Firestore document'ını EarthquakeEntity'ye çevir
  EarthquakeEntity _mapToEntity(Map<String, dynamic> data, String docId) {
    try {
      return EarthquakeEntity(
        id: data['eventId']?.toString() ?? docId,
        magnitude: (data['magnitude'] as num?)?.toDouble() ?? 0.0,
        location: data['location']?.toString() ?? 'Bilinmeyen Konum',
        dateTime: _parseTimestamp(data['occurredAt']),
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
        depth: (data['depth'] as num?)?.toDouble() ?? 0.0,
        source: data['source']?.toString() ?? 'AFAD',
      );
    } catch (e) {
      // Parse hatası - default değerlerle döndür
      return EarthquakeEntity(
        id: docId,
        magnitude: 0.0,
        location: 'Bilinmeyen',
        dateTime: DateTime.now(),
        latitude: 0.0,
        longitude: 0.0,
        depth: 0.0,
        source: 'AFAD',
      );
    }
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  /// Haversine mesafe hesaplama
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) * math.cos(_toRadians(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * math.pi / 180;
  }

  bool get isListening => _isListening;
}
