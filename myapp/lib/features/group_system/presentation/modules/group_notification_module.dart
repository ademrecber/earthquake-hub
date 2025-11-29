import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../notifications/core/notification_module.dart';
import '../../../notifications/core/notification_context.dart';
import '../../data/services/group_earthquake_notification_manager.dart';
import '../../data/services/group_notification_service.dart';
import '../../domain/repositories/group_repository.dart';
import '../../presentation/pages/modern_group_detail_page.dart';
import '../../presentation/bloc/group_bloc.dart';
import '../../group_system_injection.dart';
import '../../../../core/navigation/navigator_key.dart';

/// Group Notification Module - Grup bildirim modülü
/// Ana bildirim sistemi ile entegre
class GroupNotificationModule extends NotificationModule<Map<String, dynamic>> {
  GroupNotificationModule({
    required GroupRepository repository,
    required GroupNotificationService notificationService,
    required GroupEarthquakeNotificationManager earthquakeManager,
  });

  @override
  String get type => 'group_notification';

  @override
  Future<Map<String, dynamic>?> parseRemoteMessage(RemoteMessage message) async {
    try {
      final data = message.data;
      final notificationType = data['type'] as String?;

      if (notificationType == null) return null;

      // Grup bildirim tipleri
      if (notificationType == 'group_invite_request' ||
          notificationType == 'group_earthquake' ||
          notificationType == 'group_safety_status' ||
          notificationType == 'group_status_reminder') {
        return data;
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ GroupNotificationModule parseRemoteMessage hatası: $e');
      }
      return null;
    }
  }

  @override
  Future<void> handlePayload(
    Map<String, dynamic> payload,
    NotificationContext context,
  ) async {
    try {
      final notificationType = payload['type'] as String?;
      if (notificationType == null) return;

      switch (notificationType) {
        case 'group_invite_request':
          await _handleInviteRequest(payload, context);
          break;
        case 'group_earthquake':
          await _handleEarthquakeNotification(payload, context);
          break;
        case 'group_safety_status':
          await _handleSafetyStatusNotification(payload, context);
          break;
        case 'group_status_reminder':
          await _handleStatusReminder(payload, context);
          break;
        default:
          if (kDebugMode) {
            print('⚠️ Bilinmeyen grup bildirim tipi: $notificationType');
          }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ GroupNotificationModule handlePayload hatası: $e');
      }
    }
  }

  /// Yeni üye daveti bildirimi (Admin için)
  Future<void> _handleInviteRequest(
    Map<String, dynamic> payload,
    NotificationContext context,
  ) async {
    try {
      final groupId = payload['groupId'] as String?;
      if (groupId == null) return;

      // Bildirime tıklayınca davetler sayfası açılacak
      if (context.source == NotificationSource.notificationTap) {
        await _navigateToGroupInvites(groupId);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleInviteRequest hatası: $e');
      }
    }
  }

  /// Deprem bildirimi
  Future<void> _handleEarthquakeNotification(
    Map<String, dynamic> payload,
    NotificationContext context,
  ) async {
    try {
      final groupId = payload['groupId'] as String?;
      final memberId = payload['memberId'] as String?;
      final earthquakeId = payload['earthquakeId'] as String?;

      if (groupId == null || memberId == null || earthquakeId == null) return;

      // Bildirime tıklayınca durum güncelleme ekranı açılacak
      if (context.source == NotificationSource.notificationTap) {
        await _navigateToStatusUpdate(groupId, memberId, earthquakeId);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleEarthquakeNotification hatası: $e');
      }
    }
  }

  /// Güvenlik durumu bildirimi
  Future<void> _handleSafetyStatusNotification(
    Map<String, dynamic> payload,
    NotificationContext context,
  ) async {
    try {
      final groupId = payload['groupId'] as String?;
      if (groupId == null) return;

      // Bildirime tıklayınca grup detay sayfası açılacak
      if (context.source == NotificationSource.notificationTap) {
        await _navigateToGroupDetail(groupId);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleSafetyStatusNotification hatası: $e');
      }
    }
  }

  /// Durum hatırlatma bildirimi
  Future<void> _handleStatusReminder(
    Map<String, dynamic> payload,
    NotificationContext context,
  ) async {
    try {
      final groupId = payload['groupId'] as String?;
      final memberId = payload['memberId'] as String?;
      final earthquakeId = payload['earthquakeId'] as String?;

      if (groupId == null || memberId == null || earthquakeId == null) return;

      // Bildirime tıklayınca durum güncelleme ekranı açılacak
      if (context.source == NotificationSource.notificationTap) {
        await _navigateToStatusUpdate(groupId, memberId, earthquakeId);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleStatusReminder hatası: $e');
      }
    }
  }

  /// Grup davetler sayfasına git
  Future<void> _navigateToGroupInvites(String groupId) async {
    try {
      // Navigator key'den context al
      final navigatorKey = _getNavigatorKey();
      if (navigatorKey?.currentState == null) return;

      final context = navigatorKey!.currentState!.context;
      if (!context.mounted) return;

      // Grup detay sayfasına git ve "Davetler" tab'ını aç
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BlocProvider<GroupBloc>(
            create: (context) => groupSystemLocator<GroupBloc>()
              ..add(LoadGroupDetails(groupId)),
            child: ModernGroupDetailPage(groupId: groupId),
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ _navigateToGroupInvites hatası: $e');
      }
    }
  }

  /// Durum güncelleme ekranına git (grup detay sayfası)
  Future<void> _navigateToStatusUpdate(
    String groupId,
    String memberId,
    String earthquakeId,
  ) async {
    try {
      // Navigator key'den context al
      final navigatorKey = _getNavigatorKey();
      if (navigatorKey?.currentState == null) return;

      final context = navigatorKey!.currentState!.context;
      if (!context.mounted) return;

      // Grup detay sayfasına git (üyeler tab'ı açık olacak)
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BlocProvider<GroupBloc>(
            create: (context) => groupSystemLocator<GroupBloc>()
              ..add(LoadGroupDetails(groupId)),
            child: ModernGroupDetailPage(groupId: groupId),
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ _navigateToStatusUpdate hatası: $e');
      }
    }
  }

  /// Grup detay sayfasına git
  Future<void> _navigateToGroupDetail(String groupId) async {
    try {
      // Navigator key'den context al
      final navigatorKey = _getNavigatorKey();
      if (navigatorKey?.currentState == null) return;

      final context = navigatorKey!.currentState!.context;
      if (!context.mounted) return;

      // Grup detay sayfasına git
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BlocProvider<GroupBloc>(
            create: (context) => groupSystemLocator<GroupBloc>()
              ..add(LoadGroupDetails(groupId)),
            child: ModernGroupDetailPage(groupId: groupId),
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ _navigateToGroupDetail hatası: $e');
      }
    }
  }

  /// Navigator key'i al (main.dart'tan)
  GlobalKey<NavigatorState>? _getNavigatorKey() {
    try {
      return rootNavigatorKey;
    } catch (e) {
      return null;
    }
  }
}

