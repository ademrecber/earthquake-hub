part of 'advanced_alert_page.dart';

mixin AdvancedAlertPageActionsMixin on State<AdvancedAlertPage> {
  _AdvancedAlertPageState get _state => this as _AdvancedAlertPageState;

  Future<void> loadData() async {
    if (PremiumManager.instance.isPremium) {
      final contacts = await AdvancedAlertService.getWhatsAppContacts();
      final settings = await AdvancedAlertService.getAdvancedAlertSettings();
      if (mounted) {
        setState(() {
          _state._whatsappContacts = contacts;
          _state._settings = settings;
        });
      }
    }
  }

  void _navigateToUpgrade(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PremiumUpgradePage()),
    );
  }

  void _toggleWhatsAppEnabled(bool value) {
    setState(() {
      _state._settings['whatsappEnabled'] = value;
    });
    _saveSettings();
  }

  void _toggleSocialMediaEnabled(bool value) {
    setState(() {
      _state._settings['socialMediaEnabled'] = value;
    });
    _saveSettings();
  }

  void _updateMinimumMagnitude(double value) {
    setState(() {
      _state._settings['minimumMagnitude'] = value;
    });
    _saveSettings();
  }

  void _toggleAutoShare(bool value) {
    setState(() {
      _state._settings['autoShare'] = value;
    });
    _saveSettings();
  }

  void _toggleWhatsAppContact(int index, bool value) {
    setState(() {
      _state._whatsappContacts[index]['isActive'] = value;
    });
    _saveContacts();
  }

  Future<void> _saveSettings() async {
    await AdvancedAlertService.saveAdvancedAlertSettings(_state._settings);
  }

  Future<void> _saveContacts() async {
    // Contacts are automatically saved when modified
  }
}
