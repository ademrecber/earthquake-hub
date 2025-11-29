import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../domain/entities/emergency_alert.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../group_system/domain/repositories/group_repository.dart';
import '../../../group_system/data/services/group_notification_service.dart';
import '../../../group_system/data/services/group_safety_status_service.dart';
import '../../../group_system/domain/entities/family_group.dart';
import '../../../advanced_alert/data/services/advanced_alert_service.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../../../core/services/service_locator.dart';
import '../../../auth/data/services/platform_auth_service.dart';

/// Enhanced SOS Service - Gelişmiş acil yardım sistemi
/// PROJECT_PLAN.md: Premium Features - SOS Sistem Entegrasyonu
class EnhancedSOSService {
  static const String _activeSOSKey = 'active_sos_alert';
  static const String _sosHistoryKey = 'sos_history';
  
  /// Gelişmiş SOS tetikleme - Tüm modüllerle entegre
  static Future<bool> triggerEnhancedSOS({
    required EmergencyType type,
    String? customMessage,
  }) async {
    if (!PremiumManager.instance.isPremium) {
      throw Exception('SOS sistemi premium özelliğidir');
    }
    
    try {
      // 1. Aktif konum al
      final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      final activeLocation = await multiLocationService.getActiveLocation();
      
      if (activeLocation == null) {
        throw Exception('Aktif konum bulunamadı');
      }
      
      // 2. SOS alert oluştur
      final alert = EmergencyAlert(
        id: 'sos_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'user_${DateTime.now().millisecondsSinceEpoch}',
        timestamp: DateTime.now(),
        latitude: activeLocation.latitude,
        longitude: activeLocation.longitude,
        address: activeLocation.name,
        type: type,
        message: customMessage ?? _getDefaultMessage(type),
        status: EmergencyStatus.active,
        notifiedContacts: [],
      );
      
      // 3. SOS'u aktif olarak kaydet
      await _saveActiveSOSAlert(alert);
      
      // 4. Tüm bildirimleri gönder
      await _sendAllNotifications(alert);
      
      // 5. Sürekli bildirim başlat
      await _startContinuousNotifications(alert);
      
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// Tüm bildirimleri gönder
  static Future<void> _sendAllNotifications(EmergencyAlert alert) async {
    // 1. Grup üyelerine bildir
    await _notifyGroupMembers(alert);
    
    // 2. WhatsApp bildirimleri
    await _sendWhatsAppNotifications(alert);
    
    // 3. Yakındaki kullanıcılara bildir
    await _notifyNearbyUsers(alert);
    
    // 4. Acil servislere bildir (simulated)
    await _notifyEmergencyServices(alert);
  }
  
  /// Grup üyelerine bildirim
  static Future<void> _notifyGroupMembers(EmergencyAlert alert) async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null) return;
      
      final repository = sl<GroupRepository>();
      final groups = await repository.getUserGroups(userId);
      
      final notificationService = sl<GroupNotificationService>();
      final safetyService = sl<GroupSafetyStatusService>();
      
      for (final group in groups) {
        // Grup içi acil durum bildirimi - güvenlik durumu bildirimi olarak gönder
        await notificationService.notifyGroupAboutSafetyStatus(
          groupId: group.id,
          memberId: userId,
          memberName: 'Kullanıcı',
          status: SafetyStatus.needHelp,
        );
        
        // Her grup üyesinin güvenlik durumunu güncelle (kendisi hariç)
        for (final member in group.members) {
          if (member.id != userId) {
            await safetyService.reportSafetyStatus(
              groupId: group.id,
              memberId: member.id,
              memberName: member.name,
              status: SafetyStatus.unknown, // Durumu bilinmiyor yap
              notifyGroup: false, // Bildirim gönderme, sadece durumu güncelle
            );
          }
        }
      }
    } catch (e) {
      // Grup bildirimi hatası
    }
  }
  
  /// WhatsApp bildirimleri
  static Future<void> _sendWhatsAppNotifications(EmergencyAlert alert) async {
    try {
      final message = '''
🚨 ACİL DURUM SOS 🚨

Kişi: Earthquake Hub Kullanıcısı
Durum: ${_getEmergencyTypeText(alert.type)}
Konum: ${alert.address}
Zaman: ${alert.timestamp.toString().substring(0, 19)}

Mesaj: ${alert.message}

Bu kişi acil yardıma ihtiyacı var!
Koordinatlar: ${alert.latitude}, ${alert.longitude}

Bu mesaj Earthquake Hub SOS sistemi tarafından gönderilmiştir.
      ''';
      
      // Toplu WhatsApp bildirimi
      await AdvancedAlertService.sendBulkWhatsAppAlerts(
        message: message,
        magnitude: 0.0,
        location: alert.address ?? 'Bilinmeyen konum',
      );
    } catch (e) {
      // WhatsApp bildirimi hatası
    }
  }
  
  /// Yakındaki kullanıcılara bildir (simulated)
  static Future<void> _notifyNearbyUsers(EmergencyAlert alert) async {
    // Gerçek uygulamada Firebase FCM ile yakındaki kullanıcılara bildirim
    await Future.delayed(const Duration(milliseconds: 100));
  }
  
  /// Acil servislere bildir (simulated)
  static Future<void> _notifyEmergencyServices(EmergencyAlert alert) async {
    // Gerçek uygulamada 112, itfaiye, ambulans API'leri
    await Future.delayed(const Duration(milliseconds: 100));
  }
  
  /// Sürekli bildirim sistemi
  static Future<void> _startContinuousNotifications(EmergencyAlert alert) async {
    // Background service ile sürekli bildirim
    // Her 30 saniyede bir bildirim gönder
    await Future.delayed(const Duration(milliseconds: 100));
  }
  
  /// SOS durumu güncelle
  static Future<bool> updateSOSStatus({
    required String alertId,
    required EmergencyStatus newStatus,
    String? statusMessage,
  }) async {
    try {
      final activeAlert = await getActiveSOSAlert();
      if (activeAlert?.id != alertId) return false;
      
      if (newStatus == EmergencyStatus.resolved) {
        // SOS çözüldü - tüm bildirimleri durdur
        await _stopContinuousNotifications();
        await _clearActiveSOSAlert();
        
        // Grup üyelerine güvenlik durumu bildir
        await _notifySOSResolved(activeAlert!);
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// SOS çözüldü bildirimi
  static Future<void> _notifySOSResolved(EmergencyAlert alert) async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null) return;
      
      final repository = sl<GroupRepository>();
      final groups = await repository.getUserGroups(userId);
      
      final notificationService = sl<GroupNotificationService>();
      for (final group in groups) {
        await notificationService.notifyGroupAboutSafetyStatus(
          groupId: group.id,
          memberId: userId,
          memberName: 'Kullanıcı',
          status: SafetyStatus.safe,
        );
      }
      
      // WhatsApp ile güvenlik bildirimi
      await AdvancedAlertService.sendBulkWhatsAppAlerts(
        message: '✅ GÜVENLİK BİLDİRİMİ: SOS durumu çözüldü, kişi güvende.',
        magnitude: 0.0,
        location: alert.address ?? 'Bilinmeyen konum',
      );
    } catch (e) {
      // Bildirim hatası
    }
  }
  
  /// Aktif SOS alert'i al
  static Future<EmergencyAlert?> getActiveSOSAlert() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alertJson = prefs.getString(_activeSOSKey);
      if (alertJson != null) {
        final Map<String, dynamic> json = jsonDecode(alertJson);
        return EmergencyAlert(
          id: json['id'],
          userId: json['userId'],
          timestamp: DateTime.parse(json['timestamp']),
          latitude: json['latitude'],
          longitude: json['longitude'],
          address: json['address'],
          type: EmergencyType.values.firstWhere((e) => e.name == json['type']),
          message: json['message'],
          status: EmergencyStatus.values.firstWhere((e) => e.name == json['status']),
          notifiedContacts: List<String>.from(json['notifiedContacts']),
        );
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  /// SOS geçmişi
  static Future<List<EmergencyAlert>> getSOSHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_sosHistoryKey);
      if (historyJson != null) {
        final List<dynamic> historyList = jsonDecode(historyJson);
        return historyList.map((json) => EmergencyAlert(
          id: json['id'],
          userId: json['userId'],
          timestamp: DateTime.parse(json['timestamp']),
          latitude: json['latitude'],
          longitude: json['longitude'],
          address: json['address'],
          type: EmergencyType.values.firstWhere((e) => e.name == json['type']),
          message: json['message'],
          status: EmergencyStatus.values.firstWhere((e) => e.name == json['status']),
          notifiedContacts: List<String>.from(json['notifiedContacts']),
        )).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
  
  // Private helper methods
  static Future<void> _saveActiveSOSAlert(EmergencyAlert alert) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeSOSKey, jsonEncode(alert.toJson()));
  }
  
  static Future<void> _clearActiveSOSAlert() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeSOSKey);
  }
  
  static Future<void> _stopContinuousNotifications() async {
    // Background service'i durdur
    await Future.delayed(const Duration(milliseconds: 100));
  }
  
  static String _getDefaultMessage(EmergencyType type) {
    switch (type) {
      case EmergencyType.earthquake:
        return 'Deprem nedeniyle acil yardıma ihtiyacım var!';
      case EmergencyType.medical:
        return 'Tıbbi acil durum! Yardıma ihtiyacım var!';
      case EmergencyType.fire:
        return 'Yangın var! Acil yardım gerekli!';
      case EmergencyType.accident:
        return 'Kaza geçirdim! Yardıma ihtiyacım var!';
      case EmergencyType.general:
        return 'Acil durumda yardıma ihtiyacım var!';
    }
  }
  
  static String _getEmergencyTypeText(EmergencyType type) {
    switch (type) {
      case EmergencyType.earthquake:
        return 'Deprem Acil Durumu';
      case EmergencyType.medical:
        return 'Tıbbi Acil Durum';
      case EmergencyType.fire:
        return 'Yangın Acil Durumu';
      case EmergencyType.accident:
        return 'Kaza Acil Durumu';
      case EmergencyType.general:
        return 'Genel Acil Durum';
    }
  }
}