import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AdvancedAlertTestCard extends StatelessWidget {
  const AdvancedAlertTestCard({
    super.key,
    required this.languageCode,
    required this.isLoading,
    required this.onTestRequested,
  });

  final String languageCode;
  final bool isLoading;
  final Future<void> Function() onTestRequested;

  @override
  Widget build(BuildContext context) {
    final title = AppLocalizations.translate(
      'advanced_alert_test_title',
      languageCode,
    );
    final buttonLabel = AppLocalizations.translate(
      'advanced_alert_whatsapp_test_button',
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
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onTestRequested,
                icon: const Icon(Icons.message),
                label: Text(buttonLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
