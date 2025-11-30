import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../models/location_settings_model.dart';

abstract class LocationRemoteDataSource {
  Future<LocationSettingsModel> getCurrentLocation();
  Future<List<String>> searchCities(String query);
  Future<LocationSettingsModel> getCityCoordinates(String cityName);
}

class LocationRemoteDataSourceImpl implements LocationRemoteDataSource {
  @override
  Future<LocationSettingsModel> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied');
    }

    // Timeout ve cancel desteği ile konum al
    // Hot reload sırasında işlem iptal edilebilir
    Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10), // 10 saniye timeout
      ),
    ).timeout(
      const Duration(seconds: 15), // Ekstra timeout güvenliği
      onTimeout: () {
        throw Exception('Location request timed out');
      },
    );

    // Get city name from coordinates
    String? cityName;
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        cityName =
            placemarks.first.locality ?? placemarks.first.administrativeArea;
      }
    } catch (e) {
      // Ignore geocoding errors
    }

    return LocationSettingsModel(
      city: cityName,
      latitude: position.latitude,
      longitude: position.longitude,
      radiusKm: 50.0,
      minMagnitude: 3.0,
      isGpsEnabled: true,
      isNotificationEnabled: true,
      locationSource: 'gps',
    );
  }

  @override
  Future<List<String>> searchCities(String query) async {
    try {
      List<Location> locations = await locationFromAddress(query);
      List<String> cities = [];

      for (Location location in locations) {
        List<Placemark> placemarks = await placemarkFromCoordinates(
            location.latitude, location.longitude);
        if (placemarks.isNotEmpty) {
          String? cityName =
              placemarks.first.locality ?? placemarks.first.administrativeArea;
          if (cityName != null && !cities.contains(cityName)) {
            cities.add(cityName);
          }
        }
      }

      return cities.take(5).toList(); // Limit to 5 results
    } catch (e) {
      return [];
    }
  }

  @override
  Future<LocationSettingsModel> getCityCoordinates(String cityName) async {
    try {
      List<Location> locations = await locationFromAddress(cityName);
      if (locations.isNotEmpty) {
        Location location = locations.first;
        return LocationSettingsModel(
          city: cityName,
          latitude: location.latitude,
          longitude: location.longitude,
          radiusKm: 50.0,
          minMagnitude: 3.0,
          isGpsEnabled: false,
          isNotificationEnabled: true,
          locationSource: 'manual',
        );
      }
      throw Exception('City not found');
    } catch (e) {
      throw Exception('Failed to get city coordinates: $e');
    }
  }
}
