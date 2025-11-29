class PersistentEarthquakeMonitor {
  static PersistentEarthquakeMonitor? _instance;
  static PersistentEarthquakeMonitor get instance =>
      _instance ??= PersistentEarthquakeMonitor._();

  PersistentEarthquakeMonitor._();

  static const String lastCheckKey = 'persistent_last_check';
  static const String alertCriteriaKey = 'alert_criteria';

  Future<void> initialize() async {}

  Future<void> startMonitoring() async {}

  Future<void> stopMonitoring() async {}

  bool get isRunning => false;
}
