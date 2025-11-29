/// Family Group Entity - Aile/arkadaş grupları
/// PROJECT_PLAN.md: Premium Features - Grup Sistemi
class FamilyGroup {
  final String id;
  final String name;
  final String description;
  final String adminId;
  final List<GroupMember> members;
  final DateTime createdAt;
  final bool isActive;
  final GroupSettings settings;
  
  const FamilyGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.adminId,
    required this.members,
    required this.createdAt,
    required this.isActive,
    required this.settings,
  });
  
  int get memberCount => members.length;
  List<GroupMember> get activeMembers => members.where((m) => m.isActive).toList();
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'adminId': adminId,
    'members': members.map((m) => m.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'isActive': isActive,
    'settings': settings.toJson(),
  };
  
  factory FamilyGroup.fromJson(Map<String, dynamic> json) => FamilyGroup(
    id: json['id'],
    name: json['name'],
    description: json['description'],
    adminId: json['adminId'],
    members: (json['members'] as List).map((m) => GroupMember.fromJson(m)).toList(),
    createdAt: DateTime.parse(json['createdAt']),
    isActive: json['isActive'],
    settings: GroupSettings.fromJson(json['settings']),
  );
}

class GroupMember {
  final String id;
  final String name; // Ad soyad (grup kurmadan önce belirlenir)
  final String? email;
  final double? latitude;
  final double? longitude;
  final String? address;
  final DateTime? lastSeen;
  final bool isActive;
  final MemberRole role;
  final SafetyStatus safetyStatus;
  final String? groupLocationId; // Multi-location modülünden seçilen konum ID'si
  
  const GroupMember({
    required this.id,
    required this.name,
    this.email,
    this.latitude,
    this.longitude,
    this.address,
    this.lastSeen,
    required this.isActive,
    required this.role,
    required this.safetyStatus,
    this.groupLocationId, // Grup için seçilen konum
  });
  
  bool get hasLocation => latitude != null && longitude != null;
  String get locationText => address ?? (hasLocation ? '$latitude, $longitude' : 'Konum yok');
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'lastSeen': lastSeen?.toIso8601String(),
    'isActive': isActive,
    'role': role.name,
    'safetyStatus': safetyStatus.name,
    'groupLocationId': groupLocationId,
  };
  
  factory GroupMember.fromJson(Map<String, dynamic> json) {
    // lastSeen alanını parse et (Timestamp veya String olabilir)
    DateTime? lastSeen;
    if (json['lastSeen'] != null) {
      if (json['lastSeen'] is String) {
        try {
          lastSeen = DateTime.parse(json['lastSeen'] as String);
        } catch (e) {
          lastSeen = null;
        }
      } else if (json['lastSeen'] is Map && json['lastSeen']['_seconds'] != null) {
        // Firestore Timestamp formatı
        try {
          final seconds = json['lastSeen']['_seconds'] as int;
          lastSeen = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
        } catch (e) {
          lastSeen = null;
        }
      }
    }

    return GroupMember(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      address: json['address'],
      lastSeen: lastSeen,
      isActive: json['isActive'],
      role: MemberRole.values.firstWhere((e) => e.name == json['role']),
      safetyStatus: SafetyStatus.values.firstWhere((e) => e.name == json['safetyStatus']),
      groupLocationId: json['groupLocationId'],
    );
  }
}

class GroupSettings {
  final bool locationSharingEnabled;
  final bool earthquakeAlertsEnabled;
  final bool autoSafetyCheck;
  final int safetyCheckIntervalMinutes;
  final double alertRadius;
  // Deprem kriterleri (sadece grup kurucusu ayarlayabilir)
  final double minMagnitude; // Minimum deprem büyüklüğü
  final double maxDistanceKm; // Maksimum mesafe (km)
  
  const GroupSettings({
    required this.locationSharingEnabled,
    required this.earthquakeAlertsEnabled,
    required this.autoSafetyCheck,
    required this.safetyCheckIntervalMinutes,
    required this.alertRadius,
    this.minMagnitude = 4.0, // Varsayılan: 4.0
    this.maxDistanceKm = 50.0, // Varsayılan: 50 km
  });
  
  Map<String, dynamic> toJson() => {
    'locationSharingEnabled': locationSharingEnabled,
    'earthquakeAlertsEnabled': earthquakeAlertsEnabled,
    'autoSafetyCheck': autoSafetyCheck,
    'safetyCheckIntervalMinutes': safetyCheckIntervalMinutes,
    'alertRadius': alertRadius,
    'minMagnitude': minMagnitude,
    'maxDistanceKm': maxDistanceKm,
  };
  
  factory GroupSettings.fromJson(Map<String, dynamic> json) => GroupSettings(
    locationSharingEnabled: json['locationSharingEnabled'],
    earthquakeAlertsEnabled: json['earthquakeAlertsEnabled'],
    autoSafetyCheck: json['autoSafetyCheck'],
    safetyCheckIntervalMinutes: json['safetyCheckIntervalMinutes'],
    alertRadius: json['alertRadius'],
    minMagnitude: (json['minMagnitude'] as num?)?.toDouble() ?? 4.0,
    maxDistanceKm: (json['maxDistanceKm'] as num?)?.toDouble() ?? 50.0,
  );
}

enum MemberRole {
  admin,
  member,
  viewer,
}

enum SafetyStatus {
  safe,
  needHelp,
  unknown,
  offline,
}