import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserLocationData {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final bool isActive;

  const UserLocationData({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.isActive,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'isActive': isActive,
  };

  factory UserLocationData.fromJson(Map<String, dynamic> json) => UserLocationData(
    id: json['id'],
    name: json['name'],
    latitude: json['latitude'],
    longitude: json['longitude'],
    isActive: json['isActive'] ?? true,
  );
}

class UserLocationService {
  static const String _locationsKey = 'user_locations';

  static Future<List<UserLocationData>> getUserLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final locationsJson = prefs.getStringList(_locationsKey) ?? [];
      
      return locationsJson.map((json) {
        final Map<String, dynamic> data = jsonDecode(json);
        return UserLocationData.fromJson(data);
      }).toList();
    } catch (e) {
      // Konum yükleme hatası
      return [];
    }
  }

  static Future<void> saveUserLocation(UserLocationData location) async {
    try {
      final locations = await getUserLocations();
      
      // Aynı ID varsa güncelle, yoksa ekle
      final existingIndex = locations.indexWhere((l) => l.id == location.id);
      if (existingIndex != -1) {
        locations[existingIndex] = location;
      } else {
        locations.add(location);
      }
      
      await _saveLocations(locations);
    } catch (e) {
      // Konum kaydetme hatası
    }
  }

  static Future<void> removeUserLocation(String locationId) async {
    try {
      final locations = await getUserLocations();
      locations.removeWhere((l) => l.id == locationId);
      await _saveLocations(locations);
    } catch (e) {
      // Konum silme hatası
    }
  }

  static Future<void> _saveLocations(List<UserLocationData> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final locationsJson = locations.map((l) => jsonEncode(l.toJson())).toList();
    await prefs.setStringList(_locationsKey, locationsJson);
  }

  static Future<List<UserLocationData>> getActiveLocations() async {
    final locations = await getUserLocations();
    return locations.where((l) => l.isActive).toList();
  }

  // Varsayılan konum ekle (ilk kurulum için)
  static Future<void> addDefaultLocation() async {
    final locations = await getUserLocations();
    if (locations.isEmpty) {
      // İstanbul varsayılan konum
      await saveUserLocation(const UserLocationData(
        id: 'default_istanbul',
        name: 'İstanbul',
        latitude: 41.0082,
        longitude: 28.9784,
        isActive: true,
      ));
    }
  }
}