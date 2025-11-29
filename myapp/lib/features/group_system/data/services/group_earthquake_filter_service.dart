import 'dart:math';
import '../../../earthquake/domain/repositories/earthquake_repository.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/entities/group_earthquake_entity.dart';

/// Group Earthquake Filter Service - Grup deprem filtreleme mantığı
/// Modüler yapı: Business logic ayrı servis, test edilebilir
class GroupEarthquakeFilterService {
  static const double earthRadius = 6371.0; // km
  static const int recentHours = 5; // Son 5 saat

  /// Grup üyelerine göre depremleri filtrele
  static Future<List<GroupEarthquake>> filterGroupEarthquakes({
    required FamilyGroup group,
    required EarthquakeRepository repository,
  }) async {
    // Son 5 saat içindeki depremleri çek
    final fiveHoursAgo = DateTime.now().subtract(Duration(hours: recentHours));
    
    // Tüm depremleri çek (filtreleme sonra yapılacak)
    final allEarthquakes = await repository.getEarthquakes(
      limit: 200, // Daha fazla çek, sonra filtrele
    );

    // Son 5 saat içindeki depremleri filtrele
    final recentEarthquakes = allEarthquakes
        .where((eq) => eq.dateTime.isAfter(fiveHoursAgo))
        .toList();

    // Her üyenin konumuna göre depremleri kontrol et
    final Map<String, GroupEarthquake> earthquakeMap = {};
    
    for (final member in group.members) {
      if (!member.hasLocation) continue;

      for (final earthquake in recentEarthquakes) {
        // Mesafe hesapla
        final distance = calculateDistance(
          member.latitude!,
          member.longitude!,
          earthquake.latitude,
          earthquake.longitude,
        );

        // Grup kriterlerine uyuyor mu kontrol et
        if (earthquake.magnitude >= group.settings.minMagnitude &&
            distance <= group.settings.maxDistanceKm) {
          
          // Deprem zaten map'te var mı?
          if (earthquakeMap.containsKey(earthquake.id)) {
            // Var, üyeyi ekle
            final existing = earthquakeMap[earthquake.id]!;
            if (!existing.affectedMembers.any((m) => m.id == member.id)) {
              final updatedMembers = [...existing.affectedMembers, member];
              final updatedDistances = Map<String, double>.from(
                existing.memberDistances,
              );
              updatedDistances[member.id] = distance;
              
              earthquakeMap[earthquake.id] = GroupEarthquake(
                earthquake: existing.earthquake,
                affectedMembers: updatedMembers,
                memberDistances: updatedDistances,
              );
            }
          } else {
            // Yok, yeni ekle
            earthquakeMap[earthquake.id] = GroupEarthquake(
              earthquake: earthquake,
              affectedMembers: [member],
              memberDistances: {member.id: distance},
            );
          }
        }
      }
    }

    // Listeye çevir ve zamana göre sırala (en yeni önce)
    return earthquakeMap.values.toList()
      ..sort((a, b) => b.earthquake.dateTime.compareTo(a.earthquake.dateTime));
  }

  /// Haversine formülü ile mesafe hesapla (km)
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    
    final c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  static double _toRadians(double degrees) => degrees * (pi / 180);
}

