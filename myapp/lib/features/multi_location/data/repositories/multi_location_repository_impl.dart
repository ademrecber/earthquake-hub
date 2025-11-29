import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/saved_location.dart';
import '../../domain/repositories/multi_location_repository.dart';

class MultiLocationRepositoryImpl implements MultiLocationRepository {
  static const String _locationsKey = 'saved_locations';
  static const String _activeLocationKey = 'active_location_id';

  @override
  Future<List<SavedLocation>> getAllLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final locationsJson = prefs.getString(_locationsKey);
      
      if (locationsJson == null) return [];
      
      final List<dynamic> locationsList = json.decode(locationsJson);
      return locationsList
          .map((json) => SavedLocation.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> saveLocation(SavedLocation location) async {
    try {
      final locations = await getAllLocations();
      locations.add(location);
      await _saveLocationsList(locations);
    } catch (e) {
      throw Exception('Failed to save location: $e');
    }
  }

  @override
  Future<void> updateLocation(SavedLocation location) async {
    try {
      final locations = await getAllLocations();
      final index = locations.indexWhere((l) => l.id == location.id);
      
      if (index != -1) {
        locations[index] = location;
        await _saveLocationsList(locations);
      }
    } catch (e) {
      throw Exception('Failed to update location: $e');
    }
  }

  @override
  Future<void> deleteLocation(String id) async {
    try {
      final locations = await getAllLocations();
      locations.removeWhere((l) => l.id == id);
      await _saveLocationsList(locations);
      
      // If deleted location was active, clear active location
      final activeId = await _getActiveLocationId();
      if (activeId == id) {
        await _clearActiveLocation();
      }
    } catch (e) {
      throw Exception('Failed to delete location: $e');
    }
  }

  @override
  Future<void> toggleLocationActive(String id) async {
    try {
      final locations = await getAllLocations();
      final index = locations.indexWhere((l) => l.id == id);
      
      if (index != -1) {
        final location = locations[index];
        locations[index] = location.copyWith(isActive: !location.isActive);
        await _saveLocationsList(locations);
      }
    } catch (e) {
      throw Exception('Failed to toggle location: $e');
    }
  }

  @override
  Future<SavedLocation?> getActiveLocation() async {
    try {
      final activeId = await _getActiveLocationId();
      if (activeId == null) return null;
      
      final locations = await getAllLocations();
      return locations.where((l) => l.id == activeId).firstOrNull;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> setActiveLocation(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeLocationKey, id);
    } catch (e) {
      throw Exception('Failed to set active location: $e');
    }
  }

  Future<void> _saveLocationsList(List<SavedLocation> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final locationsJson = json.encode(locations.map((l) => l.toJson()).toList());
    await prefs.setString(_locationsKey, locationsJson);
  }

  Future<String?> _getActiveLocationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeLocationKey);
  }

  Future<void> _clearActiveLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeLocationKey);
  }
}