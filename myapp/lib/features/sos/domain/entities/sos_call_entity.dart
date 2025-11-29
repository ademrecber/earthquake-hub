/// SOS çağrısı entity
class SosCallEntity {
  final String id;
  final String userId;
  final String userName;
  final String phone;
  final String? message;
  final SosLocation location;
  final SosStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> helpAcceptedBy; // Yardım edenler (sadece sayı gösterilir)
  final List<String> helpConfirmedBy; // Yardımı onaylayanlar (sadece sayı gösterilir)
  final bool isPremium;
  final DateTime? expiresAt; // 2 saat sonra otomatik sonlandırma

  SosCallEntity({
    required this.id,
    required this.userId,
    required this.userName,
    required this.phone,
    this.message,
    required this.location,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.helpAcceptedBy,
    required this.helpConfirmedBy,
    required this.isPremium,
    this.expiresAt,
  });

  SosCallEntity copyWith({
    String? id,
    String? userId,
    String? userName,
    String? phone,
    String? message,
    SosLocation? location,
    SosStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? helpAcceptedBy,
    List<String>? helpConfirmedBy,
    bool? isPremium,
    DateTime? expiresAt,
  }) {
    return SosCallEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      phone: phone ?? this.phone,
      message: message ?? this.message,
      location: location ?? this.location,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      helpAcceptedBy: helpAcceptedBy ?? this.helpAcceptedBy,
      helpConfirmedBy: helpConfirmedBy ?? this.helpConfirmedBy,
      isPremium: isPremium ?? this.isPremium,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'phone': phone,
        'message': message,
        'location': location.toJson(),
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'helpAcceptedBy': helpAcceptedBy,
        'helpConfirmedBy': helpConfirmedBy,
        'isPremium': isPremium,
        'expiresAt': expiresAt?.toIso8601String(),
      };

  factory SosCallEntity.fromJson(Map<String, dynamic> json) => SosCallEntity(
        id: json['id'] ?? '',
        userId: json['userId'] ?? '',
        userName: json['userName'] ?? '',
        phone: json['phone'] ?? '',
        message: json['message'],
        location: SosLocation.fromJson(
          Map<String, dynamic>.from(json['location'] as Map),
        ),
        status: SosStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => SosStatus.active,
        ),
        createdAt: DateTime.parse(json['createdAt']),
        updatedAt: DateTime.parse(json['updatedAt']),
        helpAcceptedBy: List<String>.from(json['helpAcceptedBy'] ?? []),
        helpConfirmedBy: List<String>.from(json['helpConfirmedBy'] ?? []),
        isPremium: json['isPremium'] ?? false,
        expiresAt: json['expiresAt'] != null
            ? DateTime.parse(json['expiresAt'])
            : null,
      );
}

/// SOS konum bilgisi
class SosLocation {
  final double latitude;
  final double longitude;

  SosLocation({
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
      };

  factory SosLocation.fromJson(Map<String, dynamic> json) => SosLocation(
        latitude: (json['latitude'] ?? 0.0).toDouble(),
        longitude: (json['longitude'] ?? 0.0).toDouble(),
      );
}

/// SOS durumu
enum SosStatus {
  active, // Yardım istiyor
  helpComing, // Yardım geliyor
  completed, // Yardım alındı
  cancelled, // İptal edildi
}

extension SosStatusExtension on SosStatus {
  String get displayName {
    switch (this) {
      case SosStatus.active:
        return 'Yardım İstiyor';
      case SosStatus.helpComing:
        return 'Yardım Geliyor';
      case SosStatus.completed:
        return 'Yardım Alındı';
      case SosStatus.cancelled:
        return 'İptal Edildi';
    }
  }
}

