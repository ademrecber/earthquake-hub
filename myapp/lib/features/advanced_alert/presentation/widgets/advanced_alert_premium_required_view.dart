import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AdvancedAlertPremiumRequiredView extends StatelessWidget {
  const AdvancedAlertPremiumRequiredView({
    super.key,
    required this.onUpgradeTap,
    required this.languageCode,
  });

  final VoidCallback onUpgradeTap;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.translate('advanced_alert_title', languageCode),
        ),
        backgroundColor: Colors.green,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.translate(
                  'advanced_alert_premium_feature_title',
                  languageCode,
                ),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.translate(
                  'advanced_alert_premium_description',
                  languageCode,
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onUpgradeTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                ),
                child: Text(
                  AppLocalizations.translate(
                    'advanced_alert_get_premium',
                    languageCode,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
