import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../features/multi_location/domain/entities/saved_location.dart';
import '../../features/multi_location/data/services/multi_location_service.dart';
import '../../features/multi_location/data/repositories/multi_location_repository_impl.dart';

/// Premium Data Manager - Premium veri yönetimi
/// PROJECT_PLAN.md: Premium Features - Veri Korunması Stratejisi
class PremiumDataManager {
  static const String _archivedLocationsKey = 'archived_premium_locations';
  static const String _archivedGroupsKey = 'archived_premium_groups';
  
  /// Premium'dan free'ye geçiş - Veri arşivleme
  static Future<void> downgradeToPremium() async {
    try {
      // 1. Fazla konumları arşivle (2'den fazlası)
      await _archiveExcessLocations();
      
      // 2. Grupları arşivle
      await _archiveGroups();
      
      // 3. Premium özellik verilerini gizle
      await _hidePremiumFeatures();
      
    } catch (e) {
      // Downgrade error
    }
  }
  
  /// Premium'a yükseltme - Veri geri yükleme
  static Future<void> upgradeToPremium() async {
    try {
      // 1. Arşivlenmiş konumları geri yükle
      await _restoreArchivedLocations();
      
      // 2. Arşivlenmiş grupları geri yükle
      await _restoreArchivedGroups();
      
      // 3. Premium özellikleri aktifleştir
      await _enablePremiumFeatures();
      
    } catch (e) {
      // Upgrade error
    }
  }
  
  /// Fazla konumları arşivle
  static Future<void> _archiveExcessLocations() async {
    try {
      final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      final allLocations = await multiLocationService.getAllLocations();
      
      if (allLocations.length > 2) {
        // İlk 2 konum aktif kalır, geri kalanı arşivlenir
        final locationsToArchive = allLocations.skip(2).toList();
        
        // Arşivlenecek konumları kaydet
        await _saveArchivedLocations(locationsToArchive);
        
        // Fazla konumları sil
        for (final location in locationsToArchive) {
          await multiLocationService.deleteLocation(location.id);
        }
      }
    } catch (e) {
      // Archive error
    }
  }
  
  /// Grupları arşivle
  static Future<void> _archiveGroups() async {
    try {
      // Modern sistem Firestore kullanıyor, SharedPreferences'tan arşivleme yapılmıyor
      // Premium downgrade sırasında Firestore'daki gruplar arşivlenir
      // Bu fonksiyon artık kullanılmıyor - modern sistem GroupRepository kullanıyor
      // TODO: Firestore'dan grupları al ve arşivle (GroupRepository üzerinden)
    } catch (e) {
      // Archive error - modern sistem Firestore kullanıyor
    }
  }
  
  /// Premium özellikleri gizle
  static Future<void> _hidePremiumFeatures() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // WhatsApp kişilerini gizle
      final whatsappContacts = prefs.getString('whatsapp_contacts');
      if (whatsappContacts != null) {
        await prefs.setString('archived_whatsapp_contacts', whatsappContacts);
        await prefs.remove('whatsapp_contacts');
      }
      
      // SOS geçmişini gizle
      final sosHistory = prefs.getString('sos_history');
      if (sosHistory != null) {
        await prefs.setString('archived_sos_history', sosHistory);
        await prefs.remove('sos_history');
      }
      
      // AI asistan verilerini gizle
      final aiData = prefs.getString('ai_assistant_data');
      if (aiData != null) {
        await prefs.setString('archived_ai_data', aiData);
        await prefs.remove('ai_assistant_data');
      }
    } catch (e) {
      // Hide error
    }
  }
  
  /// Arşivlenmiş konumları geri yükle
  static Future<void> _restoreArchivedLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final archivedJson = prefs.getString(_archivedLocationsKey);
      
      if (archivedJson != null) {
        final List<dynamic> archivedList = jsonDecode(archivedJson);
        final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
        
        for (final locationJson in archivedList) {
          final location = SavedLocation.fromJson(locationJson);
          await multiLocationService.addLocation(
            name: location.name,
            latitude: location.latitude,
            longitude: location.longitude,
            type: location.type,
          );
        }
        
        // Arşivi temizle
        await prefs.remove(_archivedLocationsKey);
      }
    } catch (e) {
      // Restore error
    }
  }
  
  /// Arşivlenmiş grupları geri yükle
  static Future<void> _restoreArchivedGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final archivedJson = prefs.getString(_archivedGroupsKey);
      
      if (archivedJson != null) {
        // Grupları geri yükle
        await prefs.setString('family_groups', archivedJson);
        
        // Arşivi temizle
        await prefs.remove(_archivedGroupsKey);
      }
    } catch (e) {
      // Restore error
    }
  }
  
  /// Premium özellikleri aktifleştir
  static Future<void> _enablePremiumFeatures() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // WhatsApp kişilerini geri yükle
      final archivedWhatsapp = prefs.getString('archived_whatsapp_contacts');
      if (archivedWhatsapp != null) {
        await prefs.setString('whatsapp_contacts', archivedWhatsapp);
        await prefs.remove('archived_whatsapp_contacts');
      }
      
      // SOS geçmişini geri yükle
      final archivedSOS = prefs.getString('archived_sos_history');
      if (archivedSOS != null) {
        await prefs.setString('sos_history', archivedSOS);
        await prefs.remove('archived_sos_history');
      }
      
      // AI asistan verilerini geri yükle
      final archivedAI = prefs.getString('archived_ai_data');
      if (archivedAI != null) {
        await prefs.setString('ai_assistant_data', archivedAI);
        await prefs.remove('archived_ai_data');
      }
    } catch (e) {
      // Enable error
    }
  }
  
  /// Görünür konumları al (Premium kontrolü ile)
  static Future<List<SavedLocation>> getVisibleLocations(bool isPremium) async {
    try {
      final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      final allLocations = await multiLocationService.getAllLocations();
      
      if (isPremium) {
        return allLocations;
      } else {
        // Free kullanıcılar sadece ilk 2 konumu görebilir
        return allLocations.take(2).toList();
      }
    } catch (e) {
      return [];
    }
  }
  
  /// Arşiv durumu kontrol
  static Future<Map<String, int>> getArchiveStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      int archivedLocations = 0;
      int archivedGroups = 0;
      
      final locationsJson = prefs.getString(_archivedLocationsKey);
      if (locationsJson != null) {
        final List<dynamic> locations = jsonDecode(locationsJson);
        archivedLocations = locations.length;
      }
      
      final groupsJson = prefs.getString(_archivedGroupsKey);
      if (groupsJson != null) {
        final List<dynamic> groups = jsonDecode(groupsJson);
        archivedGroups = groups.length;
      }
      
      return {
        'archivedLocations': archivedLocations,
        'archivedGroups': archivedGroups,
      };
    } catch (e) {
      return {'archivedLocations': 0, 'archivedGroups': 0};
    }
  }
  
  // Private helper methods
  static Future<void> _saveArchivedLocations(List<SavedLocation> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final locationsJson = jsonEncode(locations.map((l) => l.toJson()).toList());
    await prefs.setString(_archivedLocationsKey, locationsJson);
  }
}