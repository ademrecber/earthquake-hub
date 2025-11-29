import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/earthquake_alert.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/repositories/alert_repository.dart';
import '../../domain/enums/alert_severity.dart';

class AlertRepositoryImpl implements AlertRepository {
  static const String _alertCriteriaKey = 'alert_criteria';
  static const String _alertHistoryKey = 'alert_history';

  @override
  Future<AlertCriteria> getAlertCriteria() async {
    final prefs = await SharedPreferences.getInstance();
    final criteriaJson = prefs.getString(_alertCriteriaKey);
    
    if (criteriaJson != null) {
      return AlertCriteria.fromJson(jsonDecode(criteriaJson));
    }
    
    // Return default criteria
    return AlertCriteria.defaultCriteria;
  }

  @override
  Future<void> saveAlertCriteria(AlertCriteria criteria) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_alertCriteriaKey, jsonEncode(criteria.toJson()));
  }

  @override
  Future<List<EarthquakeAlert>> getAlertHistory({int limit = 50}) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_alertHistoryKey) ?? [];
    
    return historyJson
        .map((json) => EarthquakeAlert.fromJson(jsonDecode(json)))
        .take(limit)
        .toList();
  }

  @override
  Future<void> saveAlert(EarthquakeAlert alert) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_alertHistoryKey) ?? [];
    
    // Add new alert to beginning
    historyJson.insert(0, jsonEncode(alert.toJson()));
    
    // Keep only last 100 alerts
    if (historyJson.length > 100) {
      historyJson.removeRange(100, historyJson.length);
    }
    
    await prefs.setStringList(_alertHistoryKey, historyJson);
  }

  @override
  Future<void> markAlertAsRead(String alertId) async {
    final alerts = await getAlertHistory();
    final updatedAlerts = alerts.map((alert) {
      if (alert.id == alertId) {
        return alert.copyWith(isRead: true);
      }
      return alert;
    }).toList();
    
    final prefs = await SharedPreferences.getInstance();
    final historyJson = updatedAlerts
        .map((alert) => jsonEncode(alert.toJson()))
        .toList();
    
    await prefs.setStringList(_alertHistoryKey, historyJson);
  }

  @override
  Future<void> clearAlertHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_alertHistoryKey);
  }

  @override
  Future<int> getUnreadAlertCount() async {
    final alerts = await getAlertHistory();
    return alerts.where((alert) => !alert.isRead).length;
  }

  @override
  Future<Map<AlertSeverity, int>> getAlertCountBySeverity() async {
    final alerts = await getAlertHistory();
    final counts = <AlertSeverity, int>{};
    
    for (final severity in AlertSeverity.values) {
      counts[severity] = alerts.where((alert) => alert.severity == severity).length;
    }
    
    return counts;
  }

  @override
  Future<DateTime?> getLastAlertTime() async {
    final alerts = await getAlertHistory(limit: 1);
    return alerts.isNotEmpty ? alerts.first.timestamp : null;
  }
}