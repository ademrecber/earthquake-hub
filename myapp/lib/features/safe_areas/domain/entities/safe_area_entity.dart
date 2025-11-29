/// Safe Area Entity
/// 
/// Represents a safe area (emergency shelter, park, hospital, etc.)
/// that can be used during earthquakes or emergencies.
class SafeAreaEntity {
  final String id;
  final String name;
  final String type; // park, hospital, school, stadium, square, emergency_shelter
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final int? capacity; // Optional capacity (people)
  final bool isOpen24h;
  final String? source; // google_places, openstreetmap, afad
  final String? phoneNumber;
  final String? website;
  final double? rating; // Google Places rating (0-5)

  const SafeAreaEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    this.capacity,
    this.isOpen24h = true,
    this.source,
    this.phoneNumber,
    this.website,
    this.rating,
  });

  /// Distance text representation
  String get distanceText {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).toInt()} m';
    } else {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
  }

  /// Type icon emoji
  String get typeIcon {
    switch (type) {
      case 'park':
        return '🏞️';
      case 'cemetery':
        return '🪦';
      case 'hospital':
        return '🏥';
      case 'school':
        return '🏫';
      case 'stadium':
        return '🏟️';
      case 'square':
        return '🏛️';
      case 'emergency_shelter':
        return '🛡️';
      default:
        return '📍';
    }
  }

  /// Type display name in Turkish
  String get typeDisplayName {
    switch (type) {
      case 'park':
        return 'Park';
      case 'cemetery':
        return 'Mezarlık';
      case 'hospital':
        return 'Hastane';
      case 'school':
        return 'Okul';
      case 'stadium':
        return 'Stadyum';
      case 'square':
        return 'Meydan';
      case 'emergency_shelter':
        return 'Acil Toplanma Alanı';
      default:
        return 'Güvenli Alan';
    }
  }

  /// Copy with method for immutability
  SafeAreaEntity copyWith({
    String? id,
    String? name,
    String? type,
    String? address,
    double? latitude,
    double? longitude,
    double? distanceKm,
    int? capacity,
    bool? isOpen24h,
    String? source,
    String? phoneNumber,
    String? website,
    double? rating,
  }) {
    return SafeAreaEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      capacity: capacity ?? this.capacity,
      isOpen24h: isOpen24h ?? this.isOpen24h,
      source: source ?? this.source,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      website: website ?? this.website,
      rating: rating ?? this.rating,
    );
  }
}

