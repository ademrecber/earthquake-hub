import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import 'country_earthquake_page.dart';
import '../../../earthquake_filter/domain/entities/country_entity.dart';
import '../../../earthquake_filter/data/services/filter_storage_service.dart';
import '../widgets/country_tabs_widget.dart';
import '../widgets/country_selection_dialog.dart';

class EarthquakeTabsPage extends StatefulWidget {
  const EarthquakeTabsPage({super.key});

  @override
  State<EarthquakeTabsPage> createState() => _EarthquakeTabsPageState();
}

class _EarthquakeTabsPageState extends State<EarthquakeTabsPage> {
  List<CountryEntity> _selectedCountries = [];
  String? _activeCountry;
  
  final Map<String, Widget> _countryPages = {};

  @override
  void initState() {
    super.initState();
    _loadSelectedCountries();
  }

  Future<void> _loadSelectedCountries() async {
    _selectedCountries = await FilterStorageService.loadSelectedCountries();
    
    final prefs = await SharedPreferences.getInstance();
    _activeCountry = prefs.getString('active_country') ?? 
        (_selectedCountries.isNotEmpty ? _selectedCountries.first.code : 'TR');
    
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _saveSelectedCountries() async {
    await FilterStorageService.saveSelectedCountries(_selectedCountries);
    
    final prefs = await SharedPreferences.getInstance();
    if (_activeCountry != null) {
      await prefs.setString('active_country', _activeCountry!);
    }
  }

  void _onCountrySelected(String countryCode) {
    if (_activeCountry != countryCode) {
      setState(() {
        _activeCountry = countryCode;
      });
      _saveSelectedCountries();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final language =
            state is SettingsLoaded ? state.settings.language : 'tr';

        return Scaffold(
          appBar: AppBar(
            title: Text(AppLocalizations.getText('earthquakes', language)),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => _showCountrySettings(context),
              ),
            ],
          ),
          body: _buildBody(language),
        );
      },
    );
  }
  
  Widget _buildBody(String language) {
    if (_selectedCountries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.public_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.getText('noCountriesSelected', language),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.getText('selectCountries', language),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _showCountrySettings(context),
              child: Text(AppLocalizations.getText('selectCountries', language)),
            ),
          ],
        ),
      );
    }
    
    final activeCountryCode = _activeCountry ?? _selectedCountries.first.code;
    
    return Column(
      children: [
        if (_selectedCountries.isNotEmpty)
          CountryTabsWidget(
            key: ValueKey(_selectedCountries.length),
            selectedCountries: _selectedCountries,
            onCountrySelected: _onCountrySelected,
            activeCountry: activeCountryCode,
          ),
        Expanded(
          child: _buildCountryPage(activeCountryCode),
        ),
      ],
    );
  }

  Widget _buildCountryPage(String countryCode) {
    if (countryCode.isEmpty || _selectedCountries.isEmpty) {
      return const Center(
        child: Text('Ülke seçilmedi'),
      );
    }
    
    // Geçerli ülke kontrolü
    final isValidCountry = _selectedCountries.any((c) => c.code == countryCode);
    if (!isValidCountry) {
      return const Center(
        child: Text('Geçersiz ülke'),
      );
    }
    
    if (!_countryPages.containsKey(countryCode)) {
      _countryPages[countryCode] = CountryEarthquakePage(
        key: ValueKey(countryCode),
        countryCode: countryCode,
      );
    }
    
    return _countryPages[countryCode] ?? const Center(
      child: Text('Sayfa yüklenemedi'),
    );
  }

  void _showCountrySettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => CountrySelectionDialog(
        selectedCountries: _selectedCountries,
        onCountriesChanged: (countries) {
          setState(() {
            _selectedCountries = countries;
            
            // Kaldırılan ülkelerin cache'ini temizle
            final removedCountries = _countryPages.keys.where(
              (code) => !countries.any((c) => c.code == code)
            ).toList();
            for (final code in removedCountries) {
              _countryPages.remove(code);
            }
            
            // Aktif ülke kaldırıldıysa yeni aktif ülke seç
            if (_activeCountry != null && 
                !countries.any((c) => c.code == _activeCountry)) {
              _activeCountry = countries.isNotEmpty ? countries.first.code : null;
            }
            
            // Hiç ülke seçili değilse ilkini seç
            if (_activeCountry == null && countries.isNotEmpty) {
              _activeCountry = countries.first.code;
            }
          });
          
          // Anlık kaydet ve güncelle
          _saveSelectedCountries().then((_) {
            if (mounted) {
              setState(() {}); // UI'yı yenile
            }
          });
        },
      ),
    );
  }
}
