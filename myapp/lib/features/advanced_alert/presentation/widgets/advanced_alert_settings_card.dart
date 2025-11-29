import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AdvancedAlertSettingsCard extends StatelessWidget {
  const AdvancedAlertSettingsCard({
    super.key,
    required this.languageCode,
    required this.minimumMagnitude,
    required this.onMagnitudeChanged,
    required this.autoShareEnabled,
    required this.onAutoShareChanged,
  });

  final String languageCode;
  final double minimumMagnitude;
  final ValueChanged<double> onMagnitudeChanged;
  final bool autoShareEnabled;
  final ValueChanged<bool> onAutoShareChanged;

  @override
  Widget build(BuildContext context) {
    final title = AppLocalizations.translate(
      'advanced_alert_settings_title',
      languageCode,
    );
    final minimumMagnitudeLabel = AppLocalizations.translate(
      'advanced_alert_minimum_magnitude',
      languageCode,
    );
    final autoShareLabel = AppLocalizations.translate(
      'advanced_alert_auto_share',
      languageCode,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(minimumMagnitudeLabel),
                const Spacer(),
                Text(minimumMagnitude.toStringAsFixed(1)),
              ],
            ),
            Slider(
              value: minimumMagnitude,
              min: 3.0,
              max: 7.0,
              divisions: 8,
              onChanged: onMagnitudeChanged,
              activeColor: Colors.green,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(autoShareLabel),
                const Spacer(),
                Switch(
                  value: autoShareEnabled,
                  onChanged: onAutoShareChanged,
                  activeThumbColor: Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
