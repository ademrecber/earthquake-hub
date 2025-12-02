import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/sos_call_entity.dart';
import '../../domain/repositories/sos_repository.dart';
import '../../../../core/services/supabase_service.dart';

class SosRepositoryImpl implements SosRepository {
  final SupabaseClient _supabase = SupabaseService.instance.client;
  static const String _table = 'sos_calls';

  @override
  Future<List<SosCallEntity>> getActiveSosCalls({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    try {
      debugPrint('🔍 [SOS] Supabase\'den aktif çağrılar getiriliyor...');

      // PostGIS function kullanarak yakındaki aktif çağrıları bul
      final response = await _supabase.rpc(
        'get_nearby_active_sos_calls',
        params: {
          'user_latitude': latitude,
          'user_longitude': longitude,
          'radius_km': radiusKm,
        },
      );

      debugPrint(
          '📊 [SOS] Supabase\'den ${response.length} adet yakındaki çağrı bulundu');

      final sosCalls = response
          .map((data) {
            try {
              return _mapFromSupabase(data);
            } catch (e) {
              debugPrint('⚠️ [SOS] getActiveSosCalls parse hatası: $e');
              return null;
            }
          })
          .whereType<SosCallEntity>()
          .toList();

      debugPrint(
          '✅ [SOS] Toplam ${sosCalls.length} adet yakındaki çağrı döndürülüyor');
      return sosCalls;
    } catch (e) {
      debugPrint('⚠️ [SOS] getActiveSosCalls hatası: $e');
      return [];
    }
  }

  @override
  Future<SosCallEntity?> getUserActiveSosCall(String userId) async {
    try {
      final response = await _supabase
          .from(_table)
          .select()
          .eq('user_id', userId)
          .eq('status', 'active')
          .limit(1)
          .maybeSingle();

      if (response == null) return null;

      return _mapFromSupabase(response);
    } catch (e) {
      debugPrint('⚠️ [SOS] getUserActiveSosCall hatası: $e');
      return null;
    }
  }

  @override
  Future<List<SosCallEntity>> getUserSosCalls(String userId) async {
    try {
      // NOT: get_user_sos_history RPC fonksiyonu Supabase'de yok
      // Direkt query kullanıyoruz (RLS policy ile)
      // CRITICAL: Sadece premium kullanıcıların geçmişi görünsün
      // Free kullanıcıların SOS'ları iptal/tamamlandığında silinir (geçmişe kaydedilmez)
      // Tüm status'ları getir (active, cancelled, completed, helpComing)
      final response = await _supabase
          .from(_table)
          .select()
          .eq('user_id', userId)
          .eq('is_premium', true) // Sadece premium kullanıcıların geçmişi
          .order('created_at', ascending: false);

      if (response.isEmpty) {
        debugPrint(
            'ℹ️ [SOS] getUserSosCalls: Kullanıcının hiç SOS çağrısı yok');
        return [];
      }

      final sosCalls = (response as List)
          .map((data) {
            try {
              return _mapFromSupabase(data);
            } catch (e) {
              debugPrint('⚠️ [SOS] getUserSosCalls parse hatası: $e');
              return null;
            }
          })
          .whereType<SosCallEntity>()
          .toList();

      debugPrint(
          '✅ [SOS] getUserSosCalls: ${sosCalls.length} adet premium SOS çağrısı bulundu');
      return sosCalls;
    } catch (e) {
      debugPrint('❌ [SOS] getUserSosCalls hatası: $e');
      return [];
    }
  }

  @override
  Future<List<SosCallEntity>> getUserSosCallsByDate(
      String userId, String date) async {
    try {
      final startOfDay = '${date}T00:00:00.000Z';
      final endOfDay = '${date}T23:59:59.999Z';

      final response = await _supabase
          .from(_table)
          .select()
          .eq('user_id', userId)
          .gte('created_at', startOfDay)
          .lte('created_at', endOfDay)
          .order('created_at', ascending: false);

      return (response as List).map((data) => _mapFromSupabase(data)).toList();
    } catch (e) {
      debugPrint('⚠️ [SOS] getUserSosCallsByDate hatası: $e');
      return [];
    }
  }

  @override
  Future<String> createSosCall(SosCallEntity sosCall) async {
    try {
      // Supabase RPC 'start_new_sos_call' fonksiyonunu kullan
      // Bu fonksiyon atomik olarak:
      // 1. Kullanıcının eski aktif çağrılarını iptal eder
      // 2. Yeni çağrıyı oluşturur
      // 3. Yeni çağrıyı döndürür

      final response = await _supabase.rpc('start_new_sos_call', params: {
        'p_user_id': sosCall.userId,
        'p_user_name': sosCall.userName,
        'p_phone': sosCall.phone,
        'p_message': sosCall.message,
        'p_latitude': sosCall.location.latitude,
        'p_longitude': sosCall.location.longitude,
        'p_is_premium': sosCall.isPremium,
      });

      debugPrint(
          '✅ [SOS] Atomic Transaction ile SOS oluşturuldu: ${response['id']}');
      return response['id'] as String;
    } catch (e) {
      debugPrint('❌ [SOS] createSosCall hatası: $e');
      throw Exception('Failed to create SOS call: $e');
    }
  }

  @override
  Future<void> updateSosCall(SosCallEntity sosCall) async {
    try {
      final point =
          'POINT(${sosCall.location.longitude} ${sosCall.location.latitude})';

      await _supabase.from(_table).update({
        'user_name': sosCall.userName,
        'phone': sosCall.phone,
        'message': sosCall.message,
        'location': point,
        'latitude': sosCall.location.latitude,
        'longitude': sosCall.location.longitude,
        'status': sosCall.status.name,
        'updated_at': sosCall.updatedAt.toIso8601String(),
        'help_accepted_by': sosCall.helpAcceptedBy,
        'help_confirmed_by': sosCall.helpConfirmedBy,
      }).eq('id', sosCall.id);
    } catch (e) {
      debugPrint('❌ [SOS] updateSosCall hatası: $e');
      throw Exception('Failed to update SOS call: $e');
    }
  }

  @override
  Future<void> updateSosCallLocation(
      String callId, SosLocation location) async {
    // Retry mekanizması: SSL handshake hataları için
    const maxRetries = 3;
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        final point = 'POINT(${location.longitude} ${location.latitude})';

        await _supabase.from(_table).update({
          'location': point,
          'latitude': location.latitude,
          'longitude': location.longitude,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', callId);

        // Başarılı - çık
        if (retryCount > 0) {
          debugPrint(
              '✅ [SOS] Konum güncellemesi başarılı (deneme ${retryCount + 1})');
        }
        return;
      } catch (e) {
        retryCount++;

        // HandshakeException veya timeout hataları için retry
        final isRetryableError = e.toString().contains('HandshakeException') ||
            e.toString().contains('timeout') ||
            e.toString().contains('Connection terminated');

        if (isRetryableError && retryCount < maxRetries) {
          // Exponential backoff: 1s, 2s, 4s
          final delay = Duration(seconds: 1 << (retryCount - 1));
          debugPrint(
              '⚠️ [SOS] Konum güncelleme hatası (deneme $retryCount/$maxRetries): $e');
          debugPrint(
              '🔄 [SOS] ${delay.inSeconds} saniye sonra tekrar denenecek...');
          await Future.delayed(delay);
          continue;
        }

        // Son deneme başarısız veya retry edilemez hata
        debugPrint('❌ [SOS] updateSosCallLocation hatası (son deneme): $e');
        // Kritik değil - konum güncellemesi başarısız olsa bile SOS çağrısı devam eder
        // Sadece log bas, exception fırlatma (kullanıcı deneyimini bozma)
        return;
      }
    }
  }

  @override
  Future<void> acceptHelp(String callId, String userId) async {
    try {
      final response = await _supabase
          .from(_table)
          .select('help_accepted_by, status')
          .eq('id', callId)
          .single();

      final helpAcceptedBy =
          List<String>.from(response['help_accepted_by'] ?? []);

      if (!helpAcceptedBy.contains(userId)) {
        helpAcceptedBy.add(userId);
        await _supabase.from(_table).update({
          'help_accepted_by': helpAcceptedBy,
          'status': 'helpComing',
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', callId);
      }
    } catch (e) {
      debugPrint('❌ [SOS] acceptHelp hatası: $e');
      throw Exception('Failed to accept help: $e');
    }
  }

  @override
  Future<void> confirmHelp(String callId, String userId) async {
    try {
      final response = await _supabase
          .from(_table)
          .select('help_confirmed_by')
          .eq('id', callId)
          .single();

      final helpConfirmedBy =
          List<String>.from(response['help_confirmed_by'] ?? []);

      if (!helpConfirmedBy.contains(userId)) {
        helpConfirmedBy.add(userId);
        await _supabase.from(_table).update({
          'help_confirmed_by': helpConfirmedBy,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', callId);
      }
    } catch (e) {
      debugPrint('❌ [SOS] confirmHelp hatası: $e');
      throw Exception('Failed to confirm help: $e');
    }
  }

  @override
  Future<void> cancelSosCall(String callId) async {
    try {
      // 1. Yöntem: Direct Update
      try {
        await _supabase
            .from(_table)
            .update({
              'status': 'cancelled',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', callId)
            .select(); // RLS hatası varsa burada fırlatır

        debugPrint(
            '✅ [SOS] cancelSosCall: Başarıyla iptal edildi (Direct). ID: $callId');
        return;
      } catch (e) {
        debugPrint(
            '⚠️ [SOS] cancelSosCall: Direct update başarısız ($e), RPC deneniyor...');
      }

      // 2. Yöntem: RPC Fallback (RLS'i bypass etmek için)
      // Önce bu çağrının kime ait olduğunu bulmaya çalışalım
      String? userId = _supabase.auth.currentUser?.id;

      if (userId == null) {
        // Oturum açmamış kullanıcı ise, SOS çağrısından user_id'yi okumaya çalış
        try {
          final sosCall = await _supabase
              .from(_table)
              .select('user_id')
              .eq('id', callId)
              .maybeSingle();

          if (sosCall != null) {
            userId = sosCall['user_id'];
          }
        } catch (e) {
          debugPrint('⚠️ [SOS] Çağrı sahibi okunamadı: $e');
        }
      }

      if (userId != null) {
        // RPC fonksiyonu varsa kullan, yoksa direkt update yap
        try {
          await _supabase.rpc('cancel_sos_call', params: {
            'p_call_id': callId,
            'p_user_id': userId,
          });
          debugPrint(
              '✅ [SOS] cancelSosCall: Başarıyla iptal edildi (RPC). ID: $callId');
        } catch (rpcError) {
          // RPC fonksiyonu yoksa direkt update yap
          debugPrint(
              '⚠️ [SOS] cancelSosCall: RPC fonksiyonu yok veya hata ($rpcError), direkt update deneniyor...');
          await _supabase
              .from(_table)
              .update({
                'status': 'cancelled',
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', callId)
              .eq('user_id', userId); // RLS bypass için user_id kontrolü ekle

          debugPrint(
              '✅ [SOS] cancelSosCall: Başarıyla iptal edildi (Fallback). ID: $callId');
        }
      } else {
        throw Exception(
            'SOS çağrısı iptal edilemedi: Kullanıcı kimliği bulunamadı.');
      }
    } catch (e) {
      debugPrint('❌ [SOS] cancelSosCall hatası: $e');
      throw Exception('Failed to cancel SOS call: $e');
    }
  }

  @override
  Future<void> completeSosCall(String callId) async {
    try {
      // 1. Yöntem: Direct Update
      try {
        await _supabase
            .from(_table)
            .update({
              'status': 'completed',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', callId)
            .select(); // RLS hatası varsa burada fırlatır

        debugPrint(
            '✅ [SOS] completeSosCall: Başarıyla tamamlandı (Direct). ID: $callId');
        return;
      } catch (e) {
        debugPrint(
            '⚠️ [SOS] completeSosCall: Direct update başarısız ($e), RPC deneniyor...');
      }

      // 2. Yöntem: RPC Fallback (RLS'i bypass etmek için)
      String? userId = _supabase.auth.currentUser?.id;

      if (userId == null) {
        try {
          final sosCall = await _supabase
              .from(_table)
              .select('user_id')
              .eq('id', callId)
              .maybeSingle();

          if (sosCall != null) {
            userId = sosCall['user_id'];
          }
        } catch (e) {
          debugPrint('⚠️ [SOS] Çağrı sahibi okunamadı: $e');
        }
      }

      if (userId != null) {
        // RPC fonksiyonu yoksa direkt update yap (varsa kullan)
        await _supabase
            .from(_table)
            .update({
              'status': 'completed',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', callId)
            .eq('user_id', userId); // RLS bypass için user_id kontrolü ekle

        debugPrint(
            '✅ [SOS] completeSosCall: Başarıyla tamamlandı (Fallback). ID: $callId');
      } else {
        throw Exception(
            'SOS çağrısı tamamlanamadı: Kullanıcı kimliği bulunamadı.');
      }
    } catch (e) {
      debugPrint('❌ [SOS] completeSosCall hatası: $e');
      throw Exception('Failed to complete SOS call: $e');
    }
  }

  @override
  Future<void> deleteSosCall(String callId) async {
    try {
      await _supabase.from(_table).delete().eq('id', callId);
    } catch (e) {
      debugPrint('❌ [SOS] deleteSosCall hatası: $e');
      throw Exception('Failed to delete SOS call: $e');
    }
  }

  @override
  Stream<List<SosCallEntity>> watchActiveSosCalls({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) {
    // StreamController ile hata yakalama
    final controller = StreamController<List<SosCallEntity>>();
    StreamSubscription? subscription;

    try {
      // Supabase Realtime subscription
      // NOT: Supabase stream'de 'or' yok, bu yüzden status filtresini kaldırıp client-side filtreleme yapıyoruz
      final stream = _supabase.from(_table).stream(primaryKey: ['id']);

      subscription = stream.listen(
        (data) {
          try {
            final sosCalls = <SosCallEntity>[];

            for (final item in data) {
              try {
                // Client-side status filtresi (active veya helpComing)
                final status = item['status']?.toString();
                if (status != 'active' && status != 'helpComing') {
                  continue;
                }

                final callLocation = SosLocation(
                  latitude: (item['latitude'] as num?)?.toDouble() ?? 0.0,
                  longitude: (item['longitude'] as num?)?.toDouble() ?? 0.0,
                );

                final distance = Geolocator.distanceBetween(
                      latitude,
                      longitude,
                      callLocation.latitude,
                      callLocation.longitude,
                    ) /
                    1000;

                if (distance <= radiusKm) {
                  sosCalls.add(_mapFromSupabase(item));
                }
              } catch (e) {
                debugPrint('⚠️ [SOS] watchActiveSosCalls parse hatası: $e');
              }
            }

            if (!controller.isClosed) {
              controller.add(sosCalls);
            }
          } catch (e) {
            debugPrint('⚠️ [SOS] watchActiveSosCalls işleme hatası: $e');
            if (!controller.isClosed) {
              controller.add(<SosCallEntity>[]);
            }
          }
        },
        onError: (error) {
          debugPrint('⚠️ [SOS] watchActiveSosCalls hatası: $error');
          if (!controller.isClosed) {
            controller.add(<SosCallEntity>[]);
          }
        },
        cancelOnError: false,
      );

      // Controller kapanınca subscription'ı iptal et
      controller.onCancel = () {
        subscription?.cancel();
      };
    } catch (e) {
      debugPrint('⚠️ [SOS] watchActiveSosCalls stream oluşturma hatası: $e');
      if (!controller.isClosed) {
        controller.add(<SosCallEntity>[]);
        controller.close();
      }
    }

    return controller.stream;
  }

  /// Supabase'den gelen veriyi entity'ye çevir
  SosCallEntity _mapFromSupabase(Map<String, dynamic> data) {
    return SosCallEntity(
      id: data['id']?.toString() ?? '',
      userId: data['user_id']?.toString() ?? '',
      userName: data['user_name']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
      message: data['message']?.toString(),
      location: SosLocation(
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      ),
      status: SosStatus.values.firstWhere(
        (e) => e.name == data['status']?.toString(),
        orElse: () => SosStatus.active,
      ),
      createdAt: DateTime.parse(data['created_at'] as String),
      updatedAt: DateTime.parse(data['updated_at'] as String),
      helpAcceptedBy: List<String>.from(data['help_accepted_by'] ?? []),
      helpConfirmedBy: List<String>.from(data['help_confirmed_by'] ?? []),
      isPremium: data['is_premium'] as bool? ?? false,
      expiresAt: data['expires_at'] != null
          ? DateTime.parse(data['expires_at'] as String)
          : null,
    );
  }
}
