import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'google_play_billing_service.dart';
import 'app_store_billing_service.dart';

/// Platform Billing Service - Android ve iOS için unified billing service
/// Otomatik olarak platforma göre doğru servisi kullanır
/// PROJECT_PLAN.md: Cross-Platform Premium System
class PlatformBillingService {
  static PlatformBillingService? _instance;
  static PlatformBillingService get instance => 
      _instance ??= PlatformBillingService._();
  
  PlatformBillingService._();

  /// Service'i başlat - Platforma göre doğru servisi başlatır
  Future<void> initialize() async {
    try {
      if (Platform.isAndroid) {
        await GooglePlayBillingService.instance.initialize();
      } else if (Platform.isIOS) {
        await AppStoreBillingService.instance.initialize();
      } else {
        if (kDebugMode) {
          print('⚠️ Desteklenmeyen platform');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Platform Billing Service başlatma hatası: $e');
      }
    }
  }

  /// Premium durumu kontrol et
  bool get isPremium {
    if (Platform.isAndroid) {
      return GooglePlayBillingService.instance.isPremium;
    } else if (Platform.isIOS) {
      return AppStoreBillingService.instance.isPremium;
    }
    return false;
  }

  /// Premium satın al
  Future<bool> purchasePremium(String productId) async {
    if (Platform.isAndroid) {
      return await GooglePlayBillingService.instance.purchasePremium(productId);
    } else if (Platform.isIOS) {
      return await AppStoreBillingService.instance.purchasePremium(productId);
    }
    return false;
  }

  /// Satın alımları geri yükle (Restore Purchase)
  Future<bool> restorePurchases() async {
    if (Platform.isAndroid) {
      return await GooglePlayBillingService.instance.restorePurchases();
    } else if (Platform.isIOS) {
      return await AppStoreBillingService.instance.restorePurchases();
    }
    return false;
  }

  /// Premium durumu stream'i
  Stream<bool> get premiumStatusStream {
    if (Platform.isAndroid) {
      return GooglePlayBillingService.instance.premiumStatusStream;
    } else if (Platform.isIOS) {
      return AppStoreBillingService.instance.premiumStatusStream;
    }
    return Stream.value(false);
  }

  /// Billing mevcut mu?
  bool get isAvailable {
    if (Platform.isAndroid) {
      return GooglePlayBillingService.instance.isAvailable;
    } else if (Platform.isIOS) {
      return AppStoreBillingService.instance.isAvailable;
    }
    return false;
  }
}

