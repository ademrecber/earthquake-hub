import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/premium/premium_manager.dart';
import '../entities/subscription_entity.dart';

/// Subscription Service - Premium üyelik sistemi
/// CRITICAL: Bu servis sadece metadata için kullanılır
/// ÖDEME İŞLEMLERİ ASLA BURADAN YAPILMAZ - Platform Billing Service kullanılmalı
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class SubscriptionService {
  static const String _subscriptionKey = 'subscription_data';
  
  /// ⚠️ DEPRECATED: Premium satın alma artık PlatformBillingService üzerinden yapılmalı
  /// Bu metod sadece metadata kaydetmek için kullanılır
  /// ÖDEME İŞLEMİ PlatformBillingService.purchasePremium() ile yapılmalı
  @Deprecated('Use PlatformBillingService.purchasePremium() instead')
  static Future<bool> purchasePremium(SubscriptionType type) async {
    // ⚠️ GÜVENLİK: Bu metod artık kullanılmamalı
    // Tüm ödeme işlemleri PlatformBillingService üzerinden yapılmalı
    throw UnimplementedError(
      'Premium satın alma artık PlatformBillingService üzerinden yapılmalı. '
      'Kredi kartı bilgileri uygulamaya gelmemeli - tüm ödemeler Google Play/App Store üzerinden olmalı.',
    );
  }
  
  /// Premium iptal etme
  static Future<bool> cancelPremium() async {
    try {
      final subscription = await getCurrentSubscription();
      if (subscription != null) {
        final cancelledSubscription = subscription.copyWith(
          status: SubscriptionStatus.cancelled,
          cancelledAt: DateTime.now(),
          isActive: false,
        );
        await _saveSubscription(cancelledSubscription);
      }
      
      await PremiumManager.instance.disablePremium();
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// Premium durumu kontrol
  static bool isPremiumActive() {
    return PremiumManager.instance.isPremium;
  }
  
  /// Mevcut abonelik bilgisi
  static Future<SubscriptionEntity?> getCurrentSubscription() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final subscriptionJson = prefs.getString(_subscriptionKey);
      if (subscriptionJson != null) {
        final Map<String, dynamic> json = 
            Map<String, dynamic>.from(Uri.splitQueryString(subscriptionJson));
        return SubscriptionEntity.fromJson(json);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  /// Abonelik kaydetme (sadece metadata - ödeme bilgisi YOK)
  /// CRITICAL: Bu metod sadece subscription metadata saklar
  /// Ödeme bilgileri ASLA saklanmaz - Platform'da kalır
  static Future<void> _saveSubscription(SubscriptionEntity subscription) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = subscription.toJson().entries.map((e) => '${e.key}=${e.value}').join('&');
    await prefs.setString(_subscriptionKey, jsonString);
  }
}