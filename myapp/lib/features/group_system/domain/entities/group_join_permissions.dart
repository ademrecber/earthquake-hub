/// Group Join Permissions Entity - Grup katılım izinleri
/// PROJECT_PLAN.md: Premium Features - İzin ve Güvenlik Sistemi
class GroupJoinPermissions {
  final bool shareLocation;
  final bool shareProfile;
  final bool earthquakeAlerts;
  final bool emergencyContact;
  final bool safetyStatus;
  final DateTime consentDate;
  final String userId;
  final String groupId;

  const GroupJoinPermissions({
    required this.shareLocation,
    required this.shareProfile,
    required this.earthquakeAlerts,
    required this.emergencyContact,
    required this.safetyStatus,
    required this.consentDate,
    required this.userId,
    required this.groupId,
  });

  /// Tüm izinler verildi mi
  bool get allPermissionsGranted {
    return shareLocation && 
           shareProfile && 
           earthquakeAlerts && 
           emergencyContact && 
           safetyStatus;
  }

  /// Kritik izinler verildi mi (konum ve güvenlik)
  bool get criticalPermissionsGranted {
    return shareLocation && safetyStatus;
  }

  /// İzin özeti metni
  String get permissionSummary {
    final granted = <String>[];
    if (shareLocation) granted.add('Konum');
    if (shareProfile) granted.add('Profil');
    if (earthquakeAlerts) granted.add('Deprem Uyarıları');
    if (emergencyContact) granted.add('Acil İletişim');
    if (safetyStatus) granted.add('Güvenlik Durumu');
    
    return granted.join(', ');
  }

  /// JSON'a çevir
  Map<String, dynamic> toJson() {
    return {
      'shareLocation': shareLocation,
      'shareProfile': shareProfile,
      'earthquakeAlerts': earthquakeAlerts,
      'emergencyContact': emergencyContact,
      'safetyStatus': safetyStatus,
      'consentDate': consentDate.toIso8601String(),
      'userId': userId,
      'groupId': groupId,
    };
  }

  /// JSON'dan oluştur
  factory GroupJoinPermissions.fromJson(Map<String, dynamic> json) {
    return GroupJoinPermissions(
      shareLocation: json['shareLocation'] ?? false,
      shareProfile: json['shareProfile'] ?? false,
      earthquakeAlerts: json['earthquakeAlerts'] ?? false,
      emergencyContact: json['emergencyContact'] ?? false,
      safetyStatus: json['safetyStatus'] ?? false,
      consentDate: DateTime.parse(json['consentDate']),
      userId: json['userId'],
      groupId: json['groupId'],
    );
  }

  /// Varsayılan izinler (hepsi false)
  factory GroupJoinPermissions.defaultPermissions({
    required String userId,
    required String groupId,
  }) {
    return GroupJoinPermissions(
      shareLocation: false,
      shareProfile: false,
      earthquakeAlerts: false,
      emergencyContact: false,
      safetyStatus: false,
      consentDate: DateTime.now(),
      userId: userId,
      groupId: groupId,
    );
  }

  /// Tüm izinleri ver
  factory GroupJoinPermissions.allGranted({
    required String userId,
    required String groupId,
  }) {
    return GroupJoinPermissions(
      shareLocation: true,
      shareProfile: true,
      earthquakeAlerts: true,
      emergencyContact: true,
      safetyStatus: true,
      consentDate: DateTime.now(),
      userId: userId,
      groupId: groupId,
    );
  }

  GroupJoinPermissions copyWith({
    bool? shareLocation,
    bool? shareProfile,
    bool? earthquakeAlerts,
    bool? emergencyContact,
    bool? safetyStatus,
    DateTime? consentDate,
    String? userId,
    String? groupId,
  }) {
    return GroupJoinPermissions(
      shareLocation: shareLocation ?? this.shareLocation,
      shareProfile: shareProfile ?? this.shareProfile,
      earthquakeAlerts: earthquakeAlerts ?? this.earthquakeAlerts,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      safetyStatus: safetyStatus ?? this.safetyStatus,
      consentDate: consentDate ?? this.consentDate,
      userId: userId ?? this.userId,
      groupId: groupId ?? this.groupId,
    );
  }
}