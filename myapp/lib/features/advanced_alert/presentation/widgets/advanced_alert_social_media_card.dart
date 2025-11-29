import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AdvancedAlertSocialMediaCard extends StatelessWidget {
  const AdvancedAlertSocialMediaCard({
    super.key,
    required this.languageCode,
    required this.isEnabled,
    required this.onToggleEnabled,
    required this.onShareTwitter,
    required this.onShareFacebook,
  });

  final String languageCode;
  final bool isEnabled;
  final ValueChanged<bool> onToggleEnabled;
  final VoidCallback onShareTwitter;
  final VoidCallback onShareFacebook;

  @override
  Widget build(BuildContext context) {
    final title = AppLocalizations.translate(
      'advanced_alert_social_title',
      languageCode,
    );
    final twitterLabel = AppLocalizations.translate(
      'advanced_alert_social_twitter',
      languageCode,
    );
    final facebookLabel = AppLocalizations.translate(
      'advanced_alert_social_facebook',
      languageCode,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.share, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Switch(
                  value: isEnabled,
                  onChanged: onToggleEnabled,
                  activeThumbColor: Colors.blue,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _AdvancedAlertSocialButton(
                    icon: Icons.alternate_email,
                    label: twitterLabel,
                    color: Colors.blue,
                    onTap: onShareTwitter,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AdvancedAlertSocialButton(
                    icon: Icons.facebook,
                    label: facebookLabel,
                    color: Colors.indigo,
                    onTap: onShareFacebook,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdvancedAlertSocialButton extends StatelessWidget {
  const _AdvancedAlertSocialButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
