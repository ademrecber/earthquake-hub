/// API Configuration
/// 
/// Google Places API key for safe areas search
class ApiConfig {
  // Google Places API Key
  // TODO: Move to environment variables or secure storage for production
  static const String googlePlacesApiKey = 'AIzaSyB7VuMyqhrF9wSHbBnJTvViSFyASJQ-asw';
  
  // Google Places API Base URL
  static const String googlePlacesBaseUrl = 'https://maps.googleapis.com/maps/api/place';
  
  // OpenStreetMap Overpass API Base URL
  static const String overpassApiBaseUrl = 'https://overpass-api.de/api/interpreter';
  
  // Maximum radius for safe area search (meters)
  static const int maxSearchRadiusMeters = 5000; // 5 km
  
  // Maximum number of results per source
  static const int maxResultsPerSource = 20;
}

