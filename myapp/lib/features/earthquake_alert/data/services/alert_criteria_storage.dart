import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/alert_criteria.dart';
import 'alert_subscription_sync_service.dart';

/// Central helper to load/save alert criteria from SharedPreferences.
class AlertCriteriaStorage {
  AlertCriteriaStorage._();

  static const _criteriaKey = 'alert_criteria';

  static Future<AlertCriteria> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final criteriaJson = prefs.getString(_criteriaKey);
      if (criteriaJson != null) {
        return AlertCriteria.fromJson(json.decode(criteriaJson));
      }
      return _loadLegacyCriteria(prefs);
    } catch (_) {
      return AlertCriteria.defaultCriteria;
    }
  }

  static Future<void> save(AlertCriteria criteria) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_criteriaKey, json.encode(criteria.toJson()));
      
      // CRITICAL: Kriterler değiştiğinde Firebase'e sync et
      // Böylece Firebase Functions yeni kriterlere göre push gönderebilir
      await AlertSubscriptionSyncService.instance.syncFromDevice();
    } catch (_) {
      // Sync hatası - kritik değil, bir sonraki sync'te düzelir
    }
  }

  static AlertCriteria _loadLegacyCriteria(SharedPreferences prefs) {
    return AlertCriteria(
      minMagnitude: prefs.getDouble('alert_magnitude') ?? 4.0,
      maxDistanceKm: prefs.getDouble('alert_distance') ?? 50.0,
      soundEnabled: prefs.getBool('alert_sound') ?? true,
      vibrationEnabled: prefs.getBool('alert_vibration') ?? true,
      pushNotificationEnabled: prefs.getBool('alert_push') ?? true,
      selectedSound: prefs.getString('alert_sound_type') ?? 'emergency_alert',
      monitoredLocationIds: const [],
      isActive: true,
      timeSettings: null,
    );
  }
}

