class SavedLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final LocationType type;
  final bool isActive;
  final DateTime createdAt;

  const SavedLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'type': type.name,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    return SavedLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      type: LocationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => LocationType.custom,
      ),
      isActive: json['isActive'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  SavedLocation copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    LocationType? type,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return SavedLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      type: type ?? this.type,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SavedLocation && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

enum LocationType {
  home,
  work,
  family,
  custom;

  String get displayName {
    switch (this) {
      case LocationType.home:
        return 'Ev';
      case LocationType.work:
        return 'İş';
      case LocationType.family:
        return 'Aile';
      case LocationType.custom:
        return 'Özel';
    }
  }

  String get displayNameEn {
    switch (this) {
      case LocationType.home:
        return 'Home';
      case LocationType.work:
        return 'Work';
      case LocationType.family:
        return 'Family';
      case LocationType.custom:
        return 'Custom';
    }
  }
}