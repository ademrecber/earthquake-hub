import 'package:flutter/material.dart';

import '../../data/services/emergency_sound_generator.dart';
import '../../../../core/utils/app_localizations.dart';

class SoundSettingsCard extends StatelessWidget {
  const SoundSettingsCard({
    super.key,
    required this.isEnabled,
    required this.selectedSound,
    required this.onSoundEnabledChanged,
    required this.onSoundChanged,
    required this.onTestSound,
    required this.languageCode,
  });

  final bool isEnabled;
  final String selectedSound;
  final ValueChanged<bool> onSoundEnabledChanged;
  final ValueChanged<String> onSoundChanged;
  final VoidCallback onTestSound;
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
              AppLocalizations.translate('sound_settings', languageCode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SwitchListTile(
              title: Text(
                AppLocalizations.translate('enable_sound', languageCode),
              ),
              value: isEnabled,
              onChanged: onSoundEnabledChanged,
            ),
            if (isEnabled) ...[
              const Divider(),
              Text(AppLocalizations.translate('alert_sound', languageCode)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      value: selectedSound,
                      isExpanded: true,
                      items: EmergencySoundGenerator.getSoundTypes()
                          .map(
                            (soundType) => DropdownMenuItem(
                              value: soundType['key'],
                              child: Text(soundType['name']!),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          onSoundChanged(value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: onTestSound,
                    icon: const Icon(Icons.play_arrow),
                    tooltip:
                        AppLocalizations.translate('test_sound', languageCode),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
