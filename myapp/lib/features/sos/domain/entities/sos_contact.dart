/// SOS Contact Entity - Acil durum kişisi
/// PROJECT_PLAN.md: Premium Features - SOS & Yardım Sistemi
class SOSContact {
  final String id;
  final String name;
  final String phoneNumber;
  final String? email;
  final SOSContactType type;
  final bool isActive;
  final int priority;
  
  const SOSContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.type,
    required this.isActive,
    required this.priority,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phoneNumber': phoneNumber,
    'email': email,
    'type': type.name,
    'isActive': isActive,
    'priority': priority,
  };
  
  factory SOSContact.fromJson(Map<String, dynamic> json) => SOSContact(
    id: json['id'],
    name: json['name'],
    phoneNumber: json['phoneNumber'],
    email: json['email'],
    type: SOSContactType.values.firstWhere((e) => e.name == json['type']),
    isActive: json['isActive'],
    priority: json['priority'],
  );
}

enum SOSContactType {
  family,
  friend,
  emergency,
  medical,
}