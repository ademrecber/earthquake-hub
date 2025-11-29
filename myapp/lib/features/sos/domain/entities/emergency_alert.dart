/// Emergency Alert Entity - Acil durum uyarısı
/// PROJECT_PLAN.md: Premium Features - SOS & Yardım Sistemi
class EmergencyAlert {
  final String id;
  final String userId;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final String? address;
  final EmergencyType type;
  final String? message;
  final EmergencyStatus status;
  final List<String> notifiedContacts;
  
  const EmergencyAlert({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.type,
    this.message,
    required this.status,
    required this.notifiedContacts,
  });
  
  String get locationText => address ?? '$latitude, $longitude';
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'timestamp': timestamp.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'type': type.name,
    'message': message,
    'status': status.name,
    'notifiedContacts': notifiedContacts,
  };
}

enum EmergencyType {
  earthquake,
  medical,
  fire,
  accident,
  general,
}

enum EmergencyStatus {
  active,
  resolved,
  cancelled,
}