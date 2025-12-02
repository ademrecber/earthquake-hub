// Supabase Service - Firebase yerine Supabase kullanımı
// Maliyet azaltma için Firebase'den Supabase'e geçiş

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class SupabaseService {
  SupabaseService._();
  
  static final SupabaseService instance = SupabaseService._();
  
  SupabaseClient? _client;
  bool _isInitialized = false;
  
  /// Supabase client'ı döndürür
  SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase not initialized. Call initialize() first.');
    }
    return _client!;
  }
  
  bool get isInitialized => _isInitialized;
  
  /// Supabase'i başlat
  /// NOT: Supabase URL ve anon key'i environment variable'lardan alınmalı
  Future<void> initialize({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    if (_isInitialized) {
      if (kDebugMode) {
        print('⚠️ Supabase already initialized');
      }
      return;
    }
    
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
        debug: kDebugMode,
      );
      
      _client = Supabase.instance.client;
      _isInitialized = true;
      
      if (kDebugMode) {
        print('✅ Supabase initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Supabase initialization failed: $e');
      }
      rethrow;
    }
  }
  
  /// Kullanıcı alert subscription'ını Supabase'e kaydet
  /// DISABLED: AWS Socket.IO kullanıyoruz - bu fonksiyon artık gereksiz
  /// Kullanıcı kriterleri sadece local'de saklanıyor (AlertCriteriaStorage)
  @Deprecated('AWS Socket.IO kullanılıyor - backend sync gereksiz')
  Future<void> syncAlertSubscription({
    required String fcmToken,
    required double latitude,
    required double longitude,
    required double minMagnitude,
    required double maxDistanceKm,
    required bool isActive,
    required String dataSource,
    List<Map<String, dynamic>>? locations,
    Map<String, dynamic>? criteria,
  }) async {
    if (!_isInitialized) {
      throw Exception('Supabase not initialized');
    }
    
    try {
      // PostGIS point oluştur (lng, lat formatında)
      final point = 'POINT($longitude $latitude)';
      
      // Upsert (varsa güncelle, yoksa ekle)
      await _client!.from('users').upsert({
        'fcm_token': fcmToken,
        'location': point,
        'min_magnitude': minMagnitude,
        'max_distance_km': maxDistanceKm,
        'is_active': isActive,
        'data_source': dataSource,
        'locations': locations ?? [],
        'criteria': criteria ?? {},
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'fcm_token');
      
      if (kDebugMode) {
        print('✅ Alert subscription synced to Supabase');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to sync alert subscription: $e');
      }
      rethrow;
    }
  }
  
  /// Kullanıcı alert subscription'ını sil
  Future<void> deleteAlertSubscription(String fcmToken) async {
    if (!_isInitialized) {
      throw Exception('Supabase not initialized');
    }
    
    try {
      await _client!.from('users')
          .delete()
          .eq('fcm_token', fcmToken);
      
      if (kDebugMode) {
        print('✅ Alert subscription deleted from Supabase');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to delete alert subscription: $e');
      }
      rethrow;
    }
  }
  
  /// Deprem geçmişini Supabase'den oku (opsiyonel)
  Future<List<Map<String, dynamic>>> getEarthquakeHistory({
    int limit = 50,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (!_isInitialized) {
      throw Exception('Supabase not initialized');
    }
    
    try {
      var query = _client!.from('earthquakes')
          .select();
      
      if (startDate != null) {
        query = query.gte('occurred_at', startDate.toIso8601String());
      }
      
      if (endDate != null) {
        query = query.lte('occurred_at', endDate.toIso8601String());
      }
      
      final response = await query
          .order('occurred_at', ascending: false)
          .limit(limit);
      
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to get earthquake history: $e');
      }
      return [];
    }
  }
}

