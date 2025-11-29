part of 'advanced_alert_page.dart';

mixin AdvancedAlertPageDialogsMixin on State<AdvancedAlertPage> {
  _AdvancedAlertPageState get _state => this as _AdvancedAlertPageState;

  Future<void> loadData();

  Future<void> _addWhatsAppContact() async {
    final languageCode = AppLocalizations.of(context).languageCode;
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          AppLocalizations.translate(
            'advanced_alert_add_contact_title',
            languageCode,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.translate(
                  'advanced_alert_name_label',
                  languageCode,
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: InputDecoration(
                labelText: AppLocalizations.translate(
                  'advanced_alert_phone_label',
                  languageCode,
                ),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              AppLocalizations.translate(
                'advanced_alert_cancel',
                languageCode,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              AppLocalizations.translate(
                'advanced_alert_add',
                languageCode,
              ),
            ),
          ),
        ],
      ),
    );

    if (result == true &&
        nameController.text.isNotEmpty &&
        phoneController.text.isNotEmpty) {
      final success = await AdvancedAlertService.addWhatsAppContact(
        name: nameController.text,
        phoneNumber: phoneController.text,
      );

      if (success && mounted) {
        final successMessage = AppLocalizations.translate(
          'advanced_alert_contact_added',
          languageCode,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: Colors.green,
          ),
        );
        await loadData();
      }
    }
  }

  Future<void> _testWhatsAppAlert() async {
    final languageCode = AppLocalizations.of(context).languageCode;
    setState(() {
      _state._isLoading = true;
    });

    try {
      final successCount = await AdvancedAlertService.sendBulkWhatsAppAlerts(
        message: AppLocalizations.translate(
          'advanced_alert_test_message',
          languageCode,
        ),
        magnitude: 5.2,
        location: AppLocalizations.translate(
          'advanced_alert_test_location',
          languageCode,
        ),
      );

      if (mounted) {
        final template = AppLocalizations.translate(
          'advanced_alert_test_success',
          languageCode,
        );
        final message = template.replaceAll('{count}', '$successCount');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final template = AppLocalizations.translate(
          'advanced_alert_error',
          languageCode,
        );
        final message = template.replaceAll('{error}', '$e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _state._isLoading = false;
        });
      }
    }
  }

  Future<void> _shareToSocialMedia(String platform) async {
    final languageCode = AppLocalizations.of(context).languageCode;
    final message = AppLocalizations.translate(
      'advanced_alert_social_share_message',
      languageCode,
    );

    final success = await AdvancedAlertService.shareToSocialMedia(
      platform: platform,
      message: message,
    );

    if (!success && mounted) {
      final failureMessage = AppLocalizations.translate(
        'advanced_alert_share_failed',
        languageCode,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
