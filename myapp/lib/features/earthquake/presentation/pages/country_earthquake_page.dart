import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../earthquake_filter/domain/entities/country_entity.dart';
import '../../../earthquake_filter/domain/entities/earthquake_filter_entity.dart';
import '../../../earthquake_filter/data/services/filter_storage_service.dart';
import '../../../earthquake_filter/presentation/widgets/advanced_filter_dialog.dart';
import '../../earthquake_injection.dart';
import '../bloc/earthquake_bloc.dart';
import '../widgets/country_earthquake_header.dart';
import '../widgets/modern_earthquake_app_bar.dart';
import '../widgets/earthquake_results_panel.dart';
import '../widgets/earthquake_list_item.dart';

class CountryEarthquakePage extends StatelessWidget {
  final String countryCode;

  const CountryEarthquakePage({
    super.key,
    required this.countryCode,
  });

  @override
  Widget build(BuildContext context) {
    return CountryEarthquakeView(countryCode: countryCode);
  }
}

class CountryEarthquakeView extends StatefulWidget {
  final String countryCode;

  const CountryEarthquakeView({
    super.key,
    required this.countryCode,
  });

  @override
  State<CountryEarthquakeView> createState() => _CountryEarthquakeViewState();
}

class _CountryEarthquakeViewState extends State<CountryEarthquakeView>
    with WidgetsBindingObserver {
  double minMagnitude = 2.0;
  DateTime? _lastRefresh;
  Timer? _refreshTimer;
  late EarthquakeBloc _earthquakeBloc;

  EarthquakeFilterEntity? _currentFilter;
  bool _filterLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // BLoC'ı service locator'dan al (modüler yapı)
    _earthquakeBloc = earthquakeLocator<EarthquakeBloc>();

    _initializeFilter();
    _startAutoRefresh();

    // İlk yüklemeyi yap
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEarthquakes();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _earthquakeBloc.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Uygulama geri geldiğinde sadece bir kez yükle
      _loadEarthquakes();
      setState(() => _lastRefresh = DateTime.now());
    }
  }

  void _startAutoRefresh() {
    // Otomatik güncelleme tamamen kapatıldı
  }

  void _initializeFilter() {
    _currentFilter = EarthquakeFilterEntity(
      radiusKm: 100,
      magnitudeRange: const MagnitudeRange(min: 2.0, max: 10.0),
      depthRange: const DepthRange(min: 0, max: 700),
      timeRange:
          const TimeRange(duration: Duration(days: 7), label: 'Son 1 Hafta'),
      selectedNetworks: const ['AFAD', 'USGS'],
      selectedCountries: [_getCountryEntity()],
      showOnlyFelt: false,
      showOnlySignificant: false,
    );
    _loadSavedFilter();
  }

  Future<void> _loadSavedFilter() async {
    if (_filterLoaded) return;

    try {
      final filter = await FilterStorageService.loadFilter();
      if (mounted) {
        setState(() {
          // Sadece ülke filtresi koru, magnitude değiştirme
          _currentFilter = EarthquakeFilterEntity(
            radiusKm: filter.radiusKm,
            magnitudeRange: MagnitudeRange(min: minMagnitude, max: 10.0),
            depthRange: filter.depthRange,
            timeRange: filter.timeRange,
            selectedNetworks: filter.selectedNetworks,
            selectedCountries: [_getCountryEntity()],
            showOnlyFelt: filter.showOnlyFelt,
            showOnlySignificant: filter.showOnlySignificant,
          );
          _filterLoaded = true;
          // Filter loaded, keeping magnitude
        });
      }
    } catch (e) {
      _filterLoaded = true;
      // Failed to load filter
    }
  }

  CountryEntity _getCountryEntity() {
    try {
      return CountryEntity.getDefaultCountries()
          .firstWhere((c) => c.code == widget.countryCode);
    } catch (e) {
      // Bilinmeyen ülke kodu için varsayılan değer
      return CountryEntity(
        code: widget.countryCode,
        nameEn: widget.countryCode,
        nameTr: widget.countryCode,
        isSelected: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _earthquakeBloc,
      child: Scaffold(
        appBar: ModernEarthquakeAppBar(
          country: _getCountryEntity(),
          onFilterPressed: () => _showAdvancedFilters(context),
          onRefreshPressed: _handleRefresh,
        ),
        body: Column(
          children: [
            Flexible(
              flex: 0,
              child: CountryEarthquakeHeader(
                currentFilter: _currentFilter,
                lastRefresh: _lastRefresh,
                minMagnitude: minMagnitude,
                onMagnitudeChanged: _handleMagnitudeChange,
              ),
            ),
            Expanded(
              child: _buildEarthquakeContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text('Hata: $message', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadEarthquakes,
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Deprem verisi bulunamadı'),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Text('Depremler yükleniyorr...'),
    );
  }

  Widget _buildEarthquakeList(List earthquakes) {
    return Column(
      children: [
        if (_currentFilter != null)
          EarthquakeResultsPanel(
            earthquakeCount: earthquakes.length,
            currentFilter: _currentFilter!,
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _handleRefresh(),
            child: ListView.builder(
              itemCount: earthquakes.length,
              itemBuilder: (context, index) => EarthquakeListItem(
                earthquake: earthquakes[index],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _handleRefresh() {
    _loadEarthquakes();
    setState(() => _lastRefresh = DateTime.now());
  }

  void _handleMagnitudeChange(double magnitude) {
    // Magnitude changed
    setState(() {
      minMagnitude = magnitude;
      if (_currentFilter != null) {
        _currentFilter = _currentFilter!.copyWith(
          magnitudeRange: MagnitudeRange(min: magnitude, max: 10.0),
        );
      }
    });
    _loadEarthquakes();
  }

  Widget _buildEarthquakeContent() {
    return BlocBuilder<EarthquakeBloc, EarthquakeState>(
      builder: (context, state) {
        if (state is EarthquakeLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
        if (state is EarthquakeError) {
          return _buildErrorView(state.message);
        }
        if (state is EarthquakeLoaded) {
          return state.earthquakes.isEmpty
              ? _buildEmptyView()
              : _buildEarthquakeList(state.earthquakes);
        }
        return _buildLoadingView();
      },
    );
  }

  void _loadEarthquakes() {
    final networks = _currentFilter?.selectedNetworks;
    final magnitude = _currentFilter?.magnitudeRange.min ?? minMagnitude;
    // Loading earthquakes
    _earthquakeBloc.add(LoadEarthquakes(
      minMagnitude: magnitude,
      country: widget.countryCode,
      networks: networks,
    ));
  }



  void _showAdvancedFilters(BuildContext context) async {
    final savedFilter = await FilterStorageService.loadFilter();

    if (!mounted) return;

    showDialog(
      context: this.context,
      builder: (dialogContext) => AdvancedFilterDialog(
        currentFilter: savedFilter,
        onApplyFilter: (filter) {
          setState(() {
            _currentFilter = filter.copyWith(
              selectedCountries: [_getCountryEntity()],
            );
            minMagnitude = filter.magnitudeRange.min;
          });
          FilterStorageService.saveFilter(filter);
          _loadEarthquakes();
        },
      ),
    );
  }
}
