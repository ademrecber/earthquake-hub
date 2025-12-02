import 'dart:convert';
// DISABLED: Firestore - Supabase'e geçiş yaptık, maliyet azaltma
// import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/family_group.dart';
import '../../domain/entities/group_invite_request.dart';
import '../../domain/entities/safety_status_record.dart';
import '../../domain/entities/group_qr_code.dart';
import '../../domain/entities/group_join_permissions.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/premium/premium_manager.dart';

/// Group Repository Implementation - Supabase + Local Cache
/// PRIMARY: Supabase (PostgreSQL + PostGIS)
/// FALLBACK: Local cache (offline support)
class GroupRepositoryImpl implements GroupRepository {
  final SupabaseClient _supabase;
  final SharedPreferences _prefs;
  
  static const String _localGroupsKey = 'local_groups_cache';
  static const String _localInvitesKey = 'local_invites_cache';
  static const String _localSafetyKey = 'local_safety_cache';

  GroupRepositoryImpl({
    SupabaseClient? supabase,
    required SharedPreferences prefs,
  })  : _supabase = supabase ?? SupabaseService.instance.client,
        _prefs = prefs;

  // ==================== GRUP İŞLEMLERİ ====================

  @override
  Future<FamilyGroup> createGroup({
    required String name,
    required String description,
    required String adminId,
    required String adminName,
    required GroupSettings settings,
  }) async {
    try {
      // CRITICAL: Premium kontrolü - Sadece premium kullanıcılar grup oluşturabilir
      if (!PremiumManager.instance.isPremium) {
        throw Exception('Sadece premium kullanıcılar grup oluşturabilir');
      }

      final groupId = 'group_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomId()}';
      final now = DateTime.now();

      final group = FamilyGroup(
        id: groupId,
        name: name,
        description: description,
        adminId: adminId,
        members: [
          GroupMember(
            id: adminId,
            name: adminName,
            isActive: true,
            role: MemberRole.admin,
            safetyStatus: SafetyStatus.safe,
          ),
        ],
        createdAt: now,
        isActive: true,
        settings: settings,
      );

      // Supabase'e grup kaydet
      await _supabase.from('family_groups').insert({
        'id': groupId,
        'name': name,
        'description': description,
        'admin_id': adminId,
        'is_active': true,
        'is_archived': false,
        'settings': settings.toJson(),
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      
      // Admin üyeyi ekle
      await _supabase.from('group_members').insert({
        'group_id': groupId,
        'user_id': adminId,
        'name': adminName,
        'role': 'admin',
        'is_active': true,
        'safety_status': 'safe',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });

      // Local cache'e kaydet
      await _saveGroupToLocalCache(group);

      if (kDebugMode) {
        print('✅ Grup oluşturuldu: $groupId');
      }

      return group;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup oluşturma hatası: $e');
      }
      rethrow;
    }
  }

  @override
  Future<FamilyGroup?> getGroupById(String groupId) async {
    try {
      // Supabase'den grup ve üyelerini çek
      final groupData = await _supabase
          .from('family_groups')
          .select()
          .eq('id', groupId)
          .maybeSingle();
      
      if (groupData == null) {
        // Fallback: Local cache
        final localGroups = await _getGroupsFromLocalCache();
        try {
          return localGroups.firstWhere((g) => g.id == groupId);
        } catch (_) {
          return null;
        }
      }
      
      // Üyeleri çek
      final membersData = await _supabase
          .from('group_members')
          .select()
          .eq('group_id', groupId);
      
      return _mapSupabaseToGroup(groupData, membersData);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ getGroupById hatası: $e');
      }
      // Fallback: Local cache
      final localGroups = await _getGroupsFromLocalCache();
      try {
        return localGroups.firstWhere((g) => g.id == groupId);
      } catch (_) {
        return null;
      }
    }
  }

