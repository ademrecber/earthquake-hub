import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';

class CountryFilterWidget extends StatelessWidget {
  final String selectedCountry;
  final Function(String) onCountryChanged;

  const CountryFilterWidget({
    super.key,
    required this.selectedCountry,
    required this.onCountryChanged,
  });

  static const List<String> countryKeys = [
    'all',
    'turkey',
    'usa',
    'japan',
    'italy',
    'greece',
    'chile',
    'indonesia',
  ];
  
  static const Map<String, String> countryTranslationKeys = {
    'all': 'allWorld',
    'turkey': 'turkey',
    'usa': 'usa',
    'japan': 'japan',
    'italy': 'italy',
    'greece': 'greece',
    'chile': 'chile',
    'indonesia': 'indonesia',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.public, size: 20),
          const SizedBox(width: 8),
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, state) {
              String language = 'tr';
              if (state is SettingsLoaded) {
                language = state.settings.language;
              }
              return Text(
                '${AppLocalizations.translate('region', language)}:',
                style: const TextStyle(fontWeight: FontWeight.w500),
              );
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: BlocBuilder<SettingsBloc, SettingsState>(
              builder: (context, state) {
                String language = 'tr';
                if (state is SettingsLoaded) {
                  language = state.settings.language;
                }
                return DropdownButton<String>(
                  value: selectedCountry,
                  isExpanded: true,
                  underline: Container(),
                  items: countryKeys.map((countryKey) {
                    final translationKey = countryTranslationKeys[countryKey]!;
                    return DropdownMenuItem<String>(
                      value: countryKey,
                      child: Text(AppLocalizations.translate(translationKey, language)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onCountryChanged(value);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}