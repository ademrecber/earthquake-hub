import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../bloc/settings_bloc.dart';
import '../../domain/entities/user_settings_entity.dart';

/// Dil seçim dialog'u
class LanguageSelectionDialog extends StatelessWidget {
  final UserSettingsEntity settings;

  const LanguageSelectionDialog({
    super.key,
    required this.settings,
  });

  static void show(BuildContext context, UserSettingsEntity settings) {
    showDialog(
      context: context,
      builder: (dialogContext) => LanguageSelectionDialog(settings: settings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();
    
    return SimpleDialog(
      title: Text(AppLocalizations.translate('selectLanguage', settings.language)),
      children: [
        SimpleDialogOption(
          onPressed: () {
            final newSettings = settings.copyWith(language: 'tr');
            bloc.add(UpdateSettings(settings: newSettings));
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Icon(settings.language == 'tr' 
                  ? Icons.radio_button_checked 
                  : Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              Text(AppLocalizations.translate('turkish', settings.language)),
            ],
          ),
        ),
        SimpleDialogOption(
          onPressed: () {
            final newSettings = settings.copyWith(language: 'en');
            bloc.add(UpdateSettings(settings: newSettings));
            Navigator.pop(context);
          },
          child: Row(
            children: [
              Icon(settings.language == 'en' 
                  ? Icons.radio_button_checked 
                  : Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              Text(AppLocalizations.translate('english', settings.language)),
            ],
          ),
        ),
      ],
    );
  }
}