  @override
  Future<List<FamilyGroup>> getUserGroups(String userId) async {
    try {
      // Eğer userId boşsa, direkt boş liste döndür (giriş yapılmamış)
      if (userId.isEmpty) {
        return [];
      }
      
      // Supabase'den kullanıcının üye olduğu grupları çek
      final membersData = await _supabase
          .from('group_members')
          .select('group_id')
          .eq('user_id', userId)
          .eq('is_active', true);
      
      if (membersData.isEmpty) {
        // Fallback: Local cache
        final localGroups = await _getGroupsFromLocalCache();
        return localGroups.where((g) => g.members.any((m) => m.id == userId)).toList();
      }
      
      final groupIds = (membersData as List).map((m) => m['group_id'] as String).toSet().toList();
      
      // Grupları çek (Supabase'de inFilter kullanılır)
      var query = _supabase
          .from('family_groups')
          .select()
          .eq('is_archived', false);
      
      // groupIds listesi için filtreleme (Supabase'de inFilter)
      if (groupIds.isNotEmpty) {
        query = query.inFilter('id', groupIds);
      }
      
      final groupsData = await query;
      
      // Her grup için üyeleri çek
      final groups = <FamilyGroup>[];
      for (final groupData in groupsData) {
        final members = await _supabase
            .from('group_members')
            .select()
            .eq('group_id', groupData['id']);
        groups.add(_mapSupabaseToGroup(groupData, members));
      }
      
      return groups;
    } catch (e) {
      // Hata durumunda local cache'den döndür
      if (kDebugMode) {
        print('⚠️ getUserGroups hatası: $e');
      }
      final localGroups = await _getGroupsFromLocalCache();
      return localGroups.where((g) => g.members.any((m) => m.id == userId)).toList();
    }
  }

  @override
  Future<List<FamilyGroup>> getAllGroups() async {
    try {
      // Supabase'den tüm aktif grupları çek
      final groupsData = await _supabase
          .from('family_groups')
          .select()
          .eq('is_archived', false);

      if (groupsData.isNotEmpty) {
        final groups = <FamilyGroup>[];
        for (final groupData in groupsData) {
          final members = await _supabase
              .from('group_members')
              .select()
              .eq('group_id', groupData['id']);
          groups.add(_mapSupabaseToGroup(groupData, members));
        }
        return groups;
      }

      return await _getGroupsFromLocalCache();
    } catch (e) {
      return await _getGroupsFromLocalCache();
    }
  }

  @override
  Future<bool> updateGroup(FamilyGroup group) async {
    try {
      // Önce grubun varlığını kontrol et ve mevcut admin ID'yi al
      final existingGroup = await getGroupById(group.id);
      if (existingGroup == null) {
        if (kDebugMode) {
          print('⚠️ updateGroup: Grup bulunamadı (silinmiş olabilir): ${group.id}');
        }
        await _removeGroupFromLocalCache(group.id);
        return false;
      }

      // CRITICAL: Admin ID değiştirilemez kontrolü
      if (existingGroup.adminId != group.adminId) {
        if (kDebugMode) {
          print('❌ updateGroup: Admin ID değiştirilemez. Mevcut: ${existingGroup.adminId}, Yeni: ${group.adminId}');
        }
        throw Exception('Admin ID değiştirilemez');
      }

      // Supabase'de grup bilgilerini güncelle (admin_id hariç - değiştirilemez)
      await _supabase
          .from('family_groups')
          .update({
            'name': group.name,
            'description': group.description,
            // admin_id: group.adminId, // ❌ KALDIRILDI: Admin ID değiştirilemez
            'is_active': group.isActive,
            'settings': group.settings.toJson(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', group.id);

      // Üyeleri güncelle (tüm üyeleri sil ve yeniden ekle)
      await _supabase
          .from('group_members')
          .delete()
          .eq('group_id', group.id);

      // Üyeleri ekle
      for (final member in group.members) {
        await _supabase.from('group_members').insert({
          'group_id': group.id,
          'user_id': member.id,
          'name': member.name,
          'email': member.email,
          'role': member.role == MemberRole.admin ? 'admin' : 'member',
          'is_active': member.isActive,
          'safety_status': _safetyStatusToString(member.safetyStatus),
          'latitude': member.latitude,
          'longitude': member.longitude,
          'address': member.address,
          'group_location_id': member.groupLocationId,
          'last_seen': member.lastSeen?.toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      }

      await _saveGroupToLocalCache(group);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ updateGroup hatası: $e');
      }
      return false;
    }
  }

  String _safetyStatusToString(SafetyStatus status) {
    switch (status) {
      case SafetyStatus.safe:
        return 'safe';
      case SafetyStatus.needHelp:
        return 'needHelp';
      case SafetyStatus.offline:
        return 'offline';
      default:
        return 'unknown';
    }
  }

  @override
  Future<bool> deleteGroup(String groupId, String adminId) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return false; // Sadece admin silebilir
      }

      // Supabase'de grup silme (CASCADE ile üyeler de silinir)
      await _supabase
          .from('family_groups')
          .delete()
          .eq('id', groupId);
      
      await _removeGroupFromLocalCache(groupId);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ deleteGroup hatası: $e');
      }
      return false;
    }
  }

