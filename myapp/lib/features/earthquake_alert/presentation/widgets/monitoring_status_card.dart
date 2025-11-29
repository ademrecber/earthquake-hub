import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class MonitoringStatusCard extends StatelessWidget {
  const MonitoringStatusCard({
    super.key,
    required this.isMonitoring,
    required this.intervalSeconds,
    required this.languageCode,
  });

  final bool isMonitoring;
  final int intervalSeconds;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final statusKey = isMonitoring
        ? 'monitoring_status_active'
        : 'monitoring_status_inactive';
    final statusText = AppLocalizations.translate(statusKey, languageCode);
    final networkLabel =
        AppLocalizations.translate('monitoring_network_label', languageCode);
    final secondsSuffix =
        AppLocalizations.translate('seconds_suffix', languageCode);

    final intervalLabel = '$intervalSeconds$secondsSuffix';
    final descriptionTemplate =
        AppLocalizations.translate('monitoring_description', languageCode);
    final description =
        descriptionTemplate.replaceAll('{seconds}', intervalSeconds.toString());

    final statusColor = isMonitoring ? Colors.green : Colors.red;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isMonitoring
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Text(
                  '$networkLabel • $statusText ($intervalLabel)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
