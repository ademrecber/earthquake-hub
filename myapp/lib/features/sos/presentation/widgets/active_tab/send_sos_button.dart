import 'package:flutter/material.dart';
import '../../bloc/sos_state.dart';
import 'package:geolocator/geolocator.dart';

/// SOS Gönder butonu widget'ı
class SendSosButton extends StatelessWidget {
  final SosState state;
  final Position? currentPosition;
  final VoidCallback onShowForm;

  const SendSosButton({
    super.key,
    required this.state,
    required this.currentPosition,
    required this.onShowForm,
  });

  @override
  Widget build(BuildContext context) {
    final hasActiveSos =
        state is SosActiveCallLoaded || state is SosActiveCallWithNearbyLoaded;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: hasActiveSos ? null : onShowForm,
            icon: const Icon(Icons.emergency),
            label: const Text('SOS Gönder'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[600],
            ),
          ),
        ),
      ),
    );
  }
}

