import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class MagnitudeThresholdCard extends StatelessWidget {
  const MagnitudeThresholdCard({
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
              AppLocalizations.translate('magnitude_threshold', languageCode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${value.toStringAsFixed(1)} ${AppLocalizations.translate('and_above', languageCode)}',
            ),
            Slider(
              value: value,
              min: 1.0,
              max: 7.0,
              divisions: 12,
              label: value.toStringAsFixed(1),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
