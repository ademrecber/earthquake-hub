import '../../../../core/premium/premium_manager.dart';
import '../../../../core/premium/platform_billing_service.dart';
import '../../../../core/premium/google_play_billing_service.dart';
import '../../data/entities/subscription_entity.dart';

/// Premium satın alma servisi
class PremiumPurchaseService {
  /// Premium satın al
  Future<PurchaseResult> purchasePremium(SubscriptionType type) async {
    try {
      // Premium durumunu kontrol et
      await PremiumManager.instance.loadPremiumStatus();
      if (PremiumManager.instance.isPremium) {
        return PurchaseResult.alreadyPremium;
      }

      // Ürün ID'sini belirle
      final productId = type == SubscriptionType.monthly
          ? 'premium_monthly'
          : 'premium_yearly';

      // Ürünlerin yüklü olup olmadığını kontrol et
      final products = GooglePlayBillingService.instance.products;
      if (products.isEmpty) {
        return PurchaseResult.productsNotLoaded;
      }

      // Purchase işlemini başlat
      final purchaseInitiated =
          await PlatformBillingService.instance.purchasePremium(productId);

      if (!purchaseInitiated) {
        return PurchaseResult.failed;
      }

      // Purchase başlatıldı - Premium durumunu kontrol etmek için bekle
      await Future.delayed(const Duration(seconds: 2));

      // Premium durumunu güncelle ve kontrol et
      await PremiumManager.instance.loadPremiumStatus();
      final isPremiumActive = PremiumManager.instance.isPremium;

      return isPremiumActive ? PurchaseResult.success : PurchaseResult.cancelled;
    } catch (e) {
      // Error durumunda message'ı set etmek için özel bir yaklaşım gerekebilir
      // Şimdilik error olarak döndürüyoruz, mesaj kullanıcıya gösterilirken handle edilecek
      return PurchaseResult.error;
    }
  }

  /// Satın alımları geri yükle
  Future<bool> restorePurchases() async {
    try {
      return await PremiumManager.instance.restorePurchases();
    } catch (e) {
      return false;
    }
  }
}

/// Satın alma sonuç enum'u
enum PurchaseResult {
  success,
  alreadyPremium,
  productsNotLoaded,
  failed,
  cancelled,
  error,
}

extension PurchaseResultExtension on PurchaseResult {
  String get message {
    switch (this) {
      case PurchaseResult.success:
        return 'Premium üyelik başarıyla aktifleştirildi!';
      case PurchaseResult.alreadyPremium:
        return 'Zaten Premium üyeliğiniz aktif!';
      case PurchaseResult.productsNotLoaded:
        return 'Premium ürünler henüz yüklenmedi. Google Play Console\'da ürünler tanımlı olmalı.';
      case PurchaseResult.failed:
        return 'Premium üyelik aktifleştirilemedi. Tekrar deneyin.';
      case PurchaseResult.cancelled:
        return 'Premium üyelik aktifleştirilemedi. İşlem iptal edildi.';
      case PurchaseResult.error:
        return 'Bir hata oluştu.';
    }
  }

  bool get isSuccess => this == PurchaseResult.success;
  bool get isError => this == PurchaseResult.error;
}

