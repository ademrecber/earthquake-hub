import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../../core/premium/premium_manager.dart';

/// Advanced Alert Service - WhatsApp entegrasyonu
/// PROJECT_PLAN.md: Premium Features - Advanced Alert Module
class AdvancedAlertService {
  static const String _whatsappContactsKey = 'whatsapp_contacts';
  static const String _alertSettingsKey = 'advanced_alert_settings';
  
  /// WhatsApp üzerinden deprem bildirimi
  static Future<bool> sendWhatsAppAlert({
    required String phoneNumber,
    required String message,
    required double magnitude,
    required String location,
  }) async {
    if (!PremiumManager.instance.isPremium) {
      throw Exception('WhatsApp uyarıları premium özelliğidir');
    }
    
    try {
      final formattedMessage = _formatWhatsAppMessage(
        message: message,
        magnitude: magnitude,
        location: location,
      );
      
      final whatsappUrl = 'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(formattedMessage)}';
      final uri = Uri.parse(whatsappUrl);
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// Toplu WhatsApp bildirimi
  static Future<int> sendBulkWhatsAppAlerts({
    required String message,
    required double magnitude,
    required String location,
  }) async {
    if (!PremiumManager.instance.isPremium) return 0;
    
    final contacts = await getWhatsAppContacts();
    int successCount = 0;
    
    for (final contact in contacts) {
      if (contact['isActive'] == true) {
        final success = await sendWhatsAppAlert(
          phoneNumber: contact['phoneNumber'],
          message: message,
          magnitude: magnitude,
          location: location,
        );
        if (success) successCount++;
        
        // Rate limiting
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    
    return successCount;
  }
  
  /// SMS uyarıları (simulated)
  static Future<bool> sendSMSAlert({
    required String phoneNumber,
    required String message,
  }) async {
    if (!PremiumManager.instance.isPremium) return false;
    
    try {
      final smsUrl = 'sms:$phoneNumber?body=${Uri.encodeComponent(message)}';
      final uri = Uri.parse(smsUrl);
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// Sosyal medya paylaşımı
  static Future<bool> shareToSocialMedia({
    required String platform,
    required String message,
  }) async {
    if (!PremiumManager.instance.isPremium) return false;
    
    try {
      String url;
      switch (platform.toLowerCase()) {
        case 'twitter':
          url = 'https://twitter.com/intent/tweet?text=${Uri.encodeComponent(message)}';
          break;
        case 'facebook':
          url = 'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(message)}';
          break;
        default:
          return false;
      }
      
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// WhatsApp kişisi ekleme
  static Future<bool> addWhatsAppContact({
    required String name,
    required String phoneNumber,
    bool isActive = true,
  }) async {
    if (!PremiumManager.instance.isPremium) return false;
    
    try {
      final contacts = await getWhatsAppContacts();
      final newContact = {
        'id': 'wa_${DateTime.now().millisecondsSinceEpoch}',
        'name': name,
        'phoneNumber': phoneNumber,
        'isActive': isActive,
        'addedAt': DateTime.now().toIso8601String(),
      };
      
      contacts.add(newContact);
      await _saveWhatsAppContacts(contacts);
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// WhatsApp kişilerini getir
  static Future<List<Map<String, dynamic>>> getWhatsAppContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contactsJson = prefs.getString(_whatsappContactsKey);
      if (contactsJson != null) {
        final List<dynamic> contactsList = json.decode(contactsJson);
        return contactsList.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
  
  /// Gelişmiş uyarı ayarları
  static Future<Map<String, dynamic>> getAdvancedAlertSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_alertSettingsKey);
      if (settingsJson != null) {
        return json.decode(settingsJson);
      }
      return _getDefaultSettings();
    } catch (e) {
      return _getDefaultSettings();
    }
  }
  
  /// Ayarları kaydet
  static Future<bool> saveAdvancedAlertSettings(Map<String, dynamic> settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_alertSettingsKey, json.encode(settings));
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// WhatsApp mesaj formatı
  static String _formatWhatsAppMessage({
    required String message,
    required double magnitude,
    required String location,
  }) {
    return '''
🚨 DEPREM UYARISI 🚨

📍 Konum: $location
📊 Büyüklük: $magnitude
⏰ Zaman: ${DateTime.now().toString().substring(0, 19)}

$message

Bu mesaj Earthquake Hub uygulaması tarafından otomatik gönderilmiştir.
    '''.trim();
  }
  
  /// Varsayılan ayarlar
  static Map<String, dynamic> _getDefaultSettings() {
    return {
      'whatsappEnabled': true,
      'smsEnabled': false,
      'socialMediaEnabled': false,
      'autoShare': false,
      'minimumMagnitude': 4.0,
      'customMessage': 'Deprem uyarısı! Güvenli bir yerdeyim.',
    };
  }
  
  /// WhatsApp kişilerini kaydet
  static Future<void> _saveWhatsAppContacts(List<Map<String, dynamic>> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_whatsappContactsKey, json.encode(contacts));
  }
}