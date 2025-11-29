import '../../../earthquake_filter/domain/entities/country_entity.dart';

class EarthquakeFilterEntity {
  final String? selectedRegion;
  final double radiusKm;
  final MagnitudeRange magnitudeRange;
  final DepthRange depthRange;
  final TimeRange timeRange;
  final List<String> selectedNetworks;
  final List<CountryEntity> selectedCountries;
  final bool showOnlyFelt;
  final bool showOnlySignificant;

  const EarthquakeFilterEntity({
    this.selectedRegion,
    required this.radiusKm,
    required this.magnitudeRange,
    required this.depthRange,
    required this.timeRange,
    required this.selectedNetworks,
    this.selectedCountries = const [],
    required this.showOnlyFelt,
    required this.showOnlySignificant,
  });

  EarthquakeFilterEntity copyWith({
    String? selectedRegion,
    double? radiusKm,
    MagnitudeRange? magnitudeRange,
    DepthRange? depthRange,
    TimeRange? timeRange,
    List<String>? selectedNetworks,
    List<CountryEntity>? selectedCountries,
    bool? showOnlyFelt,
    bool? showOnlySignificant,
  }) {
    return EarthquakeFilterEntity(
      selectedRegion: selectedRegion ?? this.selectedRegion,
      radiusKm: radiusKm ?? this.radiusKm,
      magnitudeRange: magnitudeRange ?? this.magnitudeRange,
      depthRange: depthRange ?? this.depthRange,
      timeRange: timeRange ?? this.timeRange,
      selectedNetworks: selectedNetworks ?? this.selectedNetworks,
      selectedCountries: selectedCountries ?? this.selectedCountries,
      showOnlyFelt: showOnlyFelt ?? this.showOnlyFelt,
      showOnlySignificant: showOnlySignificant ?? this.showOnlySignificant,
    );
  }
}

class MagnitudeRange {
  final double min;
  final double max;

  const MagnitudeRange({required this.min, required this.max});

  static const List<MagnitudeRange> predefinedRanges = [
    MagnitudeRange(min: 0.0, max: 1.0),
    MagnitudeRange(min: 1.0, max: 2.0),
    MagnitudeRange(min: 2.0, max: 3.0),
    MagnitudeRange(min: 3.0, max: 4.0),
    MagnitudeRange(min: 4.0, max: 5.0),
    MagnitudeRange(min: 5.0, max: 6.0),
    MagnitudeRange(min: 6.0, max: 7.0),
    MagnitudeRange(min: 7.0, max: 10.0),
  ];
}

class DepthRange {
  final double min;
  final double max;

  const DepthRange({required this.min, required this.max});

  static const List<DepthRange> predefinedRanges = [
    DepthRange(min: 0, max: 10),    // Yüzeysel
    DepthRange(min: 10, max: 70),   // Sığ
    DepthRange(min: 70, max: 300),  // Orta
    DepthRange(min: 300, max: 700), // Derin
  ];
}

class TimeRange {
  final Duration duration;
  final String label;

  const TimeRange({required this.duration, required this.label});

  static const List<TimeRange> predefinedRanges = [
    TimeRange(duration: Duration(hours: 1), label: 'Son 1 Saat'),
    TimeRange(duration: Duration(hours: 6), label: 'Son 6 Saat'),
    TimeRange(duration: Duration(hours: 24), label: 'Son 24 Saat'),
    TimeRange(duration: Duration(days: 7), label: 'Son 1 Hafta'),
    TimeRange(duration: Duration(days: 30), label: 'Son 1 Ay'),
  ];
}

class EarthquakeNetwork {
  final String code;
  final String name;
  final String country;

  const EarthquakeNetwork({
    required this.code,
    required this.name,
    required this.country,
  });

  static const List<EarthquakeNetwork> availableNetworks = [
    EarthquakeNetwork(code: 'AFAD', name: 'AFAD Türkiye', country: 'TR'),
    EarthquakeNetwork(code: 'USGS', name: 'USGS Global', country: 'US'),
    EarthquakeNetwork(code: 'EMSC', name: 'EMSC Avrupa', country: 'EU'),
    EarthquakeNetwork(code: 'KOERI', name: 'Kandilli', country: 'TR'),
  ];
}