import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/settings_bloc.dart';
import '../widgets/settings_tile.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../earthquake_alert/presentation/pages/alert_settings_page.dart';
import '../../../multi_location/presentation/pages/location_list_page.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';
import '../../../permissions/presentation/pages/permissions_page.dart';
import '../widgets/data_source_info_tile.dart';
import '../widgets/theme_selection_dialog.dart';
import '../widgets/language_selection_dialog.dart';
import '../widgets/reset_settings_dialog.dart';
import '../widgets/settings_error_widget.dart';


class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Ana MaterialApp'den gelen bloc'u kullan
    return const SettingsView();
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            String language = 'tr';
            if (state is SettingsLoaded) {
              language = state.settings.language;
            }
            return Text(AppLocalizations.translate('settings', language));
          },
        ),
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          if (state is SettingsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (state is SettingsError) {
            return SettingsErrorWidget(message: state.message);
          }
          
          if (state is SettingsLoaded) {
            return ListView(
              children: [
                const SizedBox(height: 16),
                
                // Bildirim Ayarları
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    AppLocalizations.translate('notificationSettings', state.settings.language),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                
                SettingsTile(
                  title: AppLocalizations.translate('enableNotifications', state.settings.language),
                  subtitle: AppLocalizations.translate('earthquakeAlerts', state.settings.language),
                  icon: Icons.notifications,
                  trailing: Switch(
                    value: state.settings.notificationsEnabled,
                    onChanged: (value) {
                      final newSettings = state.settings.copyWith(
                        notificationsEnabled: value,
                      );
                      context.read<SettingsBloc>().add(
                        UpdateSettings(settings: newSettings),
                      );
                    },
                  ),
                ),
                
                SettingsTile(
                  title: AppLocalizations.translate('sound', state.settings.language),
                  subtitle: AppLocalizations.translate('playNotificationSound', state.settings.language),
                  icon: Icons.volume_up,
                  trailing: Switch(
                    value: state.settings.soundEnabled,
                    onChanged: (value) {
                      final newSettings = state.settings.copyWith(
                        soundEnabled: value,
                      );
                      context.read<SettingsBloc>().add(
                        UpdateSettings(settings: newSettings),
                      );
                    },
                  ),
                ),
                
                SettingsTile(
                  title: AppLocalizations.translate('vibration', state.settings.language),
                  subtitle: AppLocalizations.translate('vibrateOnNotification', state.settings.language),
                  icon: Icons.vibration,
                  trailing: Switch(
                    value: state.settings.vibrationEnabled,
                    onChanged: (value) {
                      final newSettings = state.settings.copyWith(
                        vibrationEnabled: value,
                      );
                      context.read<SettingsBloc>().add(
                        UpdateSettings(settings: newSettings),
                      );
                    },
                  ),
                ),
                
                const Divider(),
                
                // Deprem Uyarıları
                SettingsTile(
                  title: AppLocalizations.translate('alert_settings', state.settings.language),
                  subtitle: AppLocalizations.translate('earthquake_alerts', state.settings.language),
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.red,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AlertSettingsPage(),
                      ),
                    );
                  },
                ),
                
                SettingsTile(
                  title: 'Gerekli İzinler',
                  subtitle: 'Konum ve bildirim izinlerini yönet',
                  icon: Icons.security,
                  iconColor: Colors.blue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PermissionsPage(),
                      ),
                    );
                  },
                ),
                
                SettingsTile(
                  title: AppLocalizations.translate('my_locations', state.settings.language),
                  subtitle: 'Birden fazla konum yönetimi',
                  icon: Icons.location_on,
                  iconColor: Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LocationListPage(),
                      ),
                    );
                  },
                ),
                
                // Veri Kaynağı Bilgisi (Sadece Görüntüleme)
                const DataSourceInfoTile(),
                
                const Divider(),
                
                // Görünüm Ayarları
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    AppLocalizations.translate('appearance', state.settings.language),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                
                SettingsTile(
                  title: AppLocalizations.translate('theme', state.settings.language),
                  subtitle: _getThemeText(state.settings.theme, state.settings.language),
                  icon: Icons.palette,
                  onTap: () => ThemeSelectionDialog.show(context, state.settings),
                ),
                
                SettingsTile(
                  title: AppLocalizations.translate('language', state.settings.language),
                  subtitle: AppLocalizations.translate(state.settings.language == 'tr' ? 'turkish' : 'english', state.settings.language),
                  icon: Icons.language,
                  onTap: () => LanguageSelectionDialog.show(context, state.settings),
                ),
                
                const Divider(),
                
                // Premium Üyelik
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Premium Üyelik',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                
                SettingsTile(
                  title: 'Premium Üyelik',
                  subtitle: 'Gelişmiş özellikler ve sınırsız erişim',
                  icon: Icons.diamond,
                  iconColor: Colors.amber,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PremiumUpgradePage(),
                      ),
                    );
                  },
                ),
                
                const Divider(),
                
                // Uygulama Bilgileri
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    AppLocalizations.translate('application', state.settings.language),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                
                SettingsTile(
                  title: AppLocalizations.translate('version', state.settings.language),
                  subtitle: '1.0.0',
                  icon: Icons.info,
                ),
                
                SettingsTile(
                  title: AppLocalizations.translate('resetSettings', state.settings.language),
                  subtitle: AppLocalizations.translate('resetAllSettings', state.settings.language),
                  icon: Icons.restore,
                  onTap: () => ResetSettingsDialog.show(context, state.settings.language),
                ),
                
                const SizedBox(height: 32),
              ],
            );
          }
          
          return const Center(child: Text('Ayarlar yükleniyor...'));
        },
      ),
    );
  }

  String _getThemeText(String theme, String language) {
    switch (theme) {
      case 'light':
        return AppLocalizations.translate('lightTheme', language);
      case 'dark':
        return AppLocalizations.translate('darkTheme', language);
      case 'system':
      default:
        return AppLocalizations.translate('systemTheme', language);
    }
  }
}