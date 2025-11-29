import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';

class MagnitudeFilterWidget extends StatelessWidget {
  final double minMagnitude;
  final Function(double) onMagnitudeChanged;

  const MagnitudeFilterWidget({
    super.key,
    required this.minMagnitude,
    required this.onMagnitudeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.tune, size: 20),
          const SizedBox(width: 8),
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, state) {
              String language = 'tr';
              if (state is SettingsLoaded) {
                language = state.settings.language;
              }
              return Text(
                '${AppLocalizations.translate('minMagnitude', language)}:',
                style: const TextStyle(fontWeight: FontWeight.w500),
              );
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Slider(
              value: minMagnitude.clamp(1.0, 8.0), // Güvenli aralık
              min: 1.0,
              max: 8.0,
              divisions: 35,
              label: minMagnitude.clamp(1.0, 8.0).toStringAsFixed(1),
              onChanged: onMagnitudeChanged,
            ),
          ),
          Text(
            minMagnitude.clamp(1.0, 8.0).toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}