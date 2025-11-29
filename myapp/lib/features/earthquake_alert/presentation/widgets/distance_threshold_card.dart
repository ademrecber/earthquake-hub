import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class DistanceThresholdCard extends StatelessWidget {
  const DistanceThresholdCard({
    super.key,
    required this.value,
    required this.onChanged,
    required this.languageCode,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.translate('distance_threshold', languageCode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${value.toInt()} km ${AppLocalizations.translate('radius', languageCode)}',
            ),
            Slider(
              value: value,
              min: 10.0,
              max: 500.0,
              divisions: 49,
              label: '${value.toInt()} km',
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
