import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AdvancedAlertWhatsAppCard extends StatelessWidget {
  const AdvancedAlertWhatsAppCard({
    super.key,
    required this.languageCode,
    required this.contacts,
    required this.isEnabled,
    required this.onToggleEnabled,
    required this.onToggleContact,
  });

  final String languageCode;
  final List<Map<String, dynamic>> contacts;
  final bool isEnabled;
  final ValueChanged<bool> onToggleEnabled;
  final void Function(int, bool) onToggleContact;

  @override
  Widget build(BuildContext context) {
    final title = AppLocalizations.translate(
        'advanced_alert_whatsapp_title', languageCode);
    final emptyLabel = AppLocalizations.translate(
      'advanced_alert_whatsapp_empty',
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
                const Icon(Icons.message, color: Colors.green),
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
                  activeThumbColor: Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (contacts.isEmpty)
              Text(
                emptyLabel,
                style: const TextStyle(color: Colors.grey),
              )
            else
              ...List.generate(contacts.length, (index) {
                final contact = contacts[index];
                final isActive = (contact['isActive'] as bool?) ?? true;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.person, size: 20, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${contact['name']}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${contact['phoneNumber']}',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isActive,
                        onChanged: (value) => onToggleContact(index, value),
                        activeThumbColor: Colors.green,
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
