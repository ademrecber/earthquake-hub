import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';

class EarthquakeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onFilterPressed;
  final VoidCallback onRefreshPressed;

  const EarthquakeAppBar({
    super.key,
    required this.onFilterPressed,
    required this.onRefreshPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, settingsState) {
              String language = 'tr';
              if (settingsState is SettingsLoaded) {
                language = settingsState.settings.language;
              }
              return Text(
                '📋 ${AppLocalizations.translate('enhanced_earthquake_list', language)}',
                style: const TextStyle(fontSize: 18),
              );
            },
          ),
          const Text(
            '🔄 AFAD + USGS + Global',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.tune),
          tooltip: 'Gelişmiş Filtreler',
          onPressed: onFilterPressed,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Yenile',
          onPressed: onRefreshPressed,
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}