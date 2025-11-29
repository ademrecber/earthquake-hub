import '../entities/saved_location.dart';

abstract class MultiLocationRepository {
  Future<List<SavedLocation>> getAllLocations();
  Future<void> saveLocation(SavedLocation location);
  Future<void> updateLocation(SavedLocation location);
  Future<void> deleteLocation(String id);
  Future<void> toggleLocationActive(String id);
  Future<SavedLocation?> getActiveLocation();
  Future<void> setActiveLocation(String id);
}