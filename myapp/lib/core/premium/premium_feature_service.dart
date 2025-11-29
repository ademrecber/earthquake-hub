import 'premium_feature_registry.dart';
import 'premium_manager.dart';
import 'package:flutter/material.dart';

/// Premium Feature Service - Premium özelliklerini başlatır ve yönetir
/// Uygulama başlangıcında tüm premium özellikler burada kaydedilir
/// PROJECT_PLAN.md: Centralized Premium Feature System
class PremiumFeatureService {
  static PremiumFeatureService? _instance;
  static PremiumFeatureService get instance => 
      _instance ??= PremiumFeatureService._();
  
  PremiumFeatureService._();
  
  bool _isInitialized = false;

  /// Premium özelliklerini başlat (Uygulama başlangıcında çağrılmalı)
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    final registry = PremiumFeatureRegistry.instance;
    
    // ========== KONUM ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.multipleLocations,
      name: 'Çoklu Konum',
      description: 'Birden fazla konum ekleyebilme',
      icon: Icons.location_on,
      customCheck: () {
        // Free: 2 konum, Premium: unlimited
        // Bu kontrol MultiLocationService'de yapılacak
        return PremiumManager.instance.isPremium;
      },
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.unlimitedLocations,
      name: 'Sınırsız Konum',
      description: 'Sınırsız sayıda konum ekleyebilme',
      icon: Icons.location_city,
    ));

    // ========== SOS ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.unlimitedSos,
      name: 'Sınırsız SOS',
      description: 'Günlük SOS limiti olmadan acil yardım çağrısı',
      icon: Icons.sos,
      customCheck: () {
        // Free: Günlük 1 SOS, Premium: unlimited
        // Bu kontrol SosService'de yapılacak
        return PremiumManager.instance.isPremium;
      },
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.sosWhatsApp,
      name: 'SOS WhatsApp',
      description: 'SOS çağrısını WhatsApp üzerinden gönderme',
      icon: Icons.message,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.sosSms,
      name: 'SOS SMS',
      description: 'SOS çağrısını SMS üzerinden gönderme',
      icon: Icons.sms,
    ));

    // ========== BİLDİRİM ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.whatsappAlerts,
      name: 'WhatsApp Uyarıları',
      description: 'Deprem uyarılarını WhatsApp üzerinden alma',
      icon: Icons.notifications_active,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.advancedAlerts,
      name: 'Gelişmiş Uyarılar',
      description: 'Gelişmiş filtreleme ve özelleştirme seçenekleri',
      icon: Icons.tune,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.priorityNotifications,
      name: 'Öncelikli Bildirimler',
      description: 'Kritik bildirimler için öncelikli gönderim',
      icon: Icons.priority_high,
    ));

    // ========== GRUP ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.familyGroups,
      name: 'Aile Grupları',
      description: 'Aile üyeleriyle güvenlik takip sistemi',
      icon: Icons.group,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.groupMonitoring,
      name: 'Grup İzleme',
      description: 'Grup üyelerinin konum ve durum takibi',
      icon: Icons.location_searching,
    ));

    // ========== AI ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.aiAssistant,
      name: 'AI Akıllı Asistan',
      description: 'Yapay zeka destekli risk analizi ve öneriler',
      icon: Icons.smart_toy,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.riskAnalysis,
      name: 'Risk Analizi',
      description: 'Detaylı deprem risk analizi ve raporlama',
      icon: Icons.analytics,
    ));

    // ========== HARİTA ÖZELLİKLERİ ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.advancedMap,
      name: 'Gelişmiş Harita',
      description: 'Gelişmiş harita özellikleri ve filtreleme',
      icon: Icons.map,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.offlineMaps,
      name: 'Offline Haritalar',
      description: 'İnternet olmadan harita görüntüleme',
      icon: Icons.map_outlined,
    ));

    // ========== DİĞER ÖZELLİKLER ==========
    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.dataExport,
      name: 'Veri Dışa Aktarma',
      description: 'Deprem verilerini dışa aktarma',
      icon: Icons.download,
    ));

    registry.registerFeature(PremiumFeature(
      id: PremiumFeatureIds.customThemes,
      name: 'Özel Temalar',
      description: 'Uygulama temasını özelleştirme',
      icon: Icons.palette,
    ));

    _isInitialized = true;
  }

  /// Özelliğe erişim kontrolü
  bool canAccess(String featureId) {
    return PremiumFeatureRegistry.instance.canAccessFeature(featureId);
  }

  /// Özellik stream'i
  Stream<bool> featureStream(String featureId) {
    return PremiumFeatureRegistry.instance.featureStream(featureId);
  }

  /// Tüm premium özellikler
  List<PremiumFeature> get allFeatures {
    return PremiumFeatureRegistry.instance.allFeatures;
  }
}

