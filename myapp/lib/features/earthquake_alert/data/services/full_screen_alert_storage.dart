import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/earthquake_alert.dart';

class FullScreenAlertStorage {
  static const String _pendingAlertsKey = 'pending_full_screen_alerts';

  static Future<void> addAlert(EarthquakeAlert alert) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getStringList(_pendingAlertsKey) ?? [];
      final updated = <String>[];

      for (final item in existing) {
        try {
          final data = json.decode(item) as Map<String, dynamic>;
          if (data['id'] == alert.id) {
            continue;
          }
          updated.add(item);
        } catch (_) {
          // Ignore malformed entries
        }
      }

      updated.add(json.encode(alert.toJson()));
      await prefs.setStringList(_pendingAlertsKey, updated);
    } catch (_) {
      // Ignore storage errors
    }
  }

  static Future<void> removeAlert(String alertId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getStringList(_pendingAlertsKey) ?? [];
      final updated = <String>[];

      for (final item in existing) {
        try {
          final data = json.decode(item) as Map<String, dynamic>;
          if (data['id'] != alertId) {
            updated.add(item);
          }
        } catch (_) {
          // Ignore malformed entries but keep them to avoid losing data unexpectedly
          updated.add(item);
        }
      }

      await prefs.setStringList(_pendingAlertsKey, updated);
    } catch (_) {
      // Ignore storage errors
    }
  }

  static Future<List<EarthquakeAlert>> loadAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_pendingAlertsKey) ?? [];
      final alerts = <EarthquakeAlert>[];

      for (final item in stored) {
        try {
          final data = json.decode(item) as Map<String, dynamic>;
          alerts.add(EarthquakeAlert.fromJson(data));
        } catch (_) {
          // Skip malformed entries
        }
      }

      return alerts;
    } catch (_) {
      return [];
    }
  }
}


