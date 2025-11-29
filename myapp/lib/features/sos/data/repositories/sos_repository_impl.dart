import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/sos_call_entity.dart';
import '../../domain/repositories/sos_repository.dart';

class SosRepositoryImpl implements SosRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'sos_calls';

  @override
  Future<List<SosCallEntity>> getActiveSosCalls({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    try {
      debugPrint('🔍 [SOS] Firestore\'dan aktif çağrılar getiriliyor...');
      
      // OPTIMIZE: Index gerektirmemek için location range query'leri kaldırıldı
      // Sadece status filtresi kullanılıp client-side filtering yapılıyor
      final snapshot = await _firestore
          .collection(_collection)
          .where('status', isEqualTo: 'active')
          .get();

      debugPrint('📊 [SOS] Firestore\'dan ${snapshot.docs.length} adet aktif çağrı bulundu');

      final sosCalls = <SosCallEntity>[];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          final callLocation = SosLocation.fromJson(
            Map<String, dynamic>.from(data['location'] as Map),
          );

          // Client-side mesafe kontrolü (index gerektirmez)
          final distance = Geolocator.distanceBetween(
                latitude,
                longitude,
                callLocation.latitude,
                callLocation.longitude,
              ) /
              1000; // km

          if (distance <= radiusKm) {
            final entity = _mapToEntity(doc.id, Map<String, dynamic>.from(data));
            sosCalls.add(entity);
            debugPrint('✅ [SOS] Yakındaki çağrı eklendi: ${entity.userName} (${distance.toStringAsFixed(2)}km)');
          } else {
            debugPrint('🚫 [SOS] Çağrı çok uzak: ${distance.toStringAsFixed(2)}km > ${radiusKm}km');
          }
        } catch (e) {
          // Tek bir doküman hatası, devam et
          debugPrint('⚠️ [SOS] getActiveSosCalls doküman parse hatası: $e');
        }
      }

      debugPrint('✅ [SOS] Toplam ${sosCalls.length} adet yakındaki çağrı döndürülüyor');
      return sosCalls;
    } catch (e) {
      debugPrint('⚠️ [SOS] getActiveSosCalls hatası: $e');
      return [];
    }
  }

  @override
  Future<SosCallEntity?> getUserActiveSosCall(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return _mapToEntity(
        snapshot.docs.first.id,
        Map<String, dynamic>.from(snapshot.docs.first.data()),
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<SosCallEntity>> getUserSosCalls(String userId) async {
    try {
      // OPTIMIZE: Index gerektirmemek için orderBy kaldırıldı, client-side sorting yapılacak
      final snapshot = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .get();

      final calls = snapshot.docs
          .map((doc) =>
              _mapToEntity(doc.id, Map<String, dynamic>.from(doc.data())))
          .toList();
      
      // Client-side sorting (index gerektirmez)
      calls.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return calls;
    } catch (e) {
      debugPrint('⚠️ [SOS] getUserSosCalls hatası: $e');
      return [];
    }
  }

  @override
  Future<List<SosCallEntity>> getUserSosCallsByDate(
      String userId, String date) async {
    try {
      // OPTIMIZE: Index gerektirmemek için sadece userId filtresi kullan
      // Tarih filtresini client-side yap
      final startOfDay = '${date}T00:00:00.000Z';
      final endOfDay = '${date}T23:59:59.999Z';

      final snapshot = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .get();

      // Client-side tarih filtresi (index gerektirmez)
      final startDateTime = DateTime.parse(startOfDay);
      final endDateTime = DateTime.parse(endOfDay);

      return snapshot.docs
          .map((doc) =>
              _mapToEntity(doc.id, Map<String, dynamic>.from(doc.data())))
          .where((call) {
        final createdAt = call.createdAt;
        return createdAt
                .isAfter(startDateTime.subtract(const Duration(seconds: 1))) &&
            createdAt.isBefore(endDateTime.add(const Duration(seconds: 1)));
      }).toList();
    } catch (e) {
      debugPrint('⚠️ [SOS] getUserSosCallsByDate hatası: $e');
      return [];
    }
  }

  @override
  Future<String> createSosCall(SosCallEntity sosCall) async {
    try {
      final docRef = await _firestore.collection(_collection).add({
        'userId': sosCall.userId,
        'userName': sosCall.userName,
        'phone': sosCall.phone,
        'message': sosCall.message,
        'location': sosCall.location.toJson(),
        'status': sosCall.status.name,
        'createdAt': sosCall.createdAt.toIso8601String(),
        'updatedAt': sosCall.updatedAt.toIso8601String(),
        'helpAcceptedBy': sosCall.helpAcceptedBy,
        'helpConfirmedBy': sosCall.helpConfirmedBy,
        'isPremium': sosCall.isPremium,
        'expiresAt': sosCall.expiresAt?.toIso8601String(),
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create SOS call: $e');
    }
  }

  @override
  Future<void> updateSosCall(SosCallEntity sosCall) async {
    try {
      await _firestore.collection(_collection).doc(sosCall.id).update({
        'userName': sosCall.userName,
        'phone': sosCall.phone,
        'message': sosCall.message,
        'location': sosCall.location.toJson(),
        'status': sosCall.status.name,
        'updatedAt': sosCall.updatedAt.toIso8601String(),
        'helpAcceptedBy': sosCall.helpAcceptedBy,
        'helpConfirmedBy': sosCall.helpConfirmedBy,
      });
    } catch (e) {
      throw Exception('Failed to update SOS call: $e');
    }
  }

  @override
  Future<void> updateSosCallLocation(
      String callId, SosLocation location) async {
    try {
      await _firestore.collection(_collection).doc(callId).update({
        'location': location.toJson(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update SOS call location: $e');
    }
  }

  @override
  Future<void> acceptHelp(String callId, String userId) async {
    try {
      final docRef = _firestore.collection(_collection).doc(callId);
      final doc = await docRef.get();

      if (!doc.exists) return;

      final data = doc.data()!;
      final helpAcceptedBy = List<String>.from(data['helpAcceptedBy'] ?? []);

      if (!helpAcceptedBy.contains(userId)) {
        helpAcceptedBy.add(userId);
        await docRef.update({
          'helpAcceptedBy': helpAcceptedBy,
          'status': 'helpComing',
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      throw Exception('Failed to accept help: $e');
    }
  }

  @override
  Future<void> confirmHelp(String callId, String userId) async {
    try {
      final docRef = _firestore.collection(_collection).doc(callId);
      final doc = await docRef.get();

      if (!doc.exists) return;

      final data = doc.data()!;
      final helpConfirmedBy = List<String>.from(data['helpConfirmedBy'] ?? []);

      if (!helpConfirmedBy.contains(userId)) {
        helpConfirmedBy.add(userId);
        await docRef.update({
          'helpConfirmedBy': helpConfirmedBy,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      throw Exception('Failed to confirm help: $e');
    }
  }

  @override
  Future<void> cancelSosCall(String callId) async {
    try {
      await _firestore.collection(_collection).doc(callId).update({
        'status': 'cancelled',
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to cancel SOS call: $e');
    }
  }

  @override
  Future<void> completeSosCall(String callId) async {
    try {
      await _firestore.collection(_collection).doc(callId).update({
        'status': 'completed',
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to complete SOS call: $e');
    }
  }

  @override
  Future<void> deleteSosCall(String callId) async {
    try {
      await _firestore.collection(_collection).doc(callId).delete();
    } catch (e) {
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

    try {
      // OPTIMIZE: Index gerektirmemek için location range query'leri kaldırıldı
      // Sadece status filtresi kullanılıp client-side filtering yapılıyor
      final stream = _firestore
          .collection(_collection)
          .where('status', isEqualTo: 'active')
          .snapshots();

      stream.listen(
        (snapshot) {
          try {
            final sosCalls = <SosCallEntity>[];

            for (final doc in snapshot.docs) {
              try {
                final data = doc.data();
                final callLocation = SosLocation.fromJson(
                  Map<String, dynamic>.from(data['location'] as Map),
                );

                final distance = Geolocator.distanceBetween(
                      latitude,
                      longitude,
                      callLocation.latitude,
                      callLocation.longitude,
                    ) /
                    1000;

                if (distance <= radiusKm) {
                  sosCalls.add(
                      _mapToEntity(doc.id, Map<String, dynamic>.from(data)));
                }
              } catch (e) {
                // Tek bir doküman hatası, devam et
                debugPrint('⚠️ [SOS] Doküman parse hatası: $e');
              }
            }

            controller.add(sosCalls);
          } catch (e) {
            debugPrint(
                '⚠️ [SOS] watchActiveSosCalls snapshot işleme hatası: $e');
            controller.add(<SosCallEntity>[]);
          }
        },
        onError: (error) {
          // PERMISSION_DENIED veya diğer hatalar
          debugPrint('⚠️ [SOS] watchActiveSosCalls hatası: $error');
          // Hata durumunda boş liste gönder, stream'i kapatma
          controller.add(<SosCallEntity>[]);
        },
        cancelOnError: false, // Hata olsa bile stream devam etsin
      );
    } catch (e) {
      // Stream oluşturma hatası
      debugPrint('⚠️ [SOS] watchActiveSosCalls stream oluşturma hatası: $e');
      controller.add(<SosCallEntity>[]);
      controller.close();
    }

    return controller.stream;
  }

  /// Firestore document'ını entity'ye çevir
  SosCallEntity _mapToEntity(String id, Map<String, dynamic> data) {
    return SosCallEntity(
      id: id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      phone: data['phone'] ?? '',
      message: data['message'],
      location: SosLocation.fromJson(
        Map<String, dynamic>.from(data['location'] as Map),
      ),
      status: SosStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => SosStatus.active,
      ),
      createdAt: DateTime.parse(data['createdAt']),
      updatedAt: DateTime.parse(data['updatedAt']),
      helpAcceptedBy: List<String>.from(data['helpAcceptedBy'] ?? []),
      helpConfirmedBy: List<String>.from(data['helpConfirmedBy'] ?? []),
      isPremium: data['isPremium'] ?? false,
      expiresAt:
          data['expiresAt'] != null ? DateTime.parse(data['expiresAt']) : null,
    );
  }
}
