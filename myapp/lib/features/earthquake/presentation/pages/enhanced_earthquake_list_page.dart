import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/earthquake_bloc.dart';
import '../../domain/entities/earthquake_entity.dart';
import '../widgets/earthquake_filter_widget.dart';
import '../widgets/enhanced_earthquake_list_item.dart';
import '../../../../core/utils/app_localizations.dart';

class EnhancedEarthquakeListPage extends StatefulWidget {
  const EnhancedEarthquakeListPage({super.key});

  @override
  State<EnhancedEarthquakeListPage> createState() =>
      _EnhancedEarthquakeListPageState();
}

class _EnhancedEarthquakeListPageState
    extends State<EnhancedEarthquakeListPage> {
  String _selectedSource = 'all'; // all, afad, usgs
  double _minMagnitude = 3.0;
  String _timeFilter = '24h'; // 1h, 6h, 24h, 7d
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _loadEarthquakes();
  }

  void _loadEarthquakes() {
    context.read<EarthquakeBloc>().add(
          LoadEarthquakes(
            minMagnitude: _minMagnitude,
            country: _selectedSource == 'afad' ? 'turkey' : 'global',
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.translate(
            'earthquakes', localizations.languageCode)),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon:
                Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list),
            onPressed: () {
              setState(() {
                _showFilters = !_showFilters;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEarthquakes,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_showFilters)
              EarthquakeFilterWidget(
                selectedSource: _selectedSource,
                minMagnitude: _minMagnitude,
                timeFilter: _timeFilter,
                onSourceChanged: (source) {
                  setState(() {
                    _selectedSource = source;
                  });
                  _loadEarthquakes();
                },
                onMagnitudeChanged: (magnitude) {
                  setState(() {
                    _minMagnitude = magnitude;
                  });
                  _loadEarthquakes();
                },
                onTimeFilterChanged: (timeFilter) {
                  setState(() {
                    _timeFilter = timeFilter;
                  });
                  _loadEarthquakes();
                },
              ),
            Expanded(
              child: BlocBuilder<EarthquakeBloc, EarthquakeState>(
                builder: (context, state) {
                  if (state is EarthquakeLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is EarthquakeError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.translate(
                                'error', localizations.languageCode),
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          Text(state.message),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadEarthquakes,
                            child: Text(AppLocalizations.translate(
                                'tryAgain', localizations.languageCode)),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state is EarthquakeLoaded) {
                    final filteredEarthquakes =
                        _filterEarthquakesByTime(state.earthquakes);

                    if (filteredEarthquakes.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.search_off,
                                size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              AppLocalizations.translate('noEarthquakeData',
                                  localizations.languageCode),
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                                'Filtre ayarlarını değiştirmeyi deneyin'),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async => _loadEarthquakes(),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: filteredEarthquakes.length,
                        itemBuilder: (context, index) {
                          final earthquake = filteredEarthquakes[index];
                          return EnhancedEarthquakeListItem(
                            earthquake: earthquake,
                            showSource: _selectedSource == 'all',
                          );
                        },
                      ),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<EarthquakeEntity> _filterEarthquakesByTime(
      List<EarthquakeEntity> earthquakes) {
    final now = DateTime.now();
    Duration timeRange;

    switch (_timeFilter) {
      case '1h':
        timeRange = const Duration(hours: 1);
        break;
      case '6h':
        timeRange = const Duration(hours: 6);
        break;
      case '24h':
        timeRange = const Duration(hours: 24);
        break;
      case '7d':
        timeRange = const Duration(days: 7);
        break;
      default:
        timeRange = const Duration(hours: 24);
    }

    return earthquakes.where((earthquake) {
      final timeDiff = now.difference(earthquake.dateTime);
      return timeDiff <= timeRange;
    }).toList();
  }
}