  // ==================== ÜYE İŞLEMLERİ ====================

  @override
  Future<bool> addMemberToGroup({
    required String groupId,
    required GroupMember member,
  }) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null) return false;

      final updatedMembers = List<GroupMember>.from(group.members)..add(member);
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

      return await updateGroup(updatedGroup);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> removeMemberFromGroup({
    required String groupId,
    required String memberId,
    required String adminId,
  }) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return false; // Sadece admin silebilir
      }

      final updatedMembers = group.members.where((m) => m.id != memberId).toList();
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

      return await updateGroup(updatedGroup);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> updateMember({
    required String groupId,
    required GroupMember member,
  }) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null) return false;

      final updatedMembers = group.members.map((m) => m.id == member.id ? member : m).toList();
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

      return await updateGroup(updatedGroup);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> updateMemberLocation({
    required String groupId,
    required String memberId,
    required String? locationId,
  }) async {
    try {
      // Önce grubun var olup olmadığını kontrol et (Cache değil, sunucu)
      final groupCheck = await _supabase
          .from('family_groups')
          .select('id')
          .eq('id', groupId)
          .maybeSingle();

      if (groupCheck == null) {
        // Grup sunucuda yok (silinmiş), localden de temizle
        await _removeGroupFromLocalCache(groupId);
        return false;
      }

      final group = await getGroupById(groupId);
      if (group == null) return false;

      final updatedMembers = group.members.map((m) {
        if (m.id == memberId) {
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
            safetyStatus: m.safetyStatus,
            groupLocationId: locationId,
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

      return await updateGroup(updatedGroup);
    } catch (e) {
      return false;
    }
  }

  // ==================== GRUP AYARLARI ====================

  @override
  Future<bool> updateGroupSettings({
    required String groupId,
    required GroupSettings settings,
    required String adminId,
  }) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return false; // Sadece admin ayarlayabilir
      }

      final updatedGroup = FamilyGroup(
        id: group.id,
        name: group.name,
        description: group.description,
        adminId: group.adminId,
        members: group.members,
        createdAt: group.createdAt,
        isActive: group.isActive,
        settings: settings,
      );

      return await updateGroup(updatedGroup);
    } catch (e) {
      return false;
    }
  }

  // ==================== QR KOD İŞLEMLERİ ====================

  @override
  Future<GroupQRCode> generateQRCode({
    required String groupId,
    required String adminId,
  }) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        throw Exception('Unauthorized');
      }

      // Günlük yenilenen QR kod (24 saat geçerli)
      final now = DateTime.now();
      final expiryDate = now.add(const Duration(days: 1));
      final securityToken = _generateSecurityToken(groupId, adminId, expiryDate);

      final qrCode = GroupQRCode(
        groupId: groupId,
        groupName: group.name,
        ownerName: group.members.firstWhere((m) => m.id == adminId).name,
        ownerId: adminId,
        memberCount: group.memberCount,
        createdAt: now,
        expiryDate: expiryDate,
        securityToken: securityToken,
      );

      // Supabase'e kaydet (upsert - varsa güncelle, yoksa ekle)
      await _supabase
          .from('group_qr_codes')
          .upsert({
            'group_id': groupId,
            'group_name': group.name,
            'owner_name': group.members.firstWhere((m) => m.id == adminId).name,
            'owner_id': adminId,
            'member_count': group.memberCount,
            'security_token': securityToken,
            'created_at': now.toIso8601String(),
            'expiry_date': expiryDate.toIso8601String(),
            'is_active': true,
          }, onConflict: 'group_id');

      return qrCode;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<GroupQRCode?> getCurrentQRCode(String groupId) async {
    try {
      final data = await _supabase
          .from('group_qr_codes')
          .select()
          .eq('group_id', groupId)
          .eq('is_active', true)
          .maybeSingle();

      if (data == null) return null;

      final expiryDate = DateTime.parse(data['expiry_date'] as String);

      // QR kod geçersizse yeni oluştur
      if (expiryDate.isBefore(DateTime.now())) {
        return null;
      }

      return GroupQRCode.fromJson({
        'id': data['id'],
        'groupId': data['group_id'],
        'groupName': data['group_name'],
        'ownerName': data['owner_name'],
        'ownerId': data['owner_id'],
        'memberCount': data['member_count'],
        'securityToken': data['security_token'],
        'createdAt': data['created_at'],
        'expiryDate': data['expiry_date'],
      });
    } catch (e) {
      return null;
    }
  }

  @override
  Future<bool> invalidateQRCode(String groupId, String adminId) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return false;
      }

      await _supabase
          .from('group_qr_codes')
          .update({'is_active': false})
          .eq('group_id', groupId);

      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== DAVET İSTEKLERİ ====================

  @override
  Future<GroupInviteRequest> createInviteRequest({
    required String groupId,
    required String userId,
    required String userName,
    required GroupJoinPermissions permissions,
  }) async {
    try {
      final requestId = 'invite_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomId()}';
      final now = DateTime.now();

      final request = GroupInviteRequest(
        id: requestId,
        groupId: groupId,
        userId: userId,
        userName: userName,
        requestedAt: now,
        permissions: permissions,
        status: RequestStatus.pending,
      );

      // Supabase'e kaydet
      await _supabase
          .from('group_invite_requests')
          .insert({
            'id': requestId,
            'group_id': groupId,
            'user_id': userId,
            'user_name': userName,
            'permissions': permissions.toJson(),
            'status': 'pending',
            'requested_at': now.toIso8601String(),
          });

      // Local cache'e kaydet
      await _saveInviteToLocalCache(request);

      // Admin'e bildirim gönder
      try {
        final group = await getGroupById(groupId);
        if (group != null) {
          // GroupNotificationService'i al ve bildirim gönder
          // Not: Bu kısım dependency injection ile yapılacak
          // Şimdilik sadece log
          if (kDebugMode) {
            print('📬 Yeni davet isteği oluşturuldu: $groupId - $userName');
            print('   Admin bildirimi gönderilmeli: ${group.adminId}');
          }
        }
      } catch (e) {
        // Bildirim hatası - kritik değil
        if (kDebugMode) {
          print('⚠️ Admin bildirimi gönderme hatası: $e');
        }
      }

      return request;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<GroupInviteRequest>> getPendingInvites(String groupId, String adminId) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return [];
      }

      final data = await _supabase
          .from('group_invite_requests')
          .select()
          .eq('group_id', groupId)
          .eq('status', 'pending');

      return (data as List).map((item) {
        return GroupInviteRequest.fromJson({
          'id': item['id'],
          'groupId': item['group_id'],
          'userId': item['user_id'],
          'userName': item['user_name'],
          'permissions': item['permissions'],
          'status': item['status'],
          'requestedAt': item['requested_at'],
          'respondedAt': item['responded_at'],
          'adminResponse': item['admin_response'],
        });
      }).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<bool> approveInviteRequest({
    required String requestId,
    required String adminId,
  }) async {
    try {
      // Request'i bul
      final requestData = await _supabase
          .from('group_invite_requests')
          .select()
          .eq('id', requestId)
          .maybeSingle();

      if (requestData == null) return false;

      final groupId = requestData['group_id'] as String;
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) return false;

      final request = GroupInviteRequest.fromJson({
        'id': requestData['id'],
        'groupId': requestData['group_id'],
        'userId': requestData['user_id'],
        'userName': requestData['user_name'],
        'permissions': requestData['permissions'],
        'status': requestData['status'],
        'requestedAt': requestData['requested_at'],
        'respondedAt': requestData['responded_at'],
        'adminResponse': requestData['admin_response'],
      });

      // Request'i onayla
      await _supabase
          .from('group_invite_requests')
          .update({
            'status': 'approved',
            'responded_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      // Üyeyi gruba ekle
      final member = GroupMember(
        id: request.userId,
        name: request.userName,
        isActive: true,
        role: MemberRole.member,
        safetyStatus: SafetyStatus.unknown,
      );

      return await addMemberToGroup(groupId: groupId, member: member);
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> rejectInviteRequest({
    required String requestId,
    required String adminId,
    String? reason,
  }) async {
    try {
      // Request'i bul ve reddet
      final requestData = await _supabase
          .from('group_invite_requests')
          .select()
          .eq('id', requestId)
          .maybeSingle();

      if (requestData == null) return false;

      final groupId = requestData['group_id'] as String;
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) return false;

      await _supabase
          .from('group_invite_requests')
          .update({
            'status': 'rejected',
            'responded_at': DateTime.now().toIso8601String(),
            'admin_response': reason,
          })
          .eq('id', requestId);
      
      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== GÜVENLİK DURUMU ====================

  @override
  Future<SafetyStatusRecord> reportSafetyStatus({
    required String groupId,
    required String memberId,
    required String memberName,
    required SafetyStatus status,
    String? earthquakeId,
    double? latitude,
    double? longitude,
    String? address,
  }) async {
    try {
      // Grup var mı kontrol et
      final groupCheck = await _supabase
          .from('family_groups')
          .select('id')
          .eq('id', groupId)
          .maybeSingle();

      if (groupCheck == null) {
        // Grup yoksa, yerel cache'i temizle ve hata fırlatma (işlem başarısız ama crash yok)
        await _removeGroupFromLocalCache(groupId);
        throw Exception('Grup bulunamadı: $groupId');
      }

      final recordId = 'safety_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomId()}';
      final now = DateTime.now();

      final record = SafetyStatusRecord(
        id: recordId,
        groupId: groupId,
        memberId: memberId,
        memberName: memberName,
        status: status,
        reportedAt: now,
        latitude: latitude,
        longitude: longitude,
        address: address,
        earthquakeId: earthquakeId,
      );

      // Supabase'e kaydet
      await _supabase
          .from('safety_status_records')
          .insert({
            'id': recordId,
            'group_id': groupId,
            'member_id': memberId,
            'member_name': memberName,
            'status': _safetyStatusToString(status),
            'earthquake_id': earthquakeId,
            'latitude': latitude,
            'longitude': longitude,
            'address': address,
            'reported_at': now.toIso8601String(),
          });

      // Local cache'e kaydet
      await _saveSafetyRecordToLocalCache(record);

      // 10 günden eski kayıtları temizle
      await cleanupExpiredSafetyRecords();

      return record;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<SafetyStatusRecord>> getSafetyStatusHistory({
    required String groupId,
    int days = 10,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: days));
      final data = await _supabase
          .from('safety_status_records')
          .select()
          .eq('group_id', groupId)
          .gte('reported_at', cutoffDate.toIso8601String())
          .order('reported_at', ascending: false);

      return (data as List).map((item) {
        return SafetyStatusRecord.fromJson({
          'id': item['id'],
          'groupId': item['group_id'],
          'memberId': item['member_id'],
          'memberName': item['member_name'],
          'status': item['status'],
          'earthquakeId': item['earthquake_id'],
          'latitude': item['latitude'],
          'longitude': item['longitude'],
          'address': item['address'],
          'reportedAt': item['reported_at'],
        });
      }).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<SafetyStatusRecord>> getMemberSafetyHistory({
    required String groupId,
    required String memberId,
    int days = 10,
  }) async {
    try {
      final allRecords = await getSafetyStatusHistory(groupId: groupId, days: days);
      return allRecords.where((r) => r.memberId == memberId).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<bool> cleanupExpiredSafetyRecords() async {
    try {
      final cutoffDate = DateTime.now().subtract(const Duration(days: 10));
      final groups = await getAllGroups();

      for (final group in groups) {
        // Supabase'de eski kayıtları sil
        await _supabase
            .from('safety_status_records')
            .delete()
            .eq('group_id', group.id)
            .lt('reported_at', cutoffDate.toIso8601String());
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  // ==================== PREMIUM KONTROLÜ ====================

  @override
  Future<bool> archiveGroupForPremiumExpiry(String groupId) async {
    try {
      await _supabase
          .from('family_groups')
          .update({
            'is_archived': true,
            'archived_at': DateTime.now().toIso8601String(),
          })
          .eq('id', groupId);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> restoreGroupFromArchive(String groupId) async {
    try {
      await _supabase
          .from('family_groups')
          .update({
            'is_archived': false,
            'archived_at': null,
          })
          .eq('id', groupId);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<FamilyGroup>> getArchivedGroups(String adminId) async {
    try {
      final groupsData = await _supabase
          .from('family_groups')
          .select()
          .eq('admin_id', adminId)
          .eq('is_archived', true);

      final groups = <FamilyGroup>[];
      for (final groupData in groupsData) {
        final members = await _supabase
            .from('group_members')
            .select()
            .eq('group_id', groupData['id']);
        groups.add(_mapSupabaseToGroup(groupData, members));
      }
      return groups;
    } catch (e) {
      return [];
    }
  }

  // ==================== HELPER METHODS ====================

  /// Supabase'den gelen veriyi FamilyGroup'a çevir
  FamilyGroup _mapSupabaseToGroup(Map<String, dynamic> groupData, List<dynamic> membersData) {
    // Üyeleri parse et
    final members = membersData
        .map((m) {
          final memberMap = Map<String, dynamic>.from(m as Map<String, dynamic>);
          return GroupMember(
            id: memberMap['user_id'] as String,
            name: memberMap['name'] as String,
            email: memberMap['email'] as String?,
            latitude: (memberMap['latitude'] as num?)?.toDouble(),
            longitude: (memberMap['longitude'] as num?)?.toDouble(),
            address: memberMap['address'] as String?,
            lastSeen: memberMap['last_seen'] != null 
                ? DateTime.parse(memberMap['last_seen'].toString())
                : null,
            isActive: memberMap['is_active'] as bool? ?? true,
            role: memberMap['role'] == 'admin' ? MemberRole.admin : MemberRole.member,
            safetyStatus: _parseSafetyStatus(memberMap['safety_status'] as String?),
            groupLocationId: memberMap['group_location_id'] as String?,
          );
        })
        .toList();

    // Settings parse et
    GroupSettings settings;
    try {
      if (groupData['settings'] is Map<String, dynamic>) {
        settings = GroupSettings.fromJson(groupData['settings'] as Map<String, dynamic>);
      } else {
        settings = const GroupSettings(
          locationSharingEnabled: true,
          earthquakeAlertsEnabled: true,
          autoSafetyCheck: false,
          safetyCheckIntervalMinutes: 60,
          alertRadius: 50.0,
        );
      }
    } catch (e) {
      settings = const GroupSettings(
        locationSharingEnabled: true,
        earthquakeAlertsEnabled: true,
        autoSafetyCheck: false,
        safetyCheckIntervalMinutes: 60,
        alertRadius: 50.0,
      );
    }

    return FamilyGroup(
      id: groupData['id'] as String,
      name: groupData['name'] as String,
      description: groupData['description'] as String? ?? '',
      adminId: groupData['admin_id'] as String,
      members: members,
      createdAt: DateTime.parse(groupData['created_at'] as String),
      isActive: groupData['is_active'] as bool? ?? true,
      settings: settings,
    );
  }

  SafetyStatus _parseSafetyStatus(String? status) {
    switch (status) {
      case 'safe':
        return SafetyStatus.safe;
      case 'needHelp':
        return SafetyStatus.needHelp;
      case 'offline':
        return SafetyStatus.offline;
      default:
        return SafetyStatus.unknown;
    }
  }

  String _generateRandomId() {
    return DateTime.now().millisecondsSinceEpoch.toString().substring(7);
  }

  String _generateSecurityToken(String groupId, String adminId, DateTime expiryDate) {
    final data = '$groupId|$adminId|${expiryDate.millisecondsSinceEpoch}';
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Local cache methods
  Future<void> _saveGroupToLocalCache(FamilyGroup group) async {
    final groups = await _getGroupsFromLocalCache();
    final index = groups.indexWhere((g) => g.id == group.id);
    if (index != -1) {
      groups[index] = group;
    } else {
      groups.add(group);
    }
    await _prefs.setString(_localGroupsKey, jsonEncode(groups.map((g) => g.toJson()).toList()));
  }

  Future<List<FamilyGroup>> _getGroupsFromLocalCache() async {
    try {
      final json = _prefs.getString(_localGroupsKey);
      if (json == null) return [];
      final List<dynamic> list = jsonDecode(json);
      return list.map((j) => FamilyGroup.fromJson(j as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> _removeGroupFromLocalCache(String groupId) async {
    final groups = await _getGroupsFromLocalCache();
    groups.removeWhere((g) => g.id == groupId);
    await _prefs.setString(_localGroupsKey, jsonEncode(groups.map((g) => g.toJson()).toList()));
  }

  Future<void> _saveInviteToLocalCache(GroupInviteRequest request) async {
    final invites = await _getInvitesFromLocalCache();
    invites.add(request);
    await _prefs.setString(_localInvitesKey, jsonEncode(invites.map((i) => i.toJson()).toList()));
  }

  Future<List<GroupInviteRequest>> _getInvitesFromLocalCache() async {
    try {
      final json = _prefs.getString(_localInvitesKey);
      if (json == null) return [];
      final List<dynamic> list = jsonDecode(json);
      return list.map((j) => GroupInviteRequest.fromJson(j as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> _saveSafetyRecordToLocalCache(SafetyStatusRecord record) async {
    final records = await _getSafetyRecordsFromLocalCache();
    records.add(record);
    // Son 10 günlük kayıtları tut
    final cutoffDate = DateTime.now().subtract(const Duration(days: 10));
    records.removeWhere((r) => r.reportedAt.isBefore(cutoffDate));
    await _prefs.setString(_localSafetyKey, jsonEncode(records.map((r) => r.toJson()).toList()));
  }

  Future<List<SafetyStatusRecord>> _getSafetyRecordsFromLocalCache() async {
    try {
      final json = _prefs.getString(_localSafetyKey);
      if (json == null) return [];
      final List<dynamic> list = jsonDecode(json);
      return list.map((j) => SafetyStatusRecord.fromJson(j as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }
}
