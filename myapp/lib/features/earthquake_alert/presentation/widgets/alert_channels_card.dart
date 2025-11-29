import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AlertChannelsCard extends StatelessWidget {
  const AlertChannelsCard({
    super.key,
    required this.isVibrationEnabled,
    required this.onVibrationChanged,
    required this.isPushEnabled,
    required this.onPushChanged,
    required this.languageCode,
  });

  final bool isVibrationEnabled;
  final ValueChanged<bool> onVibrationChanged;
  final bool isPushEnabled;
  final ValueChanged<bool> onPushChanged;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: Text(
                AppLocalizations.translate('enable_vibration', languageCode),
              ),
              subtitle: Text(
                AppLocalizations.translate(
                    'vibration_description', languageCode),
              ),
              value: isVibrationEnabled,
              onChanged: onVibrationChanged,
            ),
            const Divider(),
            SwitchListTile(
              title: Text(
                AppLocalizations.translate('push_notifications', languageCode),
              ),
              subtitle: Text(
                AppLocalizations.translate('push_description', languageCode),
              ),
              value: isPushEnabled,
              onChanged: onPushChanged,
            ),
          ],
        ),
      ),
    );
  }
}
