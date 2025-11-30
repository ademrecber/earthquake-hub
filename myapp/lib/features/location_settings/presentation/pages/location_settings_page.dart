import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../bloc/location_settings_bloc.dart';
import '../widgets/location_input_widget.dart';
import '../widgets/radius_slider_widget.dart';
import '../widgets/magnitude_slider_widget.dart';

class LocationSettingsPage extends StatefulWidget {
  const LocationSettingsPage({super.key});

  @override
  State<LocationSettingsPage> createState() => _LocationSettingsPageState();
}

class _LocationSettingsPageState extends State<LocationSettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<LocationSettingsBloc>().add(LoadLocationSettings());
  }

  @override
  void dispose() {
    // Hot reload sırasında aktif konum isteklerini iptal et
    // Bu, Geolocator servislerinin düzgün dispose edilmesine yardımcı olur
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            final language = state is SettingsLoaded ? state.settings.language : 'tr';
            return Text(AppLocalizations.getText('location_settings', language));
          },
        ),
      ),
      body: BlocListener<LocationSettingsBloc, LocationSettingsState>(
        listener: (context, state) {
          if (state is LocationSettingsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          } else if (state is LocationSettingsSaved) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: BlocBuilder<SettingsBloc, SettingsState>(
                  builder: (context, settingsState) {
                    final language = settingsState is SettingsLoaded 
                        ? settingsState.settings.language : 'tr';
                    return Text(AppLocalizations.getText('settings_saved', language));
                  },
                ),
              ),
            );
          }
        },
        child: BlocBuilder<LocationSettingsBloc, LocationSettingsState>(
          builder: (context, state) {
            if (state is LocationSettingsLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (state is LocationSettingsLoaded) {
              return _buildSettingsContent(state.settings);
            }
            
            return const Center(child: Text('No settings loaded'));
          },
        ),
      ),
    );
  }

  Widget _buildSettingsContent(settings) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, settingsState) {
        final language = settingsState is SettingsLoaded 
            ? settingsState.settings.language : 'tr';
            
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Location Input Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.getText('your_location', language),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      LocationInputWidget(settings: settings),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Notification Settings
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.getText('notification_preferences', language),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      
                      SwitchListTile(
                        title: Text(AppLocalizations.getText('enable_location_notifications', language)),
                        subtitle: Text(AppLocalizations.getText('get_notified_nearby_earthquakes', language)),
                        value: settings.isNotificationEnabled,
                        onChanged: (value) {
                          context.read<LocationSettingsBloc>().add(
                            ToggleNotifications(enabled: value),
                          );
                        },
                      ),
                      
                      if (settings.isNotificationEnabled) ...[
                        const SizedBox(height: 16),
                        RadiusSliderWidget(
                          currentRadius: settings.radiusKm,
                          onChanged: (radius) {
                            context.read<LocationSettingsBloc>().add(
                              UpdateRadius(radius: radius),
                            );
                          },
                        ),
                        
                        const SizedBox(height: 16),
                        MagnitudeSliderWidget(
                          currentMagnitude: settings.minMagnitude,
                          onChanged: (magnitude) {
                            context.read<LocationSettingsBloc>().add(
                              UpdateMinMagnitude(magnitude: magnitude),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // GPS Settings
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.getText('gps_settings', language),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      
                      SwitchListTile(
                        title: Text(AppLocalizations.getText('use_gps_location', language)),
                        subtitle: Text(AppLocalizations.getText('automatically_detect_location', language)),
                        value: settings.isGpsEnabled,
                        onChanged: (value) {
                          if (value) {
                            context.read<LocationSettingsBloc>().add(GetCurrentLocation());
                          } else {
                            context.read<LocationSettingsBloc>().add(
                              ToggleGps(enabled: false),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}