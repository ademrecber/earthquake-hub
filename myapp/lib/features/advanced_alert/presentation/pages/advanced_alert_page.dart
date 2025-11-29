import 'package:flutter/material.dart';

import '../../../../core/premium/premium_manager.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';
import '../../data/services/advanced_alert_service.dart';
import '../widgets/advanced_alert_premium_required_view.dart';
import '../widgets/advanced_alert_settings_card.dart';
import '../widgets/advanced_alert_social_media_card.dart';
import '../widgets/advanced_alert_test_card.dart';
import '../widgets/advanced_alert_whatsapp_card.dart';

part 'advanced_alert_page_actions.dart';
part 'advanced_alert_page_dialogs.dart';

class AdvancedAlertPage extends StatefulWidget {
  const AdvancedAlertPage({super.key});

  @override
  State<AdvancedAlertPage> createState() => _AdvancedAlertPageState();
}

class _AdvancedAlertPageState extends State<AdvancedAlertPage>
    with AdvancedAlertPageActionsMixin, AdvancedAlertPageDialogsMixin {
  List<Map<String, dynamic>> _whatsappContacts = [];
  Map<String, dynamic> _settings = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = AppLocalizations.of(context).languageCode;

    if (!PremiumManager.instance.isPremium) {
      return AdvancedAlertPremiumRequiredView(
        languageCode: languageCode,
        onUpgradeTap: () => _navigateToUpgrade(context),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.translate('advanced_alert_title', languageCode),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AdvancedAlertWhatsAppCard(
              languageCode: languageCode,
              contacts: _whatsappContacts,
              isEnabled: (_settings['whatsappEnabled'] as bool?) ?? true,
              onToggleEnabled: _toggleWhatsAppEnabled,
              onToggleContact: _toggleWhatsAppContact,
            ),
            const SizedBox(height: 24),
            AdvancedAlertSocialMediaCard(
              languageCode: languageCode,
              isEnabled: (_settings['socialMediaEnabled'] as bool?) ?? false,
              onToggleEnabled: _toggleSocialMediaEnabled,
              onShareTwitter: () => _shareToSocialMedia('twitter'),
              onShareFacebook: () => _shareToSocialMedia('facebook'),
            ),
            const SizedBox(height: 24),
            AdvancedAlertSettingsCard(
              languageCode: languageCode,
              minimumMagnitude:
                  (_settings['minimumMagnitude'] ?? 4.0).toDouble(),
              onMagnitudeChanged: _updateMinimumMagnitude,
              autoShareEnabled: (_settings['autoShare'] as bool?) ?? false,
              onAutoShareChanged: _toggleAutoShare,
            ),
            const SizedBox(height: 24),
            AdvancedAlertTestCard(
              languageCode: languageCode,
              isLoading: _isLoading,
              onTestRequested: _testWhatsAppAlert,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addWhatsAppContact,
        backgroundColor: Colors.green,
        tooltip: AppLocalizations.translate(
          'advanced_alert_add_contact_tooltip',
          languageCode,
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
