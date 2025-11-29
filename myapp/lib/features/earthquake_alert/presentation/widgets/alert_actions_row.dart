import 'package:flutter/material.dart';

import '../../../../core/utils/app_localizations.dart';

class AlertActionsRow extends StatelessWidget {
  const AlertActionsRow({
    super.key,
    required this.onPlaySound,
    required this.onSendTestAlert,
    required this.languageCode,
  });

  final VoidCallback onPlaySound;
  final Future<void> Function() onSendTestAlert;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final soundLabel = AppLocalizations.translate('test_sound', languageCode);
    final alertLabel = AppLocalizations.translate('test_alert', languageCode);

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onPlaySound,
            icon: const Icon(Icons.volume_up),
            label: Text(soundLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () async {
              await onSendTestAlert();
            },
            icon: const Icon(Icons.notifications_active),
            label: Text(alertLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
