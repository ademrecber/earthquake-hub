import 'family_group.dart';

/// Safety Status Record Entity - Güvenlik durumu kayıtları (10 günlük)
/// PROJECT_PLAN.md: Premium Features - Güvenlik Durumu Sistemi
class SafetyStatusRecord {
  final String id;
  final String groupId;
  final String memberId;
  final String memberName;
  final SafetyStatus status; // safe, needHelp
  final DateTime reportedAt;
  final double? latitude; // Durum bildirildiğinde konum (opsiyonel)
  final double? longitude;
  final String? address;
  final String? earthquakeId; // İlgili deprem ID'si (varsa)

  const SafetyStatusRecord({
    required this.id,
    required this.groupId,
    required this.memberId,
    required this.memberName,
    required this.status,
    required this.reportedAt,
    this.latitude,
    this.longitude,
    this.address,
    this.earthquakeId,
  });

  /// Kayıt 10 günden eski mi? (otomatik silme için)
  bool get isExpired {
    return DateTime.now().difference(reportedAt).inDays > 10;
  }

  /// Kayıt geçerli mi? (10 gün içinde)
  bool get isValid => !isExpired;

  Map<String, dynamic> toJson() => {
    'id': id,
    'groupId': groupId,
    'memberId': memberId,
    'memberName': memberName,
    'status': status.name,
    'reportedAt': reportedAt.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'earthquakeId': earthquakeId,
  };

  factory SafetyStatusRecord.fromJson(Map<String, dynamic> json) => SafetyStatusRecord(
    id: json['id'],
    groupId: json['groupId'],
    memberId: json['memberId'],
    memberName: json['memberName'],
    status: SafetyStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => SafetyStatus.unknown,
    ),
    reportedAt: DateTime.parse(json['reportedAt']),
    latitude: json['latitude'],
    longitude: json['longitude'],
    address: json['address'],
    earthquakeId: json['earthquakeId'],
  );
}

