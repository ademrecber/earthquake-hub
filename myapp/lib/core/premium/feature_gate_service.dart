import 'premium_manager.dart';

/// Feature Gate Service - Premium özellik kontrolü
/// PROJECT_PLAN.md: Feature gate sistemi
class FeatureGateService {
  
  /// Konum ekleme kontrolü (Free: 2, Premium: unlimited)
  static Future<bool> canAddMoreLocations() async {
    final isPremium = PremiumManager.instance.isPremium;
    if (isPremium) return true;
    
    // Free users: check current count
    // This will be checked in MultiLocationService
    return true; // Let service handle the actual count check
  }
  
  /// Premium upgrade dialog göster
  static void showUpgradeDialog(context) {
    // Minimal implementation - just show snackbar for now
    // Full dialog will be implemented in Phase 3
  }
}