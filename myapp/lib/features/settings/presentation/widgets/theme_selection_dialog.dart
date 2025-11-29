import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../bloc/settings_bloc.dart';
import '../../domain/entities/user_settings_entity.dart';

/// Tema seçim dialog'u
class ThemeSelectionDialog extends StatelessWidget {
  final UserSettingsEntity settings;

  const ThemeSelectionDialog({
    super.key,
    required this.settings,
  });

  static void show(BuildContext context, UserSettingsEntity settings) {
    showDialog(
      context: context,
      builder: (dialogContext) => ThemeSelectionDialog(settings: settings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();
    
    return SimpleDialog(
      title: Text(AppLocalizations.translate('selectTheme', settings.language)),
      children: [
        SimpleDialogOption(
          onPressed: () {
            final newSettings = settings.copyWith(theme: 'light');
            bloc.add(UpdateSettings(settings: newSettings));
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Icon(settings.theme == 'light' 
                  ? Icons.radio_button_checked 
                  : Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              Text(AppLocalizations.translate('lightTheme', settings.language)),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () {
            final newSettings = settings.copyWith(theme: 'dark');
            bloc.add(UpdateSettings(settings: newSettings));
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Icon(settings.theme == 'dark' 
                  ? Icons.radio_button_checked 
                  : Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              Text(AppLocalizations.translate('darkTheme', settings.language)),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () {
            final newSettings = settings.copyWith(theme: 'system');
            bloc.add(UpdateSettings(settings: newSettings));
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Icon(settings.theme == 'system' 
                  ? Icons.radio_button_checked 
                  : Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              Text(AppLocalizations.translate('systemTheme', settings.language)),
            ],
          ),
        ),
      ],
    );
  }
}

