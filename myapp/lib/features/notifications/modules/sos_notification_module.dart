import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../core/notification_module.dart';
import '../core/notification_context.dart';
import '../../sos/domain/entities/sos_call_entity.dart';

/// SOS bildirimi modülü
class SosNotificationModule extends NotificationModule<SosCallEntity> {
  static const String moduleType = 'sos_alert';

  @override
  String get type => moduleType;

  @override
  Future<SosCallEntity?> parseRemoteMessage(RemoteMessage message) async {
    final incomingType = message.data['type'];
    if (incomingType != moduleType) {
      return null;
    }

    try {
      final callId = message.data['callId'];
      final userName = message.data['userName'] ?? 'Birisi';
      final latitude = double.tryParse(message.data['latitude'] ?? '0') ?? 0.0;
      final longitude = double.tryParse(message.data['longitude'] ?? '0') ?? 0.0;

      // Basit bir entity oluştur (tam detaylar için Firestore'dan çekilebilir)
      return SosCallEntity(
        id: callId,
        userId: '',
        userName: userName,
        phone: '',
        message: null,
        location: SosLocation(
          latitude: latitude,
          longitude: longitude,
        ),
        status: SosStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        helpAcceptedBy: [],
        helpConfirmedBy: [],
        isPremium: false,
      );
    } catch (e) {
      if (kDebugMode) {
        print('SosNotificationModule parse error: $e');
      }
      return null;
    }
  }

  @override
  Future<void> handlePayload(
    SosCallEntity sosCall,
    NotificationContext context,
  ) async {
    if (kDebugMode) {
      print('🚨 SOS BİLDİRİMİ: ${sosCall.userName} yardım istiyor');
    }

    // Bildirime tıklayınca SOS harita sayfasına git
    if (context.source == NotificationSource.notificationTap) {
      // Navigator key'i main.dart'tan al
      // Bu durumda metadata'dan navigator alınabilir veya global navigator key kullanılabilir
      // Şimdilik sadece log - navigator entegrasyonu main.dart'ta yapılacak
      if (kDebugMode) {
        print('SOS bildirimi tıklandı - SOS sayfasına yönlendirilecek');
      }
    }
  }
}

