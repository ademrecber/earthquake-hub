import 'package:flutter/foundation.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/domain/entities/saved_location.dart';

/// Group Location Service - Multi-location entegrasyonu
/// Her kullanıcı grup için bir konum seçer
/// PROJECT_PLAN.md: Premium Features - Grup Konum Yönetimi
class GroupLocationService {
  final GroupRepository _repository;
  final MultiLocationService _locationService;

  GroupLocationService({
    required GroupRepository repository,
    required MultiLocationService locationService,
  })  : _repository = repository,
        _locationService = locationService;

  /// Kullanıcının grup için seçtiği konumu getir
  Future<SavedLocation?> getGroupLocation({
    required String groupId,
    required String memberId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null) return null;

      final member = group.members.firstWhere(
        (m) => m.id == memberId,
        orElse: () => throw Exception('Member not found'),
      );

      if (member.groupLocationId == null) return null;

      // Multi-location servisinden konumu al
      final allLocations = await _locationService.getAllLocations();
      return allLocations.firstWhere(
        (loc) => loc.id == member.groupLocationId,
        orElse: () => throw Exception('Location not found'),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup konumu getirme hatası: $e');
      }
      return null;
    }
  }

  /// Kullanıcının grup için konum seç
  Future<bool> setGroupLocation({
    required String groupId,
    required String memberId,
    required String locationId,
  }) async {
    try {
      // Konumun var olduğunu kontrol et
      final allLocations = await _locationService.getAllLocations();
      allLocations.firstWhere(
        (loc) => loc.id == locationId,
        orElse: () => throw Exception('Location not found'),
      );

      // Grubun üye bilgisini güncelle
      return await _repository.updateMemberLocation(
        groupId: groupId,
        memberId: memberId,
        locationId: locationId,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup konumu ayarlama hatası: $e');
      }
      return false;
    }
  }

  /// Kullanıcının grup için konum seçimini kaldır
  Future<bool> removeGroupLocation({
    required String groupId,
    required String memberId,
  }) async {
    try {
      return await _repository.updateMemberLocation(
        groupId: groupId,
        memberId: memberId,
        locationId: null,
      );
    } catch (e) {
      return false;
    }
  }

  /// Grup üyelerinin seçtiği konumları getir
  Future<Map<String, SavedLocation?>> getGroupMembersLocations({
    required String groupId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null) return {};

      final allLocations = await _locationService.getAllLocations();
      final locationMap = <String, SavedLocation?>{};

      for (final member in group.members) {
        if (member.groupLocationId != null) {
          try {
            final location = allLocations.firstWhere(
              (loc) => loc.id == member.groupLocationId,
            );
            locationMap[member.id] = location;
          } catch (e) {
            locationMap[member.id] = null;
          }
        } else {
          locationMap[member.id] = null;
        }
      }

      return locationMap;
    } catch (e) {
      return {};
    }
  }

  /// Kullanıcının mevcut konumlarını getir (seçim için)
  Future<List<SavedLocation>> getAvailableLocationsForSelection({
    required String userId,
  }) async {
    try {
      // Kullanıcının tüm konumlarını getir
      return await _locationService.getAllLocations();
    } catch (e) {
      return [];
    }
  }

  /// Grup için konum seçilmemiş üyeleri getir
  Future<List<GroupMember>> getMembersWithoutLocation({
    required String groupId,
  }) async {
    try {
      final group = await _repository.getGroupById(groupId);
      if (group == null) return [];

      return group.members
          .where((m) => m.groupLocationId == null)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Konum silindiğinde grup üyelerinden geçersiz konum ID'lerini temizle
  /// Multi-location'dan konum silindiğinde çağrılmalı
  Future<void> cleanupInvalidLocationReferences(String deletedLocationId) async {
    try {
      // Tüm grupları al
      final allGroups = await _repository.getAllGroups();
      
      // Her grup için kontrol et
      for (final group in allGroups) {
        bool needsUpdate = false;
        final updatedMembers = group.members.map((member) {
          // Eğer üyenin groupLocationId'si silinen konum ID'sine eşitse, temizle
          if (member.groupLocationId == deletedLocationId) {
            needsUpdate = true;
            return GroupMember(
              id: member.id,
              name: member.name,
              email: member.email,
              latitude: member.latitude,
              longitude: member.longitude,
              address: member.address,
              lastSeen: member.lastSeen,
              isActive: member.isActive,
              role: member.role,
              safetyStatus: member.safetyStatus,
              groupLocationId: null, // Geçersiz konum ID'sini temizle
            );
          }
          return member;
        }).toList();

        // Eğer güncelleme gerekiyorsa, grubu güncelle
        if (needsUpdate) {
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
        print('⚠️ Konum referans temizleme hatası: $e');
      }
    }
  }
}

