import '../entities/earthquake_alert.dart';
import '../entities/alert_criteria.dart';
import '../enums/alert_severity.dart'; // Yeni import

abstract class AlertRepository {
  // Alert Criteria Management
  Future<AlertCriteria> getAlertCriteria();
  Future<void> saveAlertCriteria(AlertCriteria criteria);
  
  // Alert History
  Future<List<EarthquakeAlert>> getAlertHistory({int limit = 50});
  Future<void> saveAlert(EarthquakeAlert alert);
  Future<void> markAlertAsRead(String alertId);
  Future<void> clearAlertHistory();
  
  // Alert Statistics
  Future<int> getUnreadAlertCount();
  Future<Map<AlertSeverity, int>> getAlertCountBySeverity();
  Future<DateTime?> getLastAlertTime();
}
