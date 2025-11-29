import 'premium_feature_service.dart';
import 'premium_feature_registry.dart';
import 'dart:async';

/// Premium Feature Helper - Kolay kullanım için extension ve helper metodlar
/// Modüllerde premium kontrolü için kullanılır
/// PROJECT_PLAN.md: Centralized Premium Feature System
class PremiumFeatureHelper {
  /// Özelliğe erişim var mı? (Kısa yol)
  static bool canAccess(String featureId) {
    return PremiumFeatureService.instance.canAccess(featureId);
  }

  /// Özellik stream'i (UI güncellemeleri için)
  static Stream<bool> stream(String featureId) {
    return PremiumFeatureService.instance.featureStream(featureId);
  }

  /// Özellik bilgisi
  static PremiumFeature? getFeature(String featureId) {
    return PremiumFeatureRegistry.instance.getFeature(featureId);
  }
}

/// Premium Feature ID Extension - Kolay erişim için
extension PremiumFeatureIdsExtension on String {
  /// Bu özelliğe erişim var mı?
  bool get canAccessPremium => PremiumFeatureHelper.canAccess(this);
  
  /// Bu özellik için stream
  Stream<bool> get premiumStream => PremiumFeatureHelper.stream(this);
  
  /// Bu özellik var mı?
  bool get hasPremiumFeature => 
      PremiumFeatureRegistry.instance.hasFeature(this);
}

