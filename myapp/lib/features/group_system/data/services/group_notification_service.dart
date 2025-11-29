import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';

/// Group Notification Service - Grup deprem ve durum bildirimleri
/// PROJECT_PLAN.md: Premium Features - Grup Bildirim Sistemi
class GroupNotificationService {
  final GroupRepository _repository;
  final FirebaseFirestore _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications;
  bool _isInitialized = false;

  GroupNotificationService({
    required GroupRepository repository,
    required FirebaseFirestore firestore,
    required FirebaseMessaging messaging,
  })  : _repository = repository,
        _firestore = firestore,
        _localNotifications = FlutterLocalNotificationsPlugin() {
    _initializeLocalNotifications();
  }

  /// Local notifications'ı initialize et
  Future<void> _initializeLocalNotifications() async {
    if (_isInitialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _localNotifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Notification channel oluştur
      await _createNotificationChannel();
      _isInitialized = true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Local notifications initialize hatası: $e');
      }
    }
  }

  /// Notification tıklandığında
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;

    try {
      // Payload format: "group_notification_type:groupId:..."
      if (payload.startsWith('group_invite_request:')) {
        final parts = payload.split(':');
        if (parts.length >= 3) {
          final groupId = parts[1];
          final requestId = parts[2];
          // NotificationEngine üzerinden handle edilecek
          if (kDebugMode) {
            print('📍 Group invite notification tapped: $groupId - $requestId');
          }
        }
      } else if (payload.startsWith('group_earthquake:')) {
        final parts = payload.split(':');
        if (parts.length >= 4) {
          final groupId = parts[1];
          final memberId = parts[2];
          final earthquakeId = parts[3];
          // NotificationEngine üzerinden handle edilecek
          if (kDebugMode) {
            print(
                '📍 Group earthquake notification tapped: $groupId - $memberId - $earthquakeId');
          }
        }
      } else if (payload.startsWith('group_status_reminder:')) {
        final parts = payload.split(':');
        if (parts.length >= 4) {
          final groupId = parts[1];
          final memberId = parts[2];
          final earthquakeId = parts[3];
          // NotificationEngine üzerinden handle edilecek
          if (kDebugMode) {
            print(
                '📍 Group status reminder notification tapped: $groupId - $memberId - $earthquakeId');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Notification tap handler hatası: $e');
      }
    }
  }

  /// Notification channel oluştur
  Future<void> _createNotificationChannel() async {
    try {
      const androidChannel = AndroidNotificationChannel(
        'group_notifications',
        'Grup Bildirimleri',
        description: 'Grup deprem ve durum bildirimleri',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(androidChannel);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Notification channel oluşturma hatası: $e');
      }
    }
  }

  /// Grup üyesinin yakınında deprem olduğunda bildirim gönder
  /// Kullanıcı kriteri vs grup kriteri farklıysa özel bildirim
  Future<void> notifyGroupAboutEarthquake({
    required String groupId,
    required String memberId,
    required String memberName,
    required EarthquakeEntity earthquake,
    required double distanceKm,
    required String selectedLocationId, // Multi-location ID
    required double userMinMagnitude, // Kullanıcının kendi kriteri
    required double userMaxDistanceKm,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null || !group.isActive) return;

      final groupSettings = group.settings;
      final groupMinMagnitude = groupSettings.minMagnitude;
      final groupMaxDistanceKm = groupSettings.maxDistanceKm;

      // Grup kriterlerine göre kontrol
      final meetsGroupCriteria = earthquake.magnitude >= groupMinMagnitude &&
          distanceKm <= groupMaxDistanceKm;

      if (!meetsGroupCriteria) return; // Grup kriterlerini karşılamıyor

      // Kullanıcı kriteri vs grup kriteri farklı mı?
      final userCriteriaDifferent = userMinMagnitude != groupMinMagnitude ||
          userMaxDistanceKm != groupMaxDistanceKm;

      // Kullanıcı kendi kriterine göre bildirim almadıysa özel mesaj
      final userDidNotGetAlert = earthquake.magnitude < userMinMagnitude ||
          distanceKm > userMaxDistanceKm;

      // Grup üyelerine bildirim gönder
      for (final groupMember in group.members) {
        if (groupMember.id == memberId) continue; // Kendisine gönderme

        String title;
        String body;

        if (userCriteriaDifferent && userDidNotGetAlert) {
          // Özel durum: Kullanıcı kendi kriterine göre bildirim almadı
          title = 'Grup Üyesi Yakınında Deprem';
          body =
              '$memberName\'ın yakınında M${earthquake.magnitude.toStringAsFixed(1)} deprem oldu (${distanceKm.toStringAsFixed(1)} km). Durumunu bildirmesini bekliyoruz.';
        } else {
          // Normal bildirim
          title = 'Grup Üyesi Yakınında Deprem';
          body =
              '$memberName\'ın yakınında M${earthquake.magnitude.toStringAsFixed(1)} deprem oldu (${distanceKm.toStringAsFixed(1)} km).';
        }

        // FCM token'ı al ve bildirim gönder
        await _sendGroupNotification(
          memberId: groupMember.id,
          title: title,
          body: body,
          data: {
            'type': 'group_earthquake',
            'groupId': groupId,
            'memberId': memberId,
            'memberName': memberName,
            'earthquakeId': earthquake.id,
            'magnitude': earthquake.magnitude.toString(),
            'distanceKm': distanceKm.toString(),
            'location': earthquake.location,
          },
        );
      }

      // Grup içine de bildirim ekle (Firestore'da)
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('notifications')
          .add({
        'type': 'earthquake',
        'memberId': memberId,
        'memberName': memberName,
        'earthquakeId': earthquake.id,
        'magnitude': earthquake.magnitude,
        'distanceKm': distanceKm,
        'location': earthquake.location,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (kDebugMode) {
        print('✅ Grup bildirimi gönderildi: $groupId - $memberName');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup bildirimi hatası: $e');
      }
    }
  }

  /// Güvenlik durumu bildirimi (ben iyiyim/yardım lazım)
  Future<void> notifyGroupAboutSafetyStatus({
    required String groupId,
    required String memberId,
    required String memberName,
    required SafetyStatus status,
    String? earthquakeId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null || !group.isActive) return;

      final statusText = status == SafetyStatus.safe ? 'iyi' : 'yardım lazım';
      final emoji = status == SafetyStatus.safe ? '✅' : '🆘';

      // Grup üyelerine bildirim gönder
      for (final groupMember in group.members) {
        if (groupMember.id == memberId) continue; // Kendisine gönderme

        final title = '$emoji $memberName Durum Bildirdi';
        final body = '$memberName: Ben $statusText';

        await _sendGroupNotification(
          memberId: groupMember.id,
          title: title,
          body: body,
          data: {
            'type': 'group_safety_status',
            'groupId': groupId,
            'memberId': memberId,
            'memberName': memberName,
            'status': status.name,
            'earthquakeId': earthquakeId,
          },
        );
      }

      // Grup içine de bildirim ekle (Firestore'da)
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('notifications')
          .add({
        'type': 'safety_status',
        'memberId': memberId,
        'memberName': memberName,
        'status': status.name,
        'earthquakeId': earthquakeId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (kDebugMode) {
        print(
            '✅ Güvenlik durumu bildirimi gönderildi: $groupId - $memberName - $status');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Güvenlik durumu bildirimi hatası: $e');
      }
    }
  }

  /// FCM token ile bildirim gönder
  Future<void> _sendGroupNotification({
    required String memberId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // Firestore'dan kullanıcının FCM token'ını al
      final tokenDoc =
          await _firestore.collection('user_tokens').doc(memberId).get();

      if (!tokenDoc.exists) {
        // Token yok, bildirim gönderilemez
        return;
      }

      final token = tokenDoc.data()?['fcmToken'] as String?;
      if (token == null) return;

      // FCM ile bildirim gönder (Firebase Functions üzerinden)
      // Not: Bu kısım Firebase Functions'da yapılacak
      // Burada sadece Firestore'a kaydediyoruz, Functions otomatik gönderecek
      await _firestore.collection('notification_queue').add({
        'token': token,
        'title': title,
        'body': body,
        'data': data,
        'priority': 'high',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ FCM bildirim gönderme hatası: $e');
      }
    }
  }

  /// Grup bildirimlerini getir (grup sayfası için)
  Future<List<Map<String, dynamic>>> getGroupNotifications({
    required String groupId,
    int limit = 20,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
          'createdAt':
              (data['createdAt'] as Timestamp?)?.toDate().toIso8601String(),
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Admin için: Yeni üye daveti bildirimi
  Future<void> notifyAdminAboutInviteRequest({
    required String groupId,
    required String adminId,
    required String userName,
    required String requestId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null || group.adminId != adminId) return;

      // Local notification gönder
      await _showLocalNotification(
        id: 'group_invite_$requestId'.hashCode,
        title: 'Yeni Grup Daveti',
        body: '$userName grubunuza katılmak istiyor',
        payload: 'group_invite_request:$groupId:$requestId',
        data: {
          'type': 'group_invite_request',
          'groupId': groupId,
          'requestId': requestId,
          'userName': userName,
        },
      );

      if (kDebugMode) {
        print('✅ Admin bildirimi gönderildi: $groupId - $userName');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Admin bildirimi hatası: $e');
      }
    }
  }

  /// Grup üyesinin yakınında deprem olduğunda bildirim gönder (Local Notification)
  Future<void> notifyUserAboutGroupEarthquake({
    required String groupId,
    required String memberId,
    required String memberName,
    required EarthquakeEntity earthquake,
    required double distanceKm,
    required bool isGroupCriteriaOnly, // Sadece grup kriterlerine uygun mu?
  }) async {
    try {
      String title;
      String body;

      if (isGroupCriteriaOnly) {
        // Senaryo 2: Sadece grup kriterlerine uygun
        title = 'Grup Kriterlerine Uygun Deprem';
        body =
            '$memberName\'ın yakınında M${earthquake.magnitude.toStringAsFixed(1)} deprem oldu (${distanceKm.toStringAsFixed(1)} km). Durumunuzu gruplarınızla paylaşın.';
      } else {
        // Senaryo 1 & 4: Hem kullanıcı hem grup kriterlerine uygun
        title = 'Grup Üyesi Yakınında Deprem';
        body =
            '$memberName\'ın yakınında M${earthquake.magnitude.toStringAsFixed(1)} deprem oldu (${distanceKm.toStringAsFixed(1)} km).';
      }

      // Local notification gönder
      await _showLocalNotification(
        id: 'group_earthquake_${earthquake.id}_$memberId'.hashCode,
        title: title,
        body: body,
        payload: 'group_earthquake:$groupId:$memberId:${earthquake.id}',
        data: {
          'type': 'group_earthquake',
          'groupId': groupId,
          'memberId': memberId,
          'memberName': memberName,
          'earthquakeId': earthquake.id,
          'magnitude': earthquake.magnitude.toString(),
          'distanceKm': distanceKm.toString(),
          'location': earthquake.location,
        },
      );

      if (kDebugMode) {
        print('✅ Grup deprem bildirimi gönderildi: $groupId - $memberName');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup deprem bildirimi hatası: $e');
      }
    }
  }

  /// Durum hatırlatma bildirimi (10 dakikada bir)
  Future<void> notifyUserAboutStatusReminder({
    required String groupId,
    required String memberId,
    required String memberName,
    required String earthquakeId,
  }) async {
    try {
      // Local notification gönder
      await _showLocalNotification(
        id: 'group_status_reminder_${earthquakeId}_$memberId'.hashCode,
        title: 'Durumunuzu Belirtin',
        body:
            'Grup üyeleriniz durumunuzu öğrenmek istiyor. Lütfen durumunuzu güncelleyin.',
        payload: 'group_status_reminder:$groupId:$memberId:$earthquakeId',
        data: {
          'type': 'group_status_reminder',
          'groupId': groupId,
          'memberId': memberId,
          'memberName': memberName,
          'earthquakeId': earthquakeId,
        },
      );

      if (kDebugMode) {
        print(
            '✅ Durum hatırlatma bildirimi gönderildi: $groupId - $memberName');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Durum hatırlatma bildirimi hatası: $e');
      }
    }
  }

  /// Local notification göster
  Future<void> _showLocalNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    required Map<String, dynamic> data,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'group_notifications',
        'Grup Bildirimleri',
        channelDescription: 'Grup deprem ve durum bildirimleri',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        showWhen: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Local notification gösterim hatası: $e');
      }
    }
  }
}
