import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../earthquake_filter/domain/entities/country_entity.dart';

class CountryTabsWidget extends StatefulWidget {
  final List<CountryEntity> selectedCountries;
  final Function(String) onCountrySelected;
  final String? activeCountry;

  const CountryTabsWidget({
    super.key,
    required this.selectedCountries,
    required this.onCountrySelected,
    this.activeCountry,
  });

  @override
  State<CountryTabsWidget> createState() => _CountryTabsWidgetState();
}

class _CountryTabsWidgetState extends State<CountryTabsWidget> {
  late List<CountryEntity> _displayCountries;

  @override
  void initState() {
    super.initState();
    _updateDisplayCountries();
  }

  @override
  void didUpdateWidget(CountryTabsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sadece ülke listesi değiştiyse widget'ı yeniden oluştur
    if (oldWidget.selectedCountries != widget.selectedCountries) {
      // Widget yeniden oluşturulsun
      setState(() {
        _updateDisplayCountries();
      });
    }
  }

  void _updateDisplayCountries() {
    _displayCountries = widget.selectedCountries.isNotEmpty
        ? widget.selectedCountries
        : CountryEntity.getDefaultCountries()
            .where((c) => c.isSelected)
            .toList();
  }


  




  @override
  Widget build(BuildContext context) {
    if (_displayCountries.isEmpty) {
      return const SizedBox.shrink();
    }
    


    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        String language = 'tr';
        if (settingsState is SettingsLoaded) {
          language = settingsState.settings.language;
        }


        
        return Container(
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _displayCountries.map((country) {
                  final isSelected = widget.activeCountry == country.code;
                  
                  return GestureDetector(
                    onTap: () => widget.onCountrySelected(country.code),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: isSelected ? LinearGradient(
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withValues(alpha: 0.8),
                          ],
                        ) : null,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getCountryFlag(country.code),
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            language == 'tr' ? country.nameTr : country.nameEn,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected ? Colors.white : 
                                Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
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
      'GLOBAL': '🌍',
    };
    return flags[countryCode] ?? '🌍';
  }
}
