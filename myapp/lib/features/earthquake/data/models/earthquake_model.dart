import '../../domain/entities/earthquake_entity.dart';
import '../../../../core/utils/time_utils.dart';

class EarthquakeModel extends EarthquakeEntity {
  const EarthquakeModel({
    required super.id,
    required super.magnitude,
    required super.location,
    required super.dateTime,
    required super.latitude,
    required super.longitude,
    required super.depth,
    required super.source,
    super.distance,
  });

  factory EarthquakeModel.fromAfadJson(Map<String, dynamic> json) {
    // AFAD API'sinde magnitude field'ları: mag, magnitude, ml, mw, büyüklük
    double magnitude = 0.0;
    
    // Tüm olası magnitude field'larını dene
    final magFields = ['mag', 'magnitude', 'ml', 'mw', 'büyüklük', 'buyukluk'];
    for (final field in magFields) {
      if (json[field] != null) {
        magnitude = double.tryParse(json[field].toString()) ?? 0.0;
        if (magnitude > 0) break;
      }
    }
    
    // Tarih parsing - merkezi utility kullan
    DateTime dateTime = DateTime.now().toUtc();
    final dateFields = ['date', 'time', 'datetime', 'tarih', 'zaman'];
    for (final field in dateFields) {
      if (json[field] != null) {
        dateTime = TimeUtils.parseApiDateTime(json[field].toString());
        break;
      }
    }
    
    return EarthquakeModel(
      id: json['eventID']?.toString() ?? json['id']?.toString() ?? json['depremId']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      magnitude: magnitude,
      location: json['location']?.toString() ?? json['place']?.toString() ?? json['yer']?.toString() ?? json['lokasyon']?.toString() ?? 'Bilinmeyen Konum',
      dateTime: dateTime,
      latitude: double.tryParse(json['latitude']?.toString() ?? json['lat']?.toString() ?? json['enlem']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? json['lng']?.toString() ?? json['lon']?.toString() ?? json['boylam']?.toString() ?? '0') ?? 0.0,
      depth: double.tryParse(json['depth']?.toString() ?? json['derinlik']?.toString() ?? '0') ?? 0.0,
      source: 'AFAD',
    );
  }

  factory EarthquakeModel.fromUsgsJson(Map<String, dynamic> json) {
    final properties = json['properties'] ?? {};
    final geometry = json['geometry'] ?? {};
    final coordinates = geometry['coordinates'] ?? [];
    
    return EarthquakeModel(
      id: json['id']?.toString() ?? '',
      magnitude: double.tryParse(properties['mag']?.toString() ?? '0') ?? 0.0,
      location: properties['place']?.toString() ?? '',
      dateTime: TimeUtils.parseTimestamp(properties['time']),
      latitude: double.tryParse(coordinates.length > 1 ? coordinates[1]?.toString() ?? '0' : '0') ?? 0.0,
      longitude: double.tryParse(coordinates.isNotEmpty ? coordinates[0]?.toString() ?? '0' : '0') ?? 0.0,
      depth: double.tryParse(coordinates.length > 2 ? coordinates[2]?.toString() ?? '0' : '0') ?? 0.0,
      source: 'USGS',
    );
  }

  /// EMSC API - USGS ile aynı GeoJSON formatını kullanır
  factory EarthquakeModel.fromEmscJson(Map<String, dynamic> json) {
    final properties = json['properties'] ?? {};
    final geometry = json['geometry'] ?? {};
    final coordinates = geometry['coordinates'] ?? [];
    
    // EMSC API'sinde location bilgisi farklı field'larda olabilir
    final location = properties['flynn_region']?.toString() ?? 
                    properties['title']?.toString() ?? 
                    properties['place']?.toString() ?? 
                    '';
    
    return EarthquakeModel(
      id: json['id']?.toString() ?? '',
      magnitude: double.tryParse(properties['mag']?.toString() ?? '0') ?? 0.0,
      location: location,
      dateTime: TimeUtils.parseTimestamp(properties['time']),
      latitude: double.tryParse(coordinates.length > 1 ? coordinates[1]?.toString() ?? '0' : '0') ?? 0.0,
      longitude: double.tryParse(coordinates.isNotEmpty ? coordinates[0]?.toString() ?? '0' : '0') ?? 0.0,
      depth: double.tryParse(coordinates.length > 2 ? coordinates[2]?.toString() ?? '0' : '0') ?? 0.0,
      source: 'EMSC',
    );
  }

  /// Entity'den Model'e çevir (Firestore kaldırıldı, API'den gelen entity'ler için)
  factory EarthquakeModel.fromEntity(EarthquakeEntity entity) {
    return EarthquakeModel(
      id: entity.id,
      magnitude: entity.magnitude,
      location: entity.location,
      dateTime: entity.dateTime,
      latitude: entity.latitude,
      longitude: entity.longitude,
      depth: entity.depth,
      source: entity.source,
      distance: entity.distance,
    );
  }

  EarthquakeModel copyWith({
    String? id,
    double? magnitude,
    String? location,
    DateTime? dateTime,
    double? latitude,
    double? longitude,
    double? depth,
    String? source,
    double? distance,
  }) {
    return EarthquakeModel(
      id: id ?? this.id,
      magnitude: magnitude ?? this.magnitude,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      depth: depth ?? this.depth,
      source: source ?? this.source,
      distance: distance ?? this.distance,
    );
  }
}