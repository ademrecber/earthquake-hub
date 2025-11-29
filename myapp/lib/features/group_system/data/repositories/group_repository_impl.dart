import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

import '../../domain/entities/family_group.dart';
import '../../domain/entities/group_invite_request.dart';
import '../../domain/entities/safety_status_record.dart';
import '../../domain/entities/group_qr_code.dart';
import '../../domain/entities/group_join_permissions.dart';
import '../../domain/repositories/group_repository.dart';

/// Group Repository Implementation - Firestore + Local Cache
/// PRIMARY: Firestore (real-time sync)
/// FALLBACK: Local cache (offline support)
class GroupRepositoryImpl implements GroupRepository {
  final FirebaseFirestore _firestore;
  final SharedPreferences _prefs;
  
  static const String _localGroupsKey = 'local_groups_cache';
  static const String _localInvitesKey = 'local_invites_cache';
  static const String _localSafetyKey = 'local_safety_cache';

  GroupRepositoryImpl({
    required FirebaseFirestore firestore,
    required SharedPreferences prefs,
  })  : _firestore = firestore,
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

      // Member IDs array oluştur (Firestore query için)
      final memberIds = group.members.map((m) => m.id).toList();
      
      // Firestore'a kaydet
      await _firestore.collection('family_groups').doc(groupId).set({
        ...group.toJson(),
        'memberIds': memberIds, // Firestore query için ek array
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
        'isArchived': false,
        'premiumExpiryDate': null,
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
      // Önce Firestore'dan dene
      final doc = await _firestore.collection('family_groups').doc(groupId).get();
      if (doc.exists) {
        return _mapFirestoreToGroup(doc.data()!, doc.id);
      }

      // Fallback: Local cache
      final localGroups = await _getGroupsFromLocalCache();
      return localGroups.firstWhere(
        (g) => g.id == groupId,
        orElse: () => throw Exception('Group not found'),
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<FamilyGroup>> getUserGroups(String userId) async {
    try {
      // Eğer userId boşsa, direkt boş liste döndür (giriş yapılmamış)
      if (userId.isEmpty) {
        return [];
      }
      
      // Firestore'dan kullanıcının gruplarını çek
      // memberIds array'i kullanarak query yap (nested array query çalışmaz)
      final snapshot = await _firestore
          .collection('family_groups')
          .where('memberIds', arrayContains: userId)
          .where('isArchived', isEqualTo: false)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs
            .map((doc) => _mapFirestoreToGroup(doc.data(), doc.id))
            .toList();
      }

      // Fallback: Local cache
      final localGroups = await _getGroupsFromLocalCache();
      return localGroups.where((g) => g.members.any((m) => m.id == userId)).toList();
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
      final snapshot = await _firestore
          .collection('family_groups')
          .where('isArchived', isEqualTo: false)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs
            .map((doc) => _mapFirestoreToGroup(doc.data(), doc.id))
            .toList();
      }

      return await _getGroupsFromLocalCache();
    } catch (e) {
      return await _getGroupsFromLocalCache();
    }
  }

  @override
  Future<bool> updateGroup(FamilyGroup group) async {
    try {
      // Member IDs array oluştur (Firestore query için)
      final memberIds = group.members.map((m) => m.id).toList();
      
      await _firestore.collection('family_groups').doc(group.id).update({
        ...group.toJson(),
        'memberIds': memberIds, // Firestore query için ek array
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _saveGroupToLocalCache(group);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> deleteGroup(String groupId, String adminId) async {
    try {
      final group = await getGroupById(groupId);
      if (group == null || group.adminId != adminId) {
        return false; // Sadece admin silebilir
      }

      await _firestore.collection('family_groups').doc(groupId).delete();
      await _removeGroupFromLocalCache(groupId);
      return true;
    } catch (e) {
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

      // Firestore'a kaydet
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('qr_codes')
          .doc('current')
          .set({
        ...qrCode.toJson(),
        'createdAt': Timestamp.fromDate(now),
        'expiryDate': Timestamp.fromDate(expiryDate),
      });

      return qrCode;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<GroupQRCode?> getCurrentQRCode(String groupId) async {
    try {
      final doc = await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('qr_codes')
          .doc('current')
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final expiryDate = (data['expiryDate'] as Timestamp).toDate();

      // QR kod geçersizse yeni oluştur
      if (expiryDate.isBefore(DateTime.now())) {
        return null;
      }

      return GroupQRCode.fromJson({
        ...data,
        'expiryDate': expiryDate.toIso8601String(),
        'createdAt': (data['createdAt'] as Timestamp).toDate().toIso8601String(),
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

      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('qr_codes')
          .doc('current')
          .delete();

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

      // Firestore'a kaydet
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('invite_requests')
          .doc(requestId)
          .set({
        ...request.toJson(),
        'requestedAt': Timestamp.fromDate(now),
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

      final snapshot = await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('invite_requests')
          .where('status', isEqualTo: 'pending')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return GroupInviteRequest.fromJson({
          ...data,
          'requestedAt': (data['requestedAt'] as Timestamp).toDate().toIso8601String(),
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
      final groups = await getAllGroups();
      GroupInviteRequest? request;
      String? groupId;

      for (final group in groups) {
        if (group.adminId != adminId) continue;

        final snapshot = await _firestore
            .collection('family_groups')
            .doc(group.id)
            .collection('invite_requests')
            .doc(requestId)
            .get();

        if (snapshot.exists) {
          final data = snapshot.data()!;
          request = GroupInviteRequest.fromJson({
            ...data,
            'requestedAt': (data['requestedAt'] as Timestamp).toDate().toIso8601String(),
          });
          groupId = group.id;
          break;
        }
      }

      if (request == null || groupId == null) return false;

      // Request'i onayla
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('invite_requests')
          .doc(requestId)
          .update({
        'status': 'approved',
        'respondedAt': FieldValue.serverTimestamp(),
      });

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
      final groups = await getAllGroups();
      for (final group in groups) {
        if (group.adminId != adminId) continue;

        final doc = await _firestore
            .collection('family_groups')
            .doc(group.id)
            .collection('invite_requests')
            .doc(requestId)
            .get();

        if (doc.exists) {
          await doc.reference.update({
            'status': 'rejected',
            'respondedAt': FieldValue.serverTimestamp(),
            'adminResponse': reason,
          });
          return true;
        }
      }
      return false;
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

      // Firestore'a kaydet
      await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('safety_records')
          .doc(recordId)
          .set({
        ...record.toJson(),
        'reportedAt': Timestamp.fromDate(now),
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
      final snapshot = await _firestore
          .collection('family_groups')
          .doc(groupId)
          .collection('safety_records')
          .where('reportedAt', isGreaterThan: Timestamp.fromDate(cutoffDate))
          .orderBy('reportedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return SafetyStatusRecord.fromJson({
          ...data,
          'reportedAt': (data['reportedAt'] as Timestamp).toDate().toIso8601String(),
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
        final snapshot = await _firestore
            .collection('family_groups')
            .doc(group.id)
            .collection('safety_records')
            .where('reportedAt', isLessThan: Timestamp.fromDate(cutoffDate))
            .get();

        final batch = _firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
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
      await _firestore.collection('family_groups').doc(groupId).update({
        'isArchived': true,
        'archivedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> restoreGroupFromArchive(String groupId) async {
    try {
      await _firestore.collection('family_groups').doc(groupId).update({
        'isArchived': false,
        'archivedAt': null,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<FamilyGroup>> getArchivedGroups(String adminId) async {
    try {
      final snapshot = await _firestore
          .collection('family_groups')
          .where('adminId', isEqualTo: adminId)
          .where('isArchived', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => _mapFirestoreToGroup(doc.data(), doc.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ==================== HELPER METHODS ====================

  FamilyGroup _mapFirestoreToGroup(Map<String, dynamic> data, String docId) {
    // Members listesini parse et, Timestamp'leri String'e dönüştür
    final members = (data['members'] as List?)
            ?.map((m) {
              final memberMap = Map<String, dynamic>.from(m as Map<String, dynamic>);
              // lastSeen Timestamp ise String'e dönüştür
              if (memberMap['lastSeen'] is Timestamp) {
                memberMap['lastSeen'] = (memberMap['lastSeen'] as Timestamp).toDate().toIso8601String();
              }
              return GroupMember.fromJson(memberMap);
            })
            .toList() ??
        [];

    // createdAt alanını parse et (Timestamp veya String olabilir)
    DateTime createdAt;
    if (data['createdAt'] is Timestamp) {
      createdAt = (data['createdAt'] as Timestamp).toDate();
    } else if (data['createdAt'] is String) {
      try {
        createdAt = DateTime.parse(data['createdAt'] as String);
      } catch (e) {
        createdAt = DateTime.now();
      }
    } else {
      createdAt = DateTime.now();
    }

    // settings alanını parse et
    GroupSettings settings;
    try {
      if (data['settings'] is Map<String, dynamic>) {
        settings = GroupSettings.fromJson(data['settings'] as Map<String, dynamic>);
      } else {
        // Varsayılan ayarlar
        settings = const GroupSettings(
          locationSharingEnabled: true,
          earthquakeAlertsEnabled: true,
          autoSafetyCheck: false,
          safetyCheckIntervalMinutes: 60,
          alertRadius: 50.0,
        );
      }
    } catch (e) {
      // Hata durumunda varsayılan ayarlar
      settings = const GroupSettings(
        locationSharingEnabled: true,
        earthquakeAlertsEnabled: true,
        autoSafetyCheck: false,
        safetyCheckIntervalMinutes: 60,
        alertRadius: 50.0,
      );
    }

    return FamilyGroup(
      id: docId,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      adminId: data['adminId'] ?? '',
      members: members,
      createdAt: createdAt,
      isActive: data['isActive'] ?? true,
      settings: settings,
    );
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

