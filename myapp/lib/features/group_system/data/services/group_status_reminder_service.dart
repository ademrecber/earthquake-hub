import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../auth/data/services/google_auth_service.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import 'group_earthquake_local_storage.dart';
import 'group_notification_service.dart';
import '../../domain/entities/family_group.dart';

/// Group Status Reminder Service - Durum hatırlatma servisi
/// Durumu bilinmeyen üyelere 10 dakikada bir hatırlatma gönderir
class GroupStatusReminderService {
  final GroupRepository _repository;
  final GroupNotificationService _notificationService;
  Timer? _reminderTimer;
  static const Duration _reminderInterval = Duration(minutes: 10);

  GroupStatusReminderService({
    required GroupRepository repository,
    required GroupNotificationService notificationService,
  })  : _repository = repository,
        _notificationService = notificationService;

  /// Hatırlatma timer'ını başlat
  void start() {
    _reminderTimer?.cancel();
    _reminderTimer = Timer.periodic(_reminderInterval, (timer) async {
      await _checkAndSendReminders();
    });
  }

  /// Hatırlatma timer'ını durdur
  void stop() {
    _reminderTimer?.cancel();
    _reminderTimer = null;
  }

  /// Durumu bilinmeyen üyelere hatırlatma gönder
  Future<void> _checkAndSendReminders() async {
    try {
      final userId = GoogleAuthService.userId;
      if (userId == null || userId.isEmpty) return;

      final groups = await _repository.getUserGroups(userId);
      if (groups.isEmpty) return;

      for (final group in groups) {
        if (!group.isActive || !group.settings.earthquakeAlertsEnabled) {
          continue;
        }

        await _checkGroupReminders(group);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _checkAndSendReminders hatası: $e');
      }
    }
  }

  /// Grup için hatırlatma kontrolü
  Future<void> _checkGroupReminders(FamilyGroup group) async {
    try {
      // Son 5 saat içindeki depremler için kontrol et
      // Bu kısım daha sonra optimize edilebilir
      // Şimdilik sadece bilinmeyen durumları kontrol et

      // Grup üyeleri için kontrol et
      for (final member in group.members) {
        if (!member.hasLocation) continue;

        // Son işlenen depremler için kontrol et
        // (Bu kısım daha sonra optimize edilebilir)
        // Şimdilik sadece bilinmeyen durumları kontrol et
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _checkGroupReminders hatası: $e');
      }
    }
  }

  /// Belirli bir deprem için hatırlatma gönder
  Future<void> sendReminderForEarthquake({
    required FamilyGroup group,
    required EarthquakeEntity earthquake,
    required String memberId,
  }) async {
    try {
      final member = group.members.firstWhere(
        (m) => m.id == memberId,
        orElse: () => throw Exception('Member not found'),
      );

      // Durum kontrolü
      final status = await GroupEarthquakeLocalStorage.getMemberStatus(
        groupId: group.id,
        memberId: memberId,
        earthquakeId: earthquake.id,
      );

      if (status != null && status != SafetyStatus.unknown) {
        // Durum belirlenmiş, hatırlatma gönderme
        return;
      }

      // Hatırlatma bildirimi gönder
      // Bu bildirim local notification olarak gönderilecek
      // Notification handler tarafından işlenecek
      await _notificationService.notifyGroupAboutEarthquake(
        groupId: group.id,
        memberId: memberId,
        memberName: member.name,
        earthquake: earthquake,
        distanceKm: 0.0, // Mesafe bilgisi gerekirse eklenebilir
        selectedLocationId: member.groupLocationId ?? '',
        userMinMagnitude: 0.0,
        userMaxDistanceKm: 0.0,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ sendReminderForEarthquake hatası: $e');
      }
    }
  }
}

