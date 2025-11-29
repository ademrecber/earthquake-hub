import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../data/services/alert_criteria_storage.dart';
import '../../data/services/alert_subscription_sync_service.dart';
import '../../data/services/emergency_sound_generator.dart';
import '../../data/services/live_earthquake_monitor.dart';
import '../../domain/entities/alert_criteria.dart';
import '../widgets/alert_actions_row.dart';
import '../widgets/alert_channels_card.dart';
import '../widgets/distance_threshold_card.dart';
import '../widgets/magnitude_threshold_card.dart';
import '../widgets/monitoring_status_card.dart';
import '../widgets/silent_mode_card.dart';
import '../widgets/sound_settings_card.dart';

class AlertSettingsPage extends StatefulWidget {
  const AlertSettingsPage({super.key});

  @override
  State<AlertSettingsPage> createState() => _AlertSettingsPageState();
}

class _AlertSettingsPageState extends State<AlertSettingsPage> {
  double _magnitudeThreshold = 4.0;
  double _distanceThreshold = 50.0;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _pushEnabled = true;
  String _selectedSound = 'system';
  bool _nightModeEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    // Sayfa açıldığında otomatik sync yap (sessizce, kullanıcı görmez)
    AlertSubscriptionSyncService.instance.syncFromDevice();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSound = prefs.getString('alert_sound_type') ?? 'system';
    String validSound = savedSound;
    final validSounds = ['system', 'vibration_only', 'silent'];
    if (!validSounds.contains(savedSound)) {
      validSound = 'system';
    }
    setState(() {
      _magnitudeThreshold = prefs.getDouble('alert_magnitude') ?? 1.0;
      _distanceThreshold = prefs.getDouble('alert_distance') ?? 50.0;
      _soundEnabled = prefs.getBool('alert_sound') ?? true;
      _vibrationEnabled = prefs.getBool('alert_vibration') ?? true;
      _pushEnabled = prefs.getBool('alert_push') ?? true;
      _selectedSound = validSound;
      _nightModeEnabled = prefs.getBool('alert_night_mode') ?? false;
    });
  }

  Future<void> _saveSettings() async {
    final messenger = ScaffoldMessenger.of(context);
    final languageCode = AppLocalizations.of(context).languageCode;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('alert_magnitude', _magnitudeThreshold);
    await prefs.setDouble('alert_distance', _distanceThreshold);
    await prefs.setBool('alert_sound', _soundEnabled);
    await prefs.setBool('alert_vibration', _vibrationEnabled);
    await prefs.setBool('alert_push', _pushEnabled);
    await prefs.setString('alert_sound_type', _selectedSound);

    // Save to EmergencySoundGenerator as well
    await EmergencySoundGenerator.saveSoundType(_selectedSound);
    await prefs.setBool('alert_night_mode', _nightModeEnabled);

    // Create and save criteria
    final criteria = AlertCriteria(
      minMagnitude: _magnitudeThreshold,
      maxDistanceKm: _distanceThreshold,
      soundEnabled: _soundEnabled,
      vibrationEnabled: _vibrationEnabled,
      pushNotificationEnabled: _pushEnabled,
      selectedSound: _selectedSound,
      monitoredLocationIds: [],
      isActive: true,
      timeSettings: AlertTimeSettings(
        silentModeEnabled: _nightModeEnabled,
        silentStartHour: 22,
        silentEndHour: 7,
        weekendEnabled: true,
      ),
    );

    await LiveEarthquakeMonitor.instance.saveAlertCriteria(criteria);
    await AlertCriteriaStorage.save(criteria);
    
    // CRITICAL: Ayarlar kaydedildiğinde otomatik sync yap (sessizce, kullanıcı görmez)
    AlertSubscriptionSyncService.instance.syncFromDevice();

    if (mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.translate('settings_saved', languageCode),
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _handleTestAlert() async {
    final messenger = ScaffoldMessenger.of(context);
    final languageCode = AppLocalizations.of(context).languageCode;

    await _saveSettings();

    if (!mounted) {
      return;
    }

    final statusKey = LiveEarthquakeMonitor.instance.isMonitoring
        ? 'monitoring_status_active'
        : 'monitoring_status_inactive';
    final statusText = AppLocalizations.translate(statusKey, languageCode);
    final messageTemplate = AppLocalizations.translate(
        'test_alert_success_with_status', languageCode);
    final message = messageTemplate.replaceAll('{status}', statusText);

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = AppLocalizations.of(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.translate('alert_settings', languageCode)),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MagnitudeThresholdCard(
            value: _magnitudeThreshold,
            onChanged: (value) => setState(() => _magnitudeThreshold = value),
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          DistanceThresholdCard(
            value: _distanceThreshold,
            onChanged: (value) => setState(() => _distanceThreshold = value),
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          SoundSettingsCard(
            isEnabled: _soundEnabled,
            selectedSound: _selectedSound,
            onSoundEnabledChanged: (value) =>
                setState(() => _soundEnabled = value),
            onSoundChanged: (value) => setState(() => _selectedSound = value),
            onTestSound: EmergencySoundGenerator.testEmergencySound,
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          AlertChannelsCard(
            isVibrationEnabled: _vibrationEnabled,
            onVibrationChanged: (value) =>
                setState(() => _vibrationEnabled = value),
            isPushEnabled: _pushEnabled,
            onPushChanged: (value) => setState(() => _pushEnabled = value),
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          SilentModeCard(
            isEnabled: _nightModeEnabled,
            onChanged: (value) => setState(() => _nightModeEnabled = value),
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          MonitoringStatusCard(
            isMonitoring: LiveEarthquakeMonitor.instance.isMonitoring,
            intervalSeconds: 10,
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
          AlertActionsRow(
            onPlaySound: EmergencySoundGenerator.testEmergencySound,
            onSendTestAlert: _handleTestAlert,
            languageCode: languageCode,
          ),
        ],
      ),
    );
  }
}
