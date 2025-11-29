import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../domain/entities/earthquake_filter_entity.dart';
import '../../domain/entities/country_entity.dart';
import 'country_selection_widget.dart';

class AdvancedFilterDialog extends StatefulWidget {
  final EarthquakeFilterEntity currentFilter;
  final Function(EarthquakeFilterEntity) onApplyFilter;

  const AdvancedFilterDialog({
    super.key,
    required this.currentFilter,
    required this.onApplyFilter,
  });

  @override
  State<AdvancedFilterDialog> createState() => _AdvancedFilterDialogState();
}

class _AdvancedFilterDialogState extends State<AdvancedFilterDialog> {
  late EarthquakeFilterEntity _filter;
  
  @override
  void initState() {
    super.initState();
    _filter = widget.currentFilter;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final language = state is SettingsLoaded ? state.settings.language : 'tr';
        
        return Dialog(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppLocalizations.getText('advanced_filters', language),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildRadiusSection(language),
                        const SizedBox(height: 16),
                        _buildMagnitudeSection(language),
                        const SizedBox(height: 16),
                        _buildDepthSection(language),
                        const SizedBox(height: 16),
                        _buildTimeSection(language),
                        const SizedBox(height: 16),
                        _buildNetworkSection(language),
                        const SizedBox(height: 16),
                        _buildCountrySection(language),
                        const SizedBox(height: 16),
                        _buildOptionsSection(language),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: _resetFilters,
                      child: Text(AppLocalizations.getText('reset', language)),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        widget.onApplyFilter(_filter);
                        Navigator.pop(context);
                      },
                      child: Text(AppLocalizations.getText('apply', language)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRadiusSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('search_radius', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Slider(
          value: _filter.radiusKm,
          min: 10,
          max: 1000,
          divisions: 99,
          label: '${_filter.radiusKm.round()} km',
          onChanged: (value) {
            setState(() {
              _filter = _filter.copyWith(radiusKm: value);
            });
          },
        ),
        Text('${_filter.radiusKm.round()} km'),
      ],
    );
  }

  Widget _buildMagnitudeSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('magnitude_range', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: MagnitudeRange.predefinedRanges.map((range) {
            final isSelected = _filter.magnitudeRange.min == range.min && 
                              _filter.magnitudeRange.max == range.max;
            return FilterChip(
              label: Text('${range.min} - ${range.max}'),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _filter = _filter.copyWith(magnitudeRange: range);
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDepthSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('depth_range', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: DepthRange.predefinedRanges.map((range) {
            final isSelected = _filter.depthRange.min == range.min && 
                              _filter.depthRange.max == range.max;
            String label;
            if (range.max == 10) {
              label = AppLocalizations.getText('surface', language);
            } else if (range.max == 70) {
              label = AppLocalizations.getText('shallow', language);
            } else if (range.max == 300) {
              label = AppLocalizations.getText('intermediate', language);
            } else {
              label = AppLocalizations.getText('deep', language);
            }
            
            return FilterChip(
              label: Text('$label (${range.min}-${range.max}km)'),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _filter = _filter.copyWith(depthRange: range);
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTimeSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('time_range', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: TimeRange.predefinedRanges.map((range) {
            final isSelected = _filter.timeRange.duration == range.duration;
            return FilterChip(
              label: Text(range.label),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _filter = _filter.copyWith(timeRange: range);
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNetworkSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('earthquake_networks', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: EarthquakeNetwork.availableNetworks.map((network) {
            final isSelected = _filter.selectedNetworks.contains(network.code);
            return FilterChip(
              label: Text(network.name),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  List<String> networks = List.from(_filter.selectedNetworks);
                  if (selected) {
                    networks.add(network.code);
                  } else {
                    networks.remove(network.code);
                  }
                  _filter = _filter.copyWith(selectedNetworks: networks);
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildOptionsSection(String language) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.getText('additional_options', language),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          title: Text(AppLocalizations.getText('show_only_felt', language)),
          subtitle: Text(AppLocalizations.getText('felt_earthquakes_desc', language)),
          value: _filter.showOnlyFelt,
          onChanged: (value) {
            setState(() {
              _filter = _filter.copyWith(showOnlyFelt: value ?? false);
            });
          },
        ),
        CheckboxListTile(
          title: Text(AppLocalizations.getText('show_only_significant', language)),
          subtitle: Text(AppLocalizations.getText('significant_earthquakes_desc', language)),
          value: _filter.showOnlySignificant,
          onChanged: (value) {
            setState(() {
              _filter = _filter.copyWith(showOnlySignificant: value ?? false);
            });
          },
        ),
      ],
    );
  }

  Widget _buildCountrySection(String language) {
    return CountrySelectionWidget(
      selectedCountries: _filter.selectedCountries,
      onCountriesChanged: (countries) {
        setState(() {
          _filter = _filter.copyWith(selectedCountries: countries);
        });
      },
    );
  }

  void _resetFilters() {
    setState(() {
      _filter = EarthquakeFilterEntity(
        radiusKm: 100,
        magnitudeRange: const MagnitudeRange(min: 0.0, max: 10.0),
        depthRange: const DepthRange(min: 0, max: 700),
        timeRange: const TimeRange(duration: Duration(days: 7), label: 'Son 1 Hafta'),
        selectedNetworks: const ['AFAD', 'USGS'],
        selectedCountries: CountryEntity.getDefaultCountries().where((c) => c.isSelected).toList(),
        showOnlyFelt: false,
        showOnlySignificant: false,
      );
    });
  }
}