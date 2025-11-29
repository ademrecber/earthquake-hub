import 'group_join_permissions.dart';

/// Group Invite Request Entity - QR okutan kişiler için grup katılım isteği
/// PROJECT_PLAN.md: Premium Features - QR Kod Tabanlı Grup Sistemi
class GroupInviteRequest {
  final String id;
  final String groupId;
  final String userId; // QR okutan kişinin ID'si
  final String userName; // QR okutan kişinin adı (ad soyad)
  final DateTime requestedAt;
  final GroupJoinPermissions permissions; // QR okutan kişinin verdiği izinler
  final RequestStatus status;
  final DateTime? respondedAt;
  final String? adminResponse; // Admin'in notu (opsiyonel)

  const GroupInviteRequest({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.userName,
    required this.requestedAt,
    required this.permissions,
    this.status = RequestStatus.pending,
    this.respondedAt,
    this.adminResponse,
  });

  bool get isPending => status == RequestStatus.pending;
  bool get isApproved => status == RequestStatus.approved;
  bool get isRejected => status == RequestStatus.rejected;

  Map<String, dynamic> toJson() => {
    'id': id,
    'groupId': groupId,
    'userId': userId,
    'userName': userName,
    'requestedAt': requestedAt.toIso8601String(),
    'permissions': permissions.toJson(),
    'status': status.name,
    'respondedAt': respondedAt?.toIso8601String(),
    'adminResponse': adminResponse,
  };

  factory GroupInviteRequest.fromJson(Map<String, dynamic> json) => GroupInviteRequest(
    id: json['id'],
    groupId: json['groupId'],
    userId: json['userId'],
    userName: json['userName'],
    requestedAt: DateTime.parse(json['requestedAt']),
    permissions: GroupJoinPermissions.fromJson(json['permissions']),
    status: RequestStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => RequestStatus.pending,
    ),
    respondedAt: json['respondedAt'] != null ? DateTime.parse(json['respondedAt']) : null,
    adminResponse: json['adminResponse'],
  );
}

enum RequestStatus {
  pending, // Beklemede (grup kurucusu onaylamalı)
  approved, // Onaylandı
  rejected, // Reddedildi
}

