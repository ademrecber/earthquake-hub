class AppConstants {
  static const String appName = 'Earthquake Hub';
  static const String appVersion = '1.0.0';
  
  // API URLs
  static const String afadApiUrl = 'https://deprem.afad.gov.tr/apiv2/event/filter';
  static const String usgsApiUrl = 'https://earthquake.usgs.gov/fdsnws/event/1/query';
  
  // Premium
  static const String premiumProductId = 'earthquake_hub_premium';
  static const double premiumPrice = 10.0; // 10 TL
  
  // Notification Settings
  static const String notificationChannelId = 'earthquake_alerts';
  static const String notificationChannelName = 'Earthquake Alerts';
  
  // Default Settings
  static const double defaultMinMagnitude = 4.0;
  static const double defaultMaxDistance = 100.0; // km
}