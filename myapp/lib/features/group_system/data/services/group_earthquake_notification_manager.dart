import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../earthquake_alert/domain/entities/alert_criteria.dart';
import '../../../earthquake_alert/data/services/alert_criteria_storage.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import 'group_earthquake_local_storage.dart';
import 'group_notification_service.dart';
import 'group_safety_status_service.dart';
import 'group_earthquake_filter_service.dart';

/// Group Earthquake Notification Manager - Grup deprem bildirim yöneticisi
/// Tüm deprem senaryolarını yönetir
class GroupEarthquakeNotificationManager {
  final GroupRepository _repository;
  final GroupNotificationService _notificationService;
  final GroupSafetyStatusService _safetyStatusService;
  Timer? _reminderTimer;

  GroupEarthquakeNotificationManager({
    required GroupRepository repository,
    required GroupNotificationService notificationService,
    required GroupSafetyStatusService safetyStatusService,
  })  : _repository = repository,
        _notificationService = notificationService,
        _safetyStatusService = safetyStatusService;

  /// Deprem bildirimlerini işle (tüm senaryolar)
  Future<void> processEarthquakeForGroups({
    required EarthquakeEntity earthquake,
  }) async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null || userId.isEmpty) return;

      // Kullanıcının kriterlerini al
      final userCriteria = await AlertCriteriaStorage.load();

      // Kullanıcının gruplarını al
      final groups = await _repository.getUserGroups(userId);
      if (groups.isEmpty) return;

      // Her grup için işle
      for (final group in groups) {
        if (!group.isActive || !group.settings.earthquakeAlertsEnabled) {
          continue;
        }

        await _processEarthquakeForGroup(
          group: group,
          earthquake: earthquake,
          userCriteria: userCriteria,
          userId: userId,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ GroupEarthquakeNotificationManager hatası: $e');
      }
    }
  }

  /// Grup için deprem işle
  Future<void> _processEarthquakeForGroup({
    required FamilyGroup group,
    required EarthquakeEntity earthquake,
    required AlertCriteria userCriteria,
    required String userId,
  }) async {
    try {
      // Bu deprem grup kriterlerine uyuyor mu kontrol et
      final meetsGroupCriteria = earthquake.magnitude >= group.settings.minMagnitude;
      
      // Üyelerin konumlarına göre mesafe kontrolü
      GroupMember? affectedMember;
      double? affectedDistance;

      for (final member in group.members) {
        if (!member.hasLocation) continue;
        
        final distance = GroupEarthquakeFilterService.calculateDistance(
          member.latitude!,
          member.longitude!,
          earthquake.latitude,
          earthquake.longitude,
        );

        if (distance <= group.settings.maxDistanceKm && meetsGroupCriteria) {
          affectedMember = member;
          affectedDistance = distance;
          break;
        }
      }

      if (affectedMember == null || affectedDistance == null) {
        return; // Grup kriterlerine uymuyor
      }

      final member = affectedMember;
      final distance = affectedDistance;
      final isCurrentUser = member.id == userId;

      // Kullanıcı kriterlerine uygun mu?
      final meetsUserCriteria = earthquake.magnitude >= userCriteria.minMagnitude &&
          distance <= userCriteria.maxDistanceKm;

      // Senaryo belirleme
      if (meetsUserCriteria && meetsGroupCriteria) {
        // Senaryo 1 & 4: Hem kullanıcı hem grup kriterlerine uygun
        await _handleScenario1And4(
          group: group,
          member: member,
          earthquake: earthquake,
          distance: distance,
          isCurrentUser: isCurrentUser,
        );
      } else if (!meetsUserCriteria && meetsGroupCriteria) {
        // Senaryo 2: Sadece grup kriterlerine uygun
        await _handleScenario2(
          group: group,
          member: member,
          earthquake: earthquake,
          distance: distance,
          isCurrentUser: isCurrentUser,
        );
      } else if (meetsUserCriteria && !meetsGroupCriteria) {
        // Senaryo 3: Sadece kullanıcı kriterlerine uygun
        await _handleScenario3(
          group: group,
          member: member,
          earthquake: earthquake,
          distance: distance,
          isCurrentUser: isCurrentUser,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _processEarthquakeForGroup hatası: $e');
      }
    }
  }

  /// Senaryo 1 & 4: Hem kullanıcı hem grup kriterlerine uygun
  /// Kullanıcıya zaten tam ekran deprem bildirimi gidiyor
  /// Kullanıcı "Ben iyiyim" veya "Yardım lazım" seçtiğinde anında gruptaki durumuna yansımalı
  Future<void> _handleScenario1And4({
    required FamilyGroup group,
    required GroupMember member,
    required EarthquakeEntity earthquake,
    required double distance,
    required bool isCurrentUser,
  }) async {
    try {
      // İşlenmiş mi kontrol et
      final isProcessed = await GroupEarthquakeLocalStorage.isEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );
      if (isProcessed) return;

      // İşaretle
      await GroupEarthquakeLocalStorage.markEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );

      if (isCurrentUser) {
        // Kullanıcı kendisi - durum güncellemesi tam ekran alert'ten gelecek
        // Burada sadece grup üyelerine bildirim gönder
        await _notificationService.notifyGroupAboutEarthquake(
          groupId: group.id,
          memberId: member.id,
          memberName: member.name,
          earthquake: earthquake,
          distanceKm: distance,
          selectedLocationId: member.groupLocationId ?? '',
          userMinMagnitude: 0.0, // Kullanıcı kriteri zaten uygun
          userMaxDistanceKm: 0.0,
        );
      } else {
        // Diğer üyeler - bildirim gönder
        await _notificationService.notifyGroupAboutEarthquake(
          groupId: group.id,
          memberId: member.id,
          memberName: member.name,
          earthquake: earthquake,
          distanceKm: distance,
          selectedLocationId: member.groupLocationId ?? '',
          userMinMagnitude: 0.0,
          userMaxDistanceKm: 0.0,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleScenario1And4 hatası: $e');
      }
    }
  }

  /// Senaryo 2: Sadece grup kriterlerine uygun
  /// Push bildirimi: "Yakınızda grup kriterlerine uygun şu mesafede şu şiddette deprem oldu, durumunuzu gruplarınızla paylaşın"
  Future<void> _handleScenario2({
    required FamilyGroup group,
    required GroupMember member,
    required EarthquakeEntity earthquake,
    required double distance,
    required bool isCurrentUser,
  }) async {
    try {
      // İşlenmiş mi kontrol et
      final isProcessed = await GroupEarthquakeLocalStorage.isEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );
      if (isProcessed) return;

      // İşaretle
      await GroupEarthquakeLocalStorage.markEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );

      // Durumu bilinmiyor olarak kaydet
      await GroupEarthquakeLocalStorage.saveMemberStatus(
        groupId: group.id,
        memberId: member.id,
        earthquakeId: earthquake.id,
        status: SafetyStatus.unknown,
      );

      if (isCurrentUser) {
        // Kullanıcı kendisi - özel bildirim gönder (sadece grup kriterlerine uygun)
        await _notificationService.notifyUserAboutGroupEarthquake(
          groupId: group.id,
          memberId: member.id,
          memberName: member.name,
          earthquake: earthquake,
          distanceKm: distance,
          isGroupCriteriaOnly: true, // Senaryo 2: Sadece grup kriterlerine uygun
        );
      } else {
        // Diğer üyeler - normal bildirim
        await _notificationService.notifyGroupAboutEarthquake(
          groupId: group.id,
          memberId: member.id,
          memberName: member.name,
          earthquake: earthquake,
          distanceKm: distance,
          selectedLocationId: member.groupLocationId ?? '',
          userMinMagnitude: 0.0,
          userMaxDistanceKm: 0.0,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleScenario2 hatası: $e');
      }
    }
  }

  /// Senaryo 3: Sadece kullanıcı kriterlerine uygun
  /// Kullanıcı bildirimde yardım istediğinde grup üyelerine bildirim gönder
  Future<void> _handleScenario3({
    required FamilyGroup group,
    required GroupMember member,
    required EarthquakeEntity earthquake,
    required double distance,
    required bool isCurrentUser,
  }) async {
    try {
      // İşlenmiş mi kontrol et
      final isProcessed = await GroupEarthquakeLocalStorage.isEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );
      if (isProcessed) return;

      // İşaretle
      await GroupEarthquakeLocalStorage.markEarthquakeProcessed(
        groupId: group.id,
        earthquakeId: earthquake.id,
        memberId: member.id,
      );

      // Kullanıcı kendi kriterlerine göre bildirim alacak (ana sistem)
      // Burada sadece durumu bilinmiyor olarak kaydet
      await GroupEarthquakeLocalStorage.saveMemberStatus(
        groupId: group.id,
        memberId: member.id,
        earthquakeId: earthquake.id,
        status: SafetyStatus.unknown,
      );

      // Kullanıcı yardım isterse grup üyelerine bildirim gönderilecek
      // (Bu durum tam ekran alert'ten gelecek)
    } catch (e) {
      if (kDebugMode) {
        print('❌ _handleScenario3 hatası: $e');
      }
    }
  }


  /// Durum güncellemesi (tam ekran alert'ten veya bildirimden)
  Future<void> updateMemberStatus({
    required String groupId,
    required String memberId,
    required String earthquakeId,
    required SafetyStatus status,
  }) async {
    try {
      // Yerel storage'a kaydet
      await GroupEarthquakeLocalStorage.saveMemberStatus(
        groupId: groupId,
        memberId: memberId,
        earthquakeId: earthquakeId,
        status: status,
      );

      // Grup üyelerine bildirim gönder
      try {
        final group = await _repository.getGroupById(groupId);
        if (group != null) {
          // Üye grupta var mı kontrol et
          final memberExists = group.members.any((m) => m.id == memberId);
          if (!memberExists) {
            if (kDebugMode) {
              print('⚠️ Üye grupta bulunamadı, durum güncellemesi atlanıyor: $groupId');
            }
            return;
          }

          final member = group.members.firstWhere(
            (m) => m.id == memberId,
          );

          await _safetyStatusService.reportSafetyStatus(
            groupId: groupId,
            memberId: memberId,
            memberName: member.name,
            status: status,
            notifyGroup: true,
          );
        }
      } catch (e) {
        // Grup bulunamadı veya yetki hatası - normal, silinmiş olabilir
        if (kDebugMode) {
          print('⚠️ Grup durumu güncellenemedi (grup silinmiş olabilir): $e');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ updateMemberStatus genel hatası: $e');
      }
    }
  }

  /// Hatırlatma timer'ını başlat (10 dakikada bir)
  void startReminderTimer() {
    _reminderTimer?.cancel();
    _reminderTimer = Timer.periodic(const Duration(minutes: 10), (timer) async {
      await _checkAndSendReminders();
    });
  }

  /// Hatırlatma timer'ını durdur
  void stopReminderTimer() {
    _reminderTimer?.cancel();
    _reminderTimer = null;
  }

  /// Durumu bilinmeyen üyelere hatırlatma gönder
  Future<void> _checkAndSendReminders() async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null || userId.isEmpty) return;

      final groups = await _repository.getUserGroups(userId);
      if (groups.isEmpty) return;

      for (final group in groups) {
        if (!group.isActive) continue;

        // Son 5 saat içindeki depremler için kontrol et
        // (Bu kısım daha sonra optimize edilebilir)
        // Şimdilik sadece bilinmeyen durumları kontrol et
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ _checkAndSendReminders hatası: $e');
      }
    }
  }
}
