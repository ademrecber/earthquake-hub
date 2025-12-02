import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/entities/safety_status_record.dart';
import '../../domain/repositories/group_repository.dart';
import '../services/group_notification_service.dart';

/// Group Safety Status Service - Güvenlik durumu yönetimi
/// PROJECT_PLAN.md: Premium Features - Güvenlik Durumu Sistemi
class GroupSafetyStatusService {
  final GroupRepository _repository;
  final GroupNotificationService _notificationService;

  GroupSafetyStatusService({
    required GroupRepository repository,
    required GroupNotificationService notificationService,
  })  : _repository = repository,
        _notificationService = notificationService;

  /// Güvenlik durumu bildir (ben iyiyim / yardım lazım)
  /// Tam ekran bildirimden veya manuel olarak çağrılabilir
  Future<bool> reportSafetyStatus({
    required String groupId,
    required String memberId,
    required String memberName,
    required SafetyStatus status,
    String? earthquakeId,
    bool notifyGroup = true, // Grup üyelerine bildirim gönder
  }) async {
    try {
      // Mevcut konumu al (opsiyonel)
      double? latitude;
      double? longitude;
      String? address;

      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        latitude = position.latitude;
        longitude = position.longitude;

        // Adres bilgisini al (geocoding)
        // TODO: Geocoding servisi entegrasyonu
      } catch (e) {
        // Konum alınamadı, devam et
        if (kDebugMode) {
          print('⚠️ Konum alınamadı: $e');
        }
      }

      // Güvenlik durumunu kaydet
      try {
        await _repository.reportSafetyStatus(
          groupId: groupId,
          memberId: memberId,
          memberName: memberName,
          status: status,
          earthquakeId: earthquakeId,
          latitude: latitude,
          longitude: longitude,
          address: address,
        );
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Safety status record hatası (Foreign Key olabilir): $e');
        }
        // Foreign key hatası olsa bile grup üyesinin durumunu güncellemeye devam et
      }

      // Grup üyelerine bildirim gönder
      if (notifyGroup) {
        await _notificationService.notifyGroupAboutSafetyStatus(
          groupId: groupId,
          memberId: memberId,
          memberName: memberName,
          status: status,
          earthquakeId: earthquakeId,
        );
      }

      // Grubun üye durumunu güncelle
      final group = await _repository.getGroupById(groupId);
      if (group != null) {
        final updatedMembers = group.members.map((m) {
          if (m.id == memberId) {
            return GroupMember(
              id: m.id,
              name: m.name,
              email: m.email,
              latitude: latitude ?? m.latitude,
              longitude: longitude ?? m.longitude,
              address: address ?? m.address,
              lastSeen: DateTime.now(),
              isActive: m.isActive,
              role: m.role,
              safetyStatus: status,
              groupLocationId: m.groupLocationId,
            );
          }
          return m;
        }).toList();

        final updatedGroup = FamilyGroup(
          id: group.id,
          name: group.name,
          description: group.description,
          adminId: group.adminId,
          members: updatedMembers,
          createdAt: group.createdAt,
          isActive: group.isActive,
          settings: group.settings,
        );

        await _repository.updateGroup(updatedGroup);
      }

      if (kDebugMode) {
        print('✅ Güvenlik durumu kaydedildi: $groupId - $memberName - $status');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Güvenlik durumu kaydetme hatası: $e');
      }
      return false;
    }
  }

  /// Güvenlik durumu geçmişini getir (son 10 gün)
  Future<List<SafetyStatusRecord>> getSafetyStatusHistory({
    required String groupId,
    int days = 10,
  }) async {
    try {
      return await _repository.getSafetyStatusHistory(
        groupId: groupId,
        days: days,
      );
    } catch (e) {
      return [];
    }
  }

  /// Üye güvenlik durumu geçmişini getir
  Future<List<SafetyStatusRecord>> getMemberSafetyHistory({
    required String groupId,
    required String memberId,
    int days = 10,
  }) async {
    try {
      return await _repository.getMemberSafetyHistory(
        groupId: groupId,
        memberId: memberId,
        days: days,
      );
    } catch (e) {
      return [];
    }
  }

  /// Grup üyelerinin güncel güvenlik durumlarını getir
  Future<Map<String, SafetyStatus>> getGroupMembersSafetyStatus({
    required String groupId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null) return {};

      final statusMap = <String, SafetyStatus>{};
      for (final member in group.members) {
        statusMap[member.id] = member.safetyStatus;
      }

      return statusMap;
    } catch (e) {
      return {};
    }
  }

  /// 10 günden eski kayıtları temizle (otomatik)
  Future<bool> cleanupExpiredRecords() async {
    try {
      return await _repository.cleanupExpiredSafetyRecords();
    } catch (e) {
      return false;
    }
  }

  /// Deprem sonrası grup üyelerinin durumunu kontrol et
  /// Eğer bir üye durum bildirmediyse "unknown" olarak işaretle
  Future<void> checkGroupMembersAfterEarthquake({
    required String groupId,
    required String earthquakeId,
    Duration timeout = const Duration(minutes: 30), // 30 dakika bekle
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null) return;

      // Deprem zamanından sonraki kayıtları kontrol et
      final records = await getSafetyStatusHistory(groupId: groupId, days: 1);
      final earthquakeRecords =
          records.where((r) => r.earthquakeId == earthquakeId).toList();

      final membersWhoReported =
          earthquakeRecords.map((r) => r.memberId).toSet();

      // Durum bildirmeyen üyeleri "unknown" olarak işaretle
      for (final member in group.members) {
        if (!membersWhoReported.contains(member.id) &&
            member.safetyStatus != SafetyStatus.offline) {
          // Üye durum bildirmedi, "unknown" yap
          final updatedMembers = group.members.map((m) {
            if (m.id == member.id) {
              return GroupMember(
                id: m.id,
                name: m.name,
                email: m.email,
                latitude: m.latitude,
                longitude: m.longitude,
                address: m.address,
                lastSeen: m.lastSeen,
                isActive: m.isActive,
                role: m.role,
                safetyStatus: SafetyStatus.unknown,
                groupLocationId: m.groupLocationId,
              );
            }
            return m;
          }).toList();

          final updatedGroup = FamilyGroup(
            id: group.id,
            name: group.name,
            description: group.description,
            adminId: group.adminId,
            members: updatedMembers,
            createdAt: group.createdAt,
            isActive: group.isActive,
            settings: group.settings,
          );

          await _repository.updateGroup(updatedGroup);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup üye durumu kontrolü hatası: $e');
      }
    }
  }
}
