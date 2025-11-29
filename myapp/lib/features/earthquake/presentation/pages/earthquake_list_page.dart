import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../earthquake_injection.dart';
import '../bloc/earthquake_bloc.dart';
import '../widgets/earthquake_list_item.dart';
import '../widgets/country_filter_widget.dart';
import '../widgets/magnitude_filter_widget.dart';
import '../widgets/earthquake_app_bar.dart';
import '../widgets/earthquake_info_panel.dart';
import '../widgets/earthquake_results_panel.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../earthquake_filter/presentation/widgets/advanced_filter_dialog.dart';
import '../../../earthquake_filter/domain/entities/earthquake_filter_entity.dart';

class EarthquakeListPage extends StatelessWidget {
  const EarthquakeListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => earthquakeLocator<EarthquakeBloc>()..add(LoadEarthquakes()),
      child: const EarthquakeListView(),
    );
  }
}

class EarthquakeListView extends StatefulWidget {
  const EarthquakeListView({super.key});

  @override
  State<EarthquakeListView> createState() => _EarthquakeListViewState();
}

class _EarthquakeListViewState extends State<EarthquakeListView> {
  String selectedCountry = 'all';
  double minMagnitude = 2.0;
  DateTime? _lastRefresh;

  EarthquakeFilterEntity _currentFilter = const EarthquakeFilterEntity(
    radiusKm: 100,
    magnitudeRange: MagnitudeRange(min: 0.0, max: 10.0),
    depthRange: DepthRange(min: 0, max: 700),
    timeRange: TimeRange(duration: Duration(days: 7), label: 'Son 1 Hafta'),
    selectedNetworks: ['AFAD', 'USGS'],
    showOnlyFelt: false,
    showOnlySignificant: false,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: EarthquakeAppBar(
        onFilterPressed: () => _showAdvancedFilters(context),
        onRefreshPressed: () {
          context.read<EarthquakeBloc>().add(RefreshEarthquakes());
          setState(() => _lastRefresh = DateTime.now());
        },
      ),
      body: Column(
        children: [
          EarthquakeInfoPanel(
            currentFilter: _currentFilter,
            lastRefresh: _lastRefresh,
          ),
          CountryFilterWidget(
            selectedCountry: selectedCountry,
            onCountryChanged: (country) {
              setState(() => selectedCountry = country);
              _loadEarthquakes();
            },
          ),
          MagnitudeFilterWidget(
            minMagnitude: minMagnitude,
            onMagnitudeChanged: (magnitude) {
              setState(() => minMagnitude = magnitude);
              _loadEarthquakes();
            },
          ),
          const Divider(height: 1),
          Expanded(
            child: BlocBuilder<EarthquakeBloc, EarthquakeState>(
              builder: (context, state) {
                if (state is EarthquakeLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is EarthquakeError) {
                  return _buildErrorView(state.message);
                }

                if (state is EarthquakeLoaded) {
                  if (state.earthquakes.isEmpty) {
                    return _buildEmptyView();
                  }

                  return _buildEarthquakeList(state.earthquakes);
                }

                return _buildLoadingView();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, settingsState) {
              String language = 'tr';
              if (settingsState is SettingsLoaded) {
                language = settingsState.settings.language;
              }
              return Text(
                '${AppLocalizations.translate('error', language)}: $message',
                textAlign: TextAlign.center,
              );
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadEarthquakes,
            child: BlocBuilder<SettingsBloc, SettingsState>(
              builder: (context, settingsState) {
                String language = 'tr';
                if (settingsState is SettingsLoaded) {
                  language = settingsState.settings.language;
                }
                return Text(AppLocalizations.translate('tryAgain', language));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        String language = 'tr';
        if (settingsState is SettingsLoaded) {
          language = settingsState.settings.language;
        }
        return Center(
          child: Text(AppLocalizations.translate('noEarthquakeData', language)),
        );
      },
    );
  }

  Widget _buildLoadingView() {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        String language = 'tr';
        if (settingsState is SettingsLoaded) {
          language = settingsState.settings.language;
        }
        return Center(
          child:
              Text(AppLocalizations.translate('loadingEarthquakes', language)),
        );
      },
    );
  }

  Widget _buildEarthquakeList(List earthquakes) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<EarthquakeBloc>().add(RefreshEarthquakes());
        setState(() => _lastRefresh = DateTime.now());
      },
      child: Column(
        children: [
          EarthquakeResultsPanel(
            earthquakeCount: earthquakes.length,
            currentFilter: _currentFilter,
          ),
          Expanded(
            child: ListView.builder(
              itemCount: earthquakes.length,
              itemBuilder: (context, index) {
                return EarthquakeListItem(earthquake: earthquakes[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _loadEarthquakes() {
    context.read<EarthquakeBloc>().add(LoadEarthquakes(
          minMagnitude: minMagnitude,
          country: selectedCountry,
        ));
  }

  void _showAdvancedFilters(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AdvancedFilterDialog(
        currentFilter: _currentFilter,
        onApplyFilter: (filter) {
          setState(() => _currentFilter = filter);
          _loadEarthquakes();
        },
      ),
    );
  }
}
