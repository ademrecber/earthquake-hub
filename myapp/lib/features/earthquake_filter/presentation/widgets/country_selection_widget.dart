import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../domain/entities/country_entity.dart';

class CountrySelectionWidget extends StatefulWidget {
  final List<CountryEntity> selectedCountries;
  final Function(List<CountryEntity>) onCountriesChanged;

  const CountrySelectionWidget({
    super.key,
    required this.selectedCountries,
    required this.onCountriesChanged,
  });

  @override
  State<CountrySelectionWidget> createState() => _CountrySelectionWidgetState();
}

class _CountrySelectionWidgetState extends State<CountrySelectionWidget> {
  late List<CountryEntity> _countries;

  @override
  void initState() {
    super.initState();
    _countries = CountryEntity.getDefaultCountries().map((country) {
      final isSelected = widget.selectedCountries.any((c) => c.code == country.code);
      return country.copyWith(isSelected: isSelected);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        String language = 'tr';
        if (settingsState is SettingsLoaded) {
          language = settingsState.settings.language;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.translate('selectCountries', language),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildCountryDropdown(language),
            const SizedBox(height: 12),
            _buildSelectedCountriesChips(language),
          ],
        );
      },
    );
  }

  Widget _buildCountryDropdown(String language) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(AppLocalizations.translate('selectCountry', language)),
          items: _countries.where((c) => !c.isSelected).map((country) {
            return DropdownMenuItem<String>(
              value: country.code,
              child: Row(
                children: [
                  Text(_getCountryFlag(country.code)),
                  const SizedBox(width: 8),
                  Text(language == 'tr' ? country.nameTr : country.nameEn),
                ],
              ),
            );
          }).toList(),
          onChanged: (countryCode) {
            if (countryCode != null) {
              _toggleCountry(countryCode);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSelectedCountriesChips(String language) {
    final selectedCountries = _countries.where((c) => c.isSelected).toList();
    
    if (selectedCountries.isEmpty) {
      return Text(
        AppLocalizations.translate('noCountriesSelected', language),
        style: TextStyle(color: Colors.grey.withValues(alpha: 0.7)),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: selectedCountries.map((country) {
        return Chip(
          avatar: Text(_getCountryFlag(country.code)),
          label: Text(language == 'tr' ? country.nameTr : country.nameEn),
          deleteIcon: const Icon(Icons.close, size: 18),
          onDeleted: () => _toggleCountry(country.code),
        );
      }).toList(),
    );
  }

  void _toggleCountry(String countryCode) {
    setState(() {
      _countries = _countries.map((country) {
        if (country.code == countryCode) {
          return country.copyWith(isSelected: !country.isSelected);
        }
        return country;
      }).toList();
    });

    final selectedCountries = _countries.where((c) => c.isSelected).toList();
    widget.onCountriesChanged(selectedCountries);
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