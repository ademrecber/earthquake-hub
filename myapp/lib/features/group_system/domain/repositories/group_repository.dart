import '../entities/family_group.dart';
import '../entities/group_invite_request.dart';
import '../entities/safety_status_record.dart';
import '../entities/group_qr_code.dart';
import '../entities/group_join_permissions.dart';

/// Group Repository Interface - Modüler grup yönetimi
/// PROJECT_PLAN.md: Premium Features - Grup Sistemi
abstract class GroupRepository {
  // Grup işlemleri
  Future<FamilyGroup> createGroup({
    required String name,
    required String description,
    required String adminId,
    required String adminName, // Ad soyad
    required GroupSettings settings,
  });

  Future<FamilyGroup?> getGroupById(String groupId);
  Future<List<FamilyGroup>> getUserGroups(String userId);
  Future<List<FamilyGroup>> getAllGroups();
  Future<bool> updateGroup(FamilyGroup group);
  Future<bool> deleteGroup(String groupId, String adminId);

  // Üye işlemleri
  Future<bool> addMemberToGroup({
    required String groupId,
    required GroupMember member,
  });

  Future<bool> removeMemberFromGroup({
    required String groupId,
    required String memberId,
    required String adminId, // Sadece admin silebilir
  });

  Future<bool> updateMember({
    required String groupId,
    required GroupMember member,
  });

  Future<bool> updateMemberLocation({
    required String groupId,
    required String memberId,
    required String? locationId, // Multi-location ID
  });

  // Grup ayarları (sadece admin)
  Future<bool> updateGroupSettings({
    required String groupId,
    required GroupSettings settings,
    required String adminId,
  });

  // QR Kod işlemleri
  Future<GroupQRCode> generateQRCode({
    required String groupId,
    required String adminId,
  });

  Future<GroupQRCode?> getCurrentQRCode(String groupId);
  Future<bool> invalidateQRCode(String groupId, String adminId);

  // Davet istekleri
  Future<GroupInviteRequest> createInviteRequest({
    required String groupId,
    required String userId,
    required String userName,
    required GroupJoinPermissions permissions,
  });

  Future<List<GroupInviteRequest>> getPendingInvites(String groupId, String adminId);
  Future<bool> approveInviteRequest({
    required String requestId,
    required String adminId,
  });
  Future<bool> rejectInviteRequest({
    required String requestId,
    required String adminId,
    String? reason,
  });

  // Güvenlik durumu
  Future<SafetyStatusRecord> reportSafetyStatus({
    required String groupId,
    required String memberId,
    required String memberName,
    required SafetyStatus status,
    String? earthquakeId,
    double? latitude,
    double? longitude,
    String? address,
  });

  Future<List<SafetyStatusRecord>> getSafetyStatusHistory({
    required String groupId,
    int days = 10, // Son 10 gün
  });

  Future<List<SafetyStatusRecord>> getMemberSafetyHistory({
    required String groupId,
    required String memberId,
    int days = 10,
  });

  Future<bool> cleanupExpiredSafetyRecords(); // 10 günden eski kayıtları sil

  // Premium kontrolü
  Future<bool> archiveGroupForPremiumExpiry(String groupId);
  Future<bool> restoreGroupFromArchive(String groupId);
  Future<List<FamilyGroup>> getArchivedGroups(String adminId);
}

