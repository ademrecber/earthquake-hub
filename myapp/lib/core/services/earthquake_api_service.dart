import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../features/earthquake/data/models/earthquake_model.dart';
import '../../features/earthquake/data/datasources/earthquake_remote_datasource.dart';

/// Merkezi Deprem API Servisi
/// Tüm API çağrıları bu servisten geçer - cache ile optimize edilmiş
/// CRITICAL: Background service ve live monitor için kullanılır
/// Liste sayfası ve harita Firestore kullanmalı (tek kaynak)
class EarthquakeApiService {
  static final EarthquakeApiService _instance = EarthquakeApiService._internal();
  factory EarthquakeApiService() => _instance;
  EarthquakeApiService._internal();

  final EarthquakeRemoteDataSourceImpl _dataSource = 
      EarthquakeRemoteDataSourceImpl(dio: Dio());
  
  // Cache: 5 dakika (bildirimler için yeterli)
  static const Duration _cacheDuration = Duration(minutes: 5);
  static const String _cacheKeyPrefix = 'earthquake_api_cache_';
  
  /// Deprem verilerini getir (cache ile)
  /// CRITICAL: Sadece background service ve live monitor için kullanılmalı
  /// Liste sayfası ve harita Firestore kullanmalı
  Future<List<EarthquakeModel>> getEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
    List<String>? networks,
    bool forceRefresh = false, // Cache'i bypass et
  }) async {
    // Cache key oluştur
    final cacheKey = _getCacheKey(
      minMagnitude: minMagnitude,
      country: country,
      networks: networks,
    );
    
    // Cache kontrolü
    if (!forceRefresh) {
      final cached = await _getCachedData(cacheKey);
      if (cached != null) {
        return cached;
      }
    }
    
    // API'den çek
    try {
      final earthquakes = await _dataSource.getEarthquakes(
        minMagnitude: minMagnitude,
        limit: limit,
        country: country,
        networks: networks,
      );
      
      // Cache'e kaydet
      await _saveToCache(cacheKey, earthquakes);
      
      return earthquakes;
    } catch (e) {
      // API hatası - cache'den döndür (varsa)
      final cached = await _getCachedData(cacheKey);
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }
  
  /// AFAD v2 realtime verilerini getir (cache ile)
  Future<List<EarthquakeModel>> fetchAfadV2Realtime({
    double? minMagnitude,
    int limit = 50,
    Duration? timeRange,
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'afad_v2_${minMagnitude}_${limit}_${timeRange?.inHours ?? 6}';
    
    if (!forceRefresh) {
      final cached = await _getCachedData(cacheKey);
      if (cached != null) {
        return cached;
      }
    }
    
    try {
      final earthquakes = await _dataSource.fetchAfadV2Realtime(
        minMagnitude: minMagnitude,
        limit: limit,
        timeRange: timeRange,
      );
      
      await _saveToCache(cacheKey, earthquakes);
      
      return earthquakes;
    } catch (e) {
      final cached = await _getCachedData(cacheKey);
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }
  
  /// Cache key oluştur
  String _getCacheKey({
    double? minMagnitude,
    String? country,
    List<String>? networks,
  }) {
    final networksStr = networks?.join(',') ?? 'all';
    return '$_cacheKeyPrefix${country ?? 'all'}_${minMagnitude ?? 0}_$networksStr';
  }
  
  /// Cache'den veri getir
  /// NOT: Cache basit - sadece son API çağrısını sakla
  Future<List<EarthquakeModel>?> _getCachedData(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = prefs.getString(key);
      if (cacheData == null) return null;
      
      final Map<String, dynamic> cache = jsonDecode(cacheData);
      final timestamp = DateTime.parse(cache['timestamp'] as String);
      
      // Cache süresi dolmuş mu?
      if (DateTime.now().difference(timestamp) > _cacheDuration) {
        await prefs.remove(key);
        return null;
      }
      
      // Cache'den veriyi parse et (basit JSON formatı)
      final List<dynamic> data = cache['data'] as List;
      return data
          .map((json) {
            final map = json as Map<String, dynamic>;
            // Basit model oluştur
            return EarthquakeModel(
              id: map['id']?.toString() ?? '',
              magnitude: (map['magnitude'] as num?)?.toDouble() ?? 0.0,
              location: map['location']?.toString() ?? '',
              dateTime: DateTime.parse(map['dateTime'] as String),
              latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
              longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
              depth: (map['depth'] as num?)?.toDouble() ?? 0.0,
              source: map['source']?.toString() ?? 'AFAD',
            );
          })
          .toList();
    } catch (e) {
      return null;
    }
  }
  
  /// Cache'e veri kaydet
  Future<void> _saveToCache(String key, List<EarthquakeModel> earthquakes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cache = {
        'timestamp': DateTime.now().toIso8601String(),
        'data': earthquakes.map((eq) => {
          'id': eq.id,
          'magnitude': eq.magnitude,
          'location': eq.location,
          'dateTime': eq.dateTime.toIso8601String(),
          'latitude': eq.latitude,
          'longitude': eq.longitude,
          'depth': eq.depth,
          'source': eq.source,
        }).toList(),
      };
      await prefs.setString(key, jsonEncode(cache));
    } catch (e) {
      // Cache kaydetme hatası - devam et
    }
  }
  
  /// Cache'i temizle
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith(_cacheKeyPrefix)) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      // Cache temizleme hatası
    }
  }
}

