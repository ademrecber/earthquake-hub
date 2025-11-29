import 'premium_manager.dart';
import 'package:flutter/material.dart';
import 'dart:async';

/// Premium Feature Registry - Merkezi premium özellik yönetimi
/// Tüm premium özellikler burada tanımlanır ve kontrol edilir
/// Modüler yapı: Yeni özellik eklemek/çıkarmak kolay
/// PROJECT_PLAN.md: Centralized Premium Feature System
class PremiumFeatureRegistry {
  static PremiumFeatureRegistry? _instance;
  static PremiumFeatureRegistry get instance => 
      _instance ??= PremiumFeatureRegistry._();
  
  PremiumFeatureRegistry._();

  /// Premium özellik tanımları
  final Map<String, PremiumFeature> _features = {};
  
  /// Özellik kontrol stream'leri
  final Map<String, StreamController<bool>> _featureStreams = {};

  /// Premium özellik kaydet
  /// Kullanım: PremiumFeatureRegistry.instance.registerFeature(...)
  void registerFeature(PremiumFeature feature) {
    _features[feature.id] = feature;
    _featureStreams[feature.id] = StreamController<bool>.broadcast();
    
    // Premium durumu değiştiğinde özellik stream'ini güncelle
    PremiumManager.instance.statusStream.listen((isPremium) {
      _featureStreams[feature.id]?.add(_canAccessFeature(feature.id));
    });
  }

  /// Premium özellik kaldır
  void unregisterFeature(String featureId) {
    _features.remove(featureId);
    _featureStreams[featureId]?.close();
    _featureStreams.remove(featureId);
  }

  /// Özelliğe erişim var mı?
  bool canAccessFeature(String featureId) {
    final feature = _features[featureId];
    if (feature == null) {
      // Özellik tanımlı değilse varsayılan olarak erişim yok (güvenlik)
      return false;
    }
    return _canAccessFeature(featureId);
  }

  /// İç kontrol fonksiyonu
  bool _canAccessFeature(String featureId) {
    final feature = _features[featureId];
    if (feature == null) return false;
    
    // Premium aktifse ve özel kontrol yoksa erişim var
    if (PremiumManager.instance.isPremium) {
      // Özel kontrol fonksiyonu varsa onu çalıştır
      if (feature.customCheck != null) {
        try {
          return feature.customCheck!();
        } catch (e) {
          // Hata durumunda güvenlik için erişim yok
          return false;
        }
      }
      return true;
    }
    
    // Premium değilse ve özellik free'de değilse erişim yok
    return feature.isFree;
  }

  /// Özellik stream'i (UI güncellemeleri için)
  Stream<bool> featureStream(String featureId) {
    final controller = _featureStreams[featureId];
    if (controller == null) {
      return Stream.value(false);
    }
    return controller.stream;
  }

  /// Tüm premium özellikler
  List<PremiumFeature> get allFeatures => _features.values.toList();

  /// Premium özellik var mı?
  bool hasFeature(String featureId) => _features.containsKey(featureId);

  /// Özellik bilgisi
  PremiumFeature? getFeature(String featureId) => _features[featureId];
}

/// Premium Feature Tanımı
class PremiumFeature {
  final String id;
  final String name;
  final String description;
  final bool isFree; // Free kullanıcılar için de erişilebilir mi?
  final bool Function()? customCheck; // Özel kontrol fonksiyonu (opsiyonel)
  final IconData? icon; // UI için icon (opsiyonel)

  PremiumFeature({
    required this.id,
    required this.name,
    required this.description,
    this.isFree = false,
    this.customCheck,
    this.icon,
  });
}

/// Premium Feature ID'leri - Merkezi tanımlar
class PremiumFeatureIds {
  // Konum özellikleri
  static const String multipleLocations = 'multiple_locations';
  static const String unlimitedLocations = 'unlimited_locations';
  
  // SOS özellikleri
  static const String unlimitedSos = 'unlimited_sos';
  static const String sosWhatsApp = 'sos_whatsapp';
  static const String sosSms = 'sos_sms';
  
  // Bildirim özellikleri
  static const String whatsappAlerts = 'whatsapp_alerts';
  static const String advancedAlerts = 'advanced_alerts';
  static const String priorityNotifications = 'priority_notifications';
  
  // Grup özellikleri
  static const String familyGroups = 'family_groups';
  static const String groupMonitoring = 'group_monitoring';
  
  // AI özellikleri
  static const String aiAssistant = 'ai_assistant';
  static const String riskAnalysis = 'risk_analysis';
  
  // Harita özellikleri
  static const String advancedMap = 'advanced_map';
  static const String offlineMaps = 'offline_maps';
  
  // Diğer
  static const String dataExport = 'data_export';
  static const String customThemes = 'custom_themes';
}

