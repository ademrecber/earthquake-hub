import '../../../earthquake/domain/entities/earthquake_entity.dart';
import 'family_group.dart';

/// Group Earthquake Entity - Grup üyelerine göre filtrelenmiş deprem
/// Modüler yapı: Domain entity, bağımsız ve test edilebilir
class GroupEarthquake {
  final EarthquakeEntity earthquake;
  final List<GroupMember> affectedMembers; // Bu depremden etkilenen üyeler
  final Map<String, double> memberDistances; // Üye ID -> Mesafe (km)

  const GroupEarthquake({
    required this.earthquake,
    required this.affectedMembers,
    required this.memberDistances,
  });

  /// En yakın mesafeyi döndür
  double get closestDistance {
    if (memberDistances.isEmpty) return double.infinity;
    return memberDistances.values.reduce((a, b) => a < b ? a : b);
  }

  /// Etkilenen üye isimlerini virgülle ayrılmış string olarak döndür
  String get affectedMembersNames {
    if (affectedMembers.isEmpty) return '';
    if (affectedMembers.length == 1) return affectedMembers.first.name;
    if (affectedMembers.length == 2) {
      return '${affectedMembers[0].name} ve ${affectedMembers[1].name}';
    }
    return '${affectedMembers[0].name} ve ${affectedMembers.length - 1} kişi';
  }
}

