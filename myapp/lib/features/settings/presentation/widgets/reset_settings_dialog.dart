import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../bloc/settings_bloc.dart';

/// Ayarları sıfırlama dialog'u
class ResetSettingsDialog extends StatelessWidget {
  final String language;

  const ResetSettingsDialog({
    super.key,
    required this.language,
  });

  static void show(BuildContext context, String language) {
    showDialog(
      context: context,
      builder: (dialogContext) => ResetSettingsDialog(language: language),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();
    
    return AlertDialog(
      title: Text(AppLocalizations.translate('resetSettingsTitle', language)),
      content: Text(AppLocalizations.translate('resetSettingsMessage', language)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.translate('cancel', language)),
        ),
        TextButton(
          onPressed: () {
            bloc.add(ResetSettings());
            Navigator.pop(context);
          },
          child: Text(AppLocalizations.translate('reset', language)),
        ),
      ],
    );
  }
}

