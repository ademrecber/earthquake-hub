import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/earthquake_filter_entity.dart';
import '../../domain/entities/country_entity.dart';

class FilterStorageService {
  static const String _selectedCountriesKey = 'selected_countries';
  static const String _magnitudeKey = 'filter_magnitude';
  static const String _radiusKey = 'filter_radius';
  static const String _networksKey = 'filter_networks';

  static Future<void> saveSelectedCountries(List<CountryEntity> countries) async {
    final prefs = await SharedPreferences.getInstance();
    final codes = countries.map((c) => c.code).toList();
    await prefs.setStringList(_selectedCountriesKey, codes);
  }

  static Future<List<CountryEntity>> loadSelectedCountries() async {
    final prefs = await SharedPreferences.getInstance();
    final codes = prefs.getStringList(_selectedCountriesKey);
    
    if (codes == null || codes.isEmpty) {
      return CountryEntity.getDefaultCountries().where((c) => c.isSelected).toList();
    }
    
    return CountryEntity.getDefaultCountries()
        .where((c) => codes.contains(c.code))
        .map((c) => c.copyWith(isSelected: true))
        .toList();
  }

  static Future<void> saveFilter(EarthquakeFilterEntity filter) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_magnitudeKey, filter.magnitudeRange.min);
    await prefs.setDouble(_radiusKey, filter.radiusKm);
    await prefs.setStringList(_networksKey, filter.selectedNetworks);
    await saveSelectedCountries(filter.selectedCountries);
  }

  static Future<EarthquakeFilterEntity> loadFilter() async {
    final prefs = await SharedPreferences.getInstance();
    final countries = await loadSelectedCountries();
    
    return EarthquakeFilterEntity(
      radiusKm: prefs.getDouble(_radiusKey) ?? 100,
      magnitudeRange: MagnitudeRange(
        min: prefs.getDouble(_magnitudeKey) ?? 2.0,
        max: 10.0,
      ),
      depthRange: const DepthRange(min: 0, max: 700),
      timeRange: const TimeRange(duration: Duration(days: 7), label: 'Son 1 Hafta'),
      selectedNetworks: prefs.getStringList(_networksKey) ?? ['AFAD', 'USGS'],
      selectedCountries: countries,
      showOnlyFelt: false,
      showOnlySignificant: false,
    );
  }
}