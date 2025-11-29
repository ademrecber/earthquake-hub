import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../earthquake_filter/domain/entities/country_entity.dart';

class CountrySelectionDialog extends StatefulWidget {
  final List<CountryEntity> selectedCountries;
  final Function(List<CountryEntity>) onCountriesChanged;

  const CountrySelectionDialog({
    super.key,
    required this.selectedCountries,
    required this.onCountriesChanged,
  });

  @override
  State<CountrySelectionDialog> createState() => _CountrySelectionDialogState();
}

class _CountrySelectionDialogState extends State<CountrySelectionDialog> {
  late List<CountryEntity> _allCountries;
  late List<CountryEntity> _selectedCountries;

  @override
  void initState() {
    super.initState();
    _allCountries = CountryEntity.getDefaultCountries();
    _selectedCountries = List.from(widget.selectedCountries);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        String language = 'tr';
        if (settingsState is SettingsLoaded) {
          language = settingsState.settings.language;
        }

        return AlertDialog(
          title: Text(AppLocalizations.translate('selectCountries', language)),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: ListView.builder(
              itemCount: _allCountries.length,
              itemBuilder: (context, index) {
                final country = _allCountries[index];
                final isSelected = _selectedCountries.any((c) => c.code == country.code);
                
                return CheckboxListTile(
                  title: Row(
                    children: [
                      Text(_getCountryFlag(country.code)),
                      const SizedBox(width: 8),
                      Text(language == 'tr' ? country.nameTr : country.nameEn),
                    ],
                  ),
                  value: isSelected,
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        if (!_selectedCountries.any((c) => c.code == country.code)) {
                          _selectedCountries.add(country.copyWith(isSelected: true));
                        }
                      } else {
                        _selectedCountries.removeWhere((c) => c.code == country.code);
                      }
                    });
                    
                    // Anlık güncelleme - dialog açıkken de değişiklikler yansısın
                    widget.onCountriesChanged(_selectedCountries);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.translate('cancel', language)),
            ),
            ElevatedButton(
              onPressed: () {
                // Son kez güncelle ve kapat
                widget.onCountriesChanged(_selectedCountries);
                Navigator.pop(context);
              },
              child: Text('${AppLocalizations.translate('apply', language)} (${_selectedCountries.length})'),
            ),
          ],
        );
      },
    );
  }

  String _getCountryFlag(String countryCode) {
    const flags = {
      'TR': '🇹🇷',
      'US': '🇺🇸',
      'JP': '🇯🇵',
      'IT': '🇮🇹',
      'GR': '🇬🇷',
      'CL': '🇨🇱',
      'MX': '🇲🇽',
      'ID': '🇮🇩',
      'PH': '🇵🇭',
      'NZ': '🇳🇿',
      'IR': '🇮🇷',
      'CN': '🇨🇳',
    };
    return flags[countryCode] ?? '🌍';
  }
}