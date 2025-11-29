import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../../earthquake/data/models/earthquake_model.dart';

class EarthquakeHistoryService {
  static const String _historyKey = 'earthquake_history';
  static const String _lastProcessedKey = 'last_processed_earthquake';
  
  static EarthquakeHistoryService? _instance;
  static EarthquakeHistoryService get instance => _instance ??= EarthquakeHistoryService._();
  
  EarthquakeHistoryService._();

  /// Save earthquakes to history (avoid duplicates)
  Future<void> saveEarthquakesToHistory(List<EarthquakeEntity> earthquakes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingHistory = await getEarthquakeHistory();
      
      // Create a set of existing earthquake IDs for fast lookup
      final existingIds = existingHistory.map((e) => e.id).toSet();
      
      // Filter out duplicates
      final newEarthquakes = earthquakes.where((eq) => !existingIds.contains(eq.id)).toList();
      
      if (newEarthquakes.isEmpty) return;
      
      // Add new earthquakes to the beginning
      final updatedHistory = [...newEarthquakes, ...existingHistory];
      
      // Keep only last 500 earthquakes
      final limitedHistory = updatedHistory.take(500).toList();
      
      // Save to SharedPreferences
      final historyJson = limitedHistory.map((eq) => _earthquakeToJson(eq)).toList();
      await prefs.setString(_historyKey, json.encode(historyJson));
      
    } catch (e) {
      // Error saving earthquake history
    }
  }

  /// Get earthquake history
  Future<List<EarthquakeEntity>> getEarthquakeHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_historyKey) ?? '[]';
      final historyList = List<Map<String, dynamic>>.from(json.decode(historyJson));
      
      return historyList.map((json) => _earthquakeFromJson(json)).toList();
    } catch (e) {
      // Error getting earthquake history
      return [];
    }
  }

  /// Mark earthquake as processed to avoid duplicate alerts
  Future<void> markEarthquakeAsProcessed(String earthquakeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final processedIds = await getProcessedEarthquakeIds();
      
      if (!processedIds.contains(earthquakeId)) {
        processedIds.add(earthquakeId);
        
        // Keep only last 1000 processed IDs
        if (processedIds.length > 1000) {
          processedIds.removeRange(0, processedIds.length - 1000);
        }
        
        await prefs.setString(_lastProcessedKey, json.encode(processedIds));
      }
    } catch (e) {
      // Error marking earthquake as processed
    }
  }

  /// Get processed earthquake IDs
  Future<List<String>> getProcessedEarthquakeIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final processedJson = prefs.getString(_lastProcessedKey) ?? '[]';
      return List<String>.from(json.decode(processedJson));
    } catch (e) {
      // Error getting processed earthquake IDs
      return [];
    }
  }

  /// Check if earthquake was already processed
  Future<bool> isEarthquakeProcessed(String earthquakeId) async {
    final processedIds = await getProcessedEarthquakeIds();
    return processedIds.contains(earthquakeId);
  }

  /// Clear old history (keep only recent)
  Future<void> clearOldHistory({int keepDays = 30}) async {
    try {
      final history = await getEarthquakeHistory();
      final cutoffDate = DateTime.now().subtract(Duration(days: keepDays));
      
      final recentHistory = history.where((eq) => eq.dateTime.isAfter(cutoffDate)).toList();
      
      final prefs = await SharedPreferences.getInstance();
      final historyJson = recentHistory.map((eq) => _earthquakeToJson(eq)).toList();
      await prefs.setString(_historyKey, json.encode(historyJson));
      
    } catch (e) {
      // Error clearing old history
    }
  }

  /// Get recent earthquakes (last N hours)
  Future<List<EarthquakeEntity>> getRecentEarthquakes({int hours = 24}) async {
    try {
      final history = await getEarthquakeHistory();
      final cutoffDate = DateTime.now().subtract(Duration(hours: hours));
      
      return history.where((eq) => eq.dateTime.isAfter(cutoffDate)).toList();
    } catch (e) {
      // Error getting recent earthquakes
      return [];
    }
  }

  /// Convert EarthquakeEntity to JSON
  Map<String, dynamic> _earthquakeToJson(EarthquakeEntity earthquake) {
    return {
      'id': earthquake.id,
      'magnitude': earthquake.magnitude,
      'location': earthquake.location,
      'dateTime': earthquake.dateTime.toIso8601String(),
      'latitude': earthquake.latitude,
      'longitude': earthquake.longitude,
      'depth': earthquake.depth,
      'source': earthquake.source,
      'distance': earthquake.distance,
    };
  }

  /// Convert JSON to EarthquakeEntity
  EarthquakeEntity _earthquakeFromJson(Map<String, dynamic> json) {
    return EarthquakeModel(
      id: json['id'] ?? '',
      magnitude: (json['magnitude'] ?? 0.0).toDouble(),
      location: json['location'] ?? '',
      dateTime: DateTime.parse(json['dateTime'] ?? DateTime.now().toIso8601String()),
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      depth: (json['depth'] ?? 0.0).toDouble(),
      source: json['source'] ?? '',
      distance: json['distance']?.toDouble(),
    );
  }
}