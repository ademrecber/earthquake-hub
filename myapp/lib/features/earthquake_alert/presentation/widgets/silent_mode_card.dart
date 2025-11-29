import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class SilentModeCard extends StatelessWidget {
  const SilentModeCard({
    super.key,
    required this.isEnabled,
    required this.onChanged,
    required this.languageCode,
  });

  final bool isEnabled;
  final ValueChanged<bool> onChanged;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SwitchListTile(
          title: Text(
            AppLocalizations.translate('silent_mode', languageCode),
          ),
          subtitle: Text(
            '22:00 - 07:00 ${AppLocalizations.translate('silent_hours', languageCode)}',
          ),
          value: isEnabled,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
