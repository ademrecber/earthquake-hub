import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';

class MapFilterWidget extends StatefulWidget {
  final String? selectedCountry;
  final double? minMagnitude;
  final double? maxDistance;
  final Function(String?, double?, double?) onApplyFilter;

  const MapFilterWidget({
    super.key,
    this.selectedCountry,
    this.minMagnitude,
    this.maxDistance,
    required this.onApplyFilter,
  });

  @override
  State<MapFilterWidget> createState() => _MapFilterWidgetState();
}

class _MapFilterWidgetState extends State<MapFilterWidget> {
  String? _selectedCountry;
  double? _minMagnitude;
  double? _maxDistance;

  @override
  void initState() {
    super.initState();
    _selectedCountry = widget.selectedCountry;
    _minMagnitude = widget.minMagnitude;
    _maxDistance = widget.maxDistance;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final language = state is SettingsLoaded ? state.settings.language : 'tr';
        
        return AlertDialog(
          title: Text(AppLocalizations.getText('filter_earthquakes', language)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ülke Seçimi
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🌍 ${AppLocalizations.getText('country', language)}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCountry,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(AppLocalizations.getText('all_countries', language)),
                            ),
                            DropdownMenuItem(
                              value: 'turkey',
                              child: Text('🇹🇷 ${AppLocalizations.getText('turkey', language)}'),
                            ),
                            DropdownMenuItem(
                              value: 'global',
                              child: Text('🌎 ${AppLocalizations.getText('global', language)}'),
                            ),
                          ],
                          onChanged: (value) => setState(() => _selectedCountry = value),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Büyüklük Filtresi
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📊 ${AppLocalizations.getText('min_magnitude', language)}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Slider(
                                value: _minMagnitude ?? 0.0,
                                min: 0.0,
                                max: 8.0,
                                divisions: 16,
                                label: _minMagnitude?.toStringAsFixed(1) ?? '0.0',
                                onChanged: (value) => setState(() => _minMagnitude = value),
                              ),
                            ),
                            Container(
                              width: 60,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                '${(_minMagnitude ?? 0.0).toStringAsFixed(1)}+',
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Mesafe Filtresi
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '📍 Maksimum Mesafe',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Slider(
                                value: _maxDistance ?? 1000.0,
                                min: 50.0,
                                max: 2000.0,
                                divisions: 39,
                                label: '${(_maxDistance ?? 1000.0).toInt()} km',
                                onChanged: (value) => setState(() => _maxDistance = value),
                              ),
                            ),
                            Container(
                              width: 80,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                '${(_maxDistance ?? 1000.0).toInt()} km',
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.getText('cancel', language)),
            ),
            ElevatedButton(
              onPressed: () {
                widget.onApplyFilter(_selectedCountry, _minMagnitude, _maxDistance);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: Text('✅ ${AppLocalizations.getText('apply', language)}'),
            ),
          ],
        );
      },
    );
  }
}