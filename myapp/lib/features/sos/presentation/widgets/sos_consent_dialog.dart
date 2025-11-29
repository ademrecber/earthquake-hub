import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SOS Consent Dialog - Acil durum kullanım onayı
/// PROJECT_PLAN.md: Premium Features - SOS Sistem Onay Mekanizması
class SOSConsentDialog extends StatefulWidget {
  final VoidCallback onAccepted;
  
  const SOSConsentDialog({
    super.key,
    required this.onAccepted,
  });

  @override
  State<SOSConsentDialog> createState() => _SOSConsentDialogState();
}

class _SOSConsentDialogState extends State<SOSConsentDialog> {
  bool _locationConsent = false;
  bool _contactConsent = false;
  bool _dataConsent = false;

  @override
  Widget build(BuildContext context) {
    final canProceed = _locationConsent && _contactConsent && _dataConsent;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning, color: Colors.red),
          SizedBox(width: 8),
          Text('SOS Acil Durum Onayı'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SOS sistemini kullanmak için aşağıdaki şartları kabul etmelisiniz:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            CheckboxListTile(
              value: _locationConsent,
              onChanged: (value) => setState(() => _locationConsent = value ?? false),
              title: const Text('Konum Paylaşımı'),
              subtitle: const Text(
                'Acil durumda konumunuz grup üyeleriniz ve acil servislerle paylaşılacak',
                style: TextStyle(fontSize: 12),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            
            CheckboxListTile(
              value: _contactConsent,
              onChanged: (value) => setState(() => _contactConsent = value ?? false),
              title: const Text('İletişim Bilgileri'),
              subtitle: const Text(
                'Telefon numaranız ve acil durum kişileriniz bilgilendirilecek',
                style: TextStyle(fontSize: 12),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            
            CheckboxListTile(
              value: _dataConsent,
              onChanged: (value) => setState(() => _dataConsent = value ?? false),
              title: const Text('Veri Paylaşımı'),
              subtitle: const Text(
                'Acil durum verileriniz diğer kullanıcılarla paylaşılabilir',
                style: TextStyle(fontSize: 12),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '⚠️ Önemli Uyarı:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '• SOS aktifleştiğinde sürekli bildirim gönderilir\n'
                    '• Durumunuzu bildirene kadar aktif kalır\n'
                    '• Enkaz altında kalma durumunda otomatik bildirim\n'
                    '• Yanlış kullanım yasal sorumluluk doğurur',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: canProceed ? () async {
            final navigator = Navigator.of(context);
            await _saveConsent();
            navigator.pop();
            widget.onAccepted();
          } : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: canProceed ? Colors.red : Colors.grey,
            foregroundColor: Colors.white,
          ),
          child: const Text('Kabul Et ve Devam Et'),
        ),
      ],
    );
  }

  Future<void> _saveConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sos_consent_given', true);
    await prefs.setInt('sos_consent_date', DateTime.now().millisecondsSinceEpoch);
  }


}